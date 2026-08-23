<?php

namespace App\Domain\Market\Providers;

use App\Domain\Market\CandleInterval;
use App\Domain\Market\Contracts\MarketCandle;
use App\Domain\Market\Contracts\MarketCandleBatch;
use App\Domain\Market\Contracts\MarketDataProvider;
use App\Domain\Market\Contracts\MarketProviderHealth;
use App\Domain\Market\Contracts\MarketTicker;
use App\Domain\Market\Exceptions\BinanceMarketDataException;
use App\Domain\Market\Exceptions\BinanceRateLimitException;
use App\Domain\Shared\Enums\MarketType;
use App\Models\Instrument;
use Carbon\CarbonImmutable;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\Client\Factory as HttpFactory;
use Illuminate\Http\Client\Response;
use Illuminate\Support\Facades\Cache;

final class BinanceMarketDataProvider implements MarketDataProvider
{
    private const KLINE_LIMIT = 1000;

    private const SPOT_TICKER_BATCH_LIMIT = 100;

    public function __construct(
        private readonly HttpFactory $http,
    ) {}

    public function name(): string
    {
        return 'binance';
    }

    public function isDevelopmentOnly(): bool
    {
        return false;
    }

    public function getTicker(Instrument $instrument): MarketTicker
    {
        $marketType = $this->marketType($instrument);
        $payload = $this->request(
            $marketType,
            '/ticker/24hr',
            ['symbol' => $this->symbol($instrument)],
            $this->configuredTimeout(),
        );

        return $this->tickerFromPayload($payload, $this->symbol($instrument));
    }

    public function getBatchTickers(array $instruments): array
    {
        if ($instruments === []) {
            return [];
        }

        $groups = [];
        $seenMarketTypes = [];

        foreach ($instruments as $instrument) {
            if (! $instrument instanceof Instrument) {
                throw new \InvalidArgumentException('Binance ticker batches must contain only instruments.');
            }

            $marketType = $this->marketType($instrument);
            $symbol = $this->symbol($instrument);
            if (isset($seenMarketTypes[$symbol]) && $seenMarketTypes[$symbol] !== $marketType->value) {
                throw new \InvalidArgumentException(
                    "A Binance ticker batch cannot contain [{$symbol}] from both spot and futures markets.",
                );
            }

            $seenMarketTypes[$symbol] = $marketType->value;
            $groups[$marketType->value][] = $instrument;
        }

        $tickers = [];

        foreach ($groups as $marketTypeValue => $marketInstruments) {
            $marketType = MarketType::from($marketTypeValue);

            if ($marketType === MarketType::Spot) {
                foreach (array_chunk($marketInstruments, self::SPOT_TICKER_BATCH_LIMIT) as $chunk) {
                    $symbols = array_values(array_unique(array_map(
                        fn (Instrument $instrument): string => $this->symbol($instrument),
                        $chunk,
                    )));
                    $payload = $this->request(
                        $marketType,
                        '/ticker/24hr',
                        [
                            'symbols' => json_encode($symbols, JSON_THROW_ON_ERROR),
                            'type' => 'FULL',
                        ],
                        $this->configuredTimeout(),
                    );

                    foreach ($this->tickerList($payload) as $tickerPayload) {
                        $ticker = $this->tickerFromPayload($tickerPayload);
                        $tickers[$ticker->symbol] = $ticker;
                    }

                    foreach ($symbols as $symbol) {
                        if (! isset($tickers[$symbol])) {
                            throw new BinanceMarketDataException(
                                "Binance omitted requested ticker [{$symbol}] from its response.",
                            );
                        }
                    }
                }

                continue;
            }

            // USD-M futures only supports one selected symbol or the expensive
            // all-symbol response (weight 40). Selected requests cost weight 1,
            // so small application batches remain individual and low-weight.
            foreach ($marketInstruments as $instrument) {
                $ticker = $this->getTicker($instrument);
                $tickers[$ticker->symbol] = $ticker;
            }
        }

        return $tickers;
    }

    public function getCandles(
        Instrument $instrument,
        string $interval,
        \DateTimeInterface $from,
        \DateTimeInterface $to,
        int $timeoutMilliseconds,
    ): MarketCandleBatch {
        if (! CandleInterval::isSupported($interval)) {
            throw new \InvalidArgumentException("Unsupported Binance candle interval [{$interval}].");
        }
        if ($timeoutMilliseconds <= 0) {
            throw new \InvalidArgumentException('The request timeout must be positive.');
        }

        $marketType = $this->marketType($instrument);
        $symbol = $this->symbol($instrument);
        $fromUtc = CandleInterval::floor(CarbonImmutable::instance($from), $interval);
        $toUtc = CandleInterval::floor(CarbonImmutable::instance($to), $interval);
        if ($fromUtc->isAfter($toUtc)) {
            throw new \InvalidArgumentException('The candle range start must not be after its end.');
        }

        $intervalMilliseconds = CandleInterval::seconds($interval) * 1000;
        $cursorMilliseconds = $fromUtc->getTimestamp() * 1000;
        $endMilliseconds = $toUtc->getTimestamp() * 1000;
        $candles = [];

        while ($cursorMilliseconds <= $endMilliseconds) {
            $remaining = intdiv($endMilliseconds - $cursorMilliseconds, $intervalMilliseconds) + 1;
            $limit = min(self::KLINE_LIMIT, $remaining);
            $payload = $this->request(
                $marketType,
                '/klines',
                [
                    'symbol' => $symbol,
                    'interval' => $interval,
                    'startTime' => $cursorMilliseconds,
                    'endTime' => $endMilliseconds,
                    'limit' => $limit,
                ],
                $timeoutMilliseconds,
            );
            $rows = $this->klineList($payload);
            if ($rows === []) {
                break;
            }

            $lastOpenMilliseconds = null;
            foreach ($rows as $row) {
                $candle = $this->candleFromPayload($row);
                $openMilliseconds = $this->timestampMilliseconds($row[0] ?? null, 'kline open time');
                if ($openMilliseconds < $cursorMilliseconds || $openMilliseconds > $endMilliseconds) {
                    throw new BinanceMarketDataException('Binance returned a candle outside the requested range.');
                }

                if (isset($candles[$openMilliseconds])) {
                    throw new BinanceMarketDataException('Binance returned a duplicate candle timestamp.');
                }

                $candles[$openMilliseconds] = $candle;
                $lastOpenMilliseconds = $openMilliseconds;
            }

            if ($lastOpenMilliseconds === null || count($rows) < $limit) {
                break;
            }

            $nextCursor = $lastOpenMilliseconds + $intervalMilliseconds;
            if ($nextCursor <= $cursorMilliseconds) {
                throw new BinanceMarketDataException('Binance returned a non-advancing candle page.');
            }
            $cursorMilliseconds = $nextCursor;
        }

        ksort($candles, SORT_NUMERIC);

        return new MarketCandleBatch(
            candles: array_values($candles),
            fetchedAt: CarbonImmutable::now('UTC'),
        );
    }

    public function health(): MarketProviderHealth
    {
        $state = Cache::get($this->healthCacheKey());
        if (! is_array($state)) {
            return new MarketProviderHealth(
                healthy: true,
                provider: $this->name(),
                message: 'Binance public REST is configured; awaiting the first market-data request.',
            );
        }

        $lastSuccessAt = isset($state['last_success_at'])
            ? CarbonImmutable::parse((string) $state['last_success_at'])->utc()
            : null;

        return new MarketProviderHealth(
            healthy: (bool) ($state['healthy'] ?? false),
            provider: $this->name(),
            lastSuccessAt: $lastSuccessAt,
            message: isset($state['message']) ? (string) $state['message'] : null,
        );
    }

    /** @param array<string, mixed> $payload */
    private function tickerFromPayload(array $payload, ?string $expectedSymbol = null): MarketTicker
    {
        $symbol = $payload['symbol'] ?? null;
        if (! is_string($symbol) || $symbol === '') {
            throw new BinanceMarketDataException('Binance returned a ticker without a symbol.');
        }
        if ($expectedSymbol !== null && $symbol !== $expectedSymbol) {
            throw new BinanceMarketDataException('Binance returned a ticker for an unexpected symbol.');
        }

        return new MarketTicker(
            symbol: $symbol,
            lastPrice: $this->decimalString($payload['lastPrice'] ?? null, 'lastPrice'),
            changePercent24h: $this->decimalString($payload['priceChangePercent'] ?? null, 'priceChangePercent'),
            high24h: $this->decimalString($payload['highPrice'] ?? null, 'highPrice'),
            low24h: $this->decimalString($payload['lowPrice'] ?? null, 'lowPrice'),
            volume24h: $this->decimalString($payload['volume'] ?? null, 'volume'),
            providerTimestamp: $this->dateTimeFromMilliseconds(
                $this->timestampMilliseconds($payload['closeTime'] ?? null, 'ticker close time'),
            ),
        );
    }

    /** @param array<int, mixed> $row */
    private function candleFromPayload(array $row): MarketCandle
    {
        if (count($row) < 6) {
            throw new BinanceMarketDataException('Binance returned an incomplete kline row.');
        }

        return new MarketCandle(
            openTime: $this->dateTimeFromMilliseconds(
                $this->timestampMilliseconds($row[0], 'kline open time'),
            ),
            open: $this->decimalString($row[1], 'kline open'),
            high: $this->decimalString($row[2], 'kline high'),
            low: $this->decimalString($row[3], 'kline low'),
            close: $this->decimalString($row[4], 'kline close'),
            volume: $this->decimalString($row[5], 'kline volume'),
        );
    }

    /**
     * @param  array<int|string, mixed>  $payload
     * @return array<int, array<string, mixed>>
     */
    private function tickerList(array $payload): array
    {
        if ($payload === [] || ! array_is_list($payload)) {
            throw new BinanceMarketDataException('Binance returned an invalid ticker batch.');
        }

        foreach ($payload as $ticker) {
            if (! is_array($ticker)) {
                throw new BinanceMarketDataException('Binance returned an invalid ticker in a batch.');
            }
        }

        return $payload;
    }

    /**
     * @param  array<int|string, mixed>  $payload
     * @return array<int, array<int, mixed>>
     */
    private function klineList(array $payload): array
    {
        if ($payload !== [] && ! array_is_list($payload)) {
            throw new BinanceMarketDataException('Binance returned an invalid kline batch.');
        }

        foreach ($payload as $row) {
            if (! is_array($row) || ! array_is_list($row)) {
                throw new BinanceMarketDataException('Binance returned an invalid kline row.');
            }
        }

        return $payload;
    }

    /**
     * @param  array<string, int|string>  $query
     * @return array<int|string, mixed>
     */
    private function request(
        MarketType $marketType,
        string $endpoint,
        array $query,
        int $timeoutMilliseconds,
    ): array {
        $this->enforceCooldown($marketType);
        $timeoutSeconds = max(0.001, $timeoutMilliseconds / 1000);

        try {
            $response = $this->http
                ->acceptJson()
                ->withUserAgent('CryptoSignalsBackend/1.0')
                ->connectTimeout($timeoutSeconds)
                ->timeout($timeoutSeconds)
                ->get($this->baseUrl($marketType).$endpoint, $query);
        } catch (ConnectionException $exception) {
            $this->recordFailure('Binance public REST could not be reached.');

            throw new BinanceMarketDataException(
                'Binance public REST could not be reached within the configured timeout.',
                previous: $exception,
            );
        }

        if (in_array($response->status(), [418, 429], true)) {
            $retryAfter = $this->retryAfterSeconds($response);
            $this->startCooldown($marketType, $retryAfter);
            $this->recordFailure('Binance rate limiting is active; cached data will be used when available.');

            throw new BinanceRateLimitException($retryAfter);
        }

        if (! $response->successful()) {
            $this->recordFailure('Binance public REST returned an unsuccessful response.');

            throw new BinanceMarketDataException(
                "Binance public REST returned HTTP {$response->status()}.",
            );
        }

        $payload = $response->json();
        if (! is_array($payload)) {
            $this->recordFailure('Binance public REST returned an invalid JSON payload.');

            throw new BinanceMarketDataException('Binance returned an invalid JSON payload.');
        }

        $this->recordSuccess();

        return $payload;
    }

    private function marketType(Instrument $instrument): MarketType
    {
        $marketType = $instrument->market_type;
        if (! $marketType instanceof MarketType) {
            throw new \InvalidArgumentException(
                "Instrument [{$instrument->symbol}] needs an explicit spot or futures market type for Binance.",
            );
        }

        return $marketType;
    }

    private function symbol(Instrument $instrument): string
    {
        $symbol = strtoupper(trim((string) $instrument->symbol));
        if (! preg_match('/^[A-Z0-9]{2,32}$/', $symbol)) {
            throw new \InvalidArgumentException('The instrument has an invalid Binance symbol.');
        }

        return $symbol;
    }

    private function baseUrl(MarketType $marketType): string
    {
        $configured = $marketType === MarketType::Spot
            ? config('market_data.binance.spot_base_url')
            : config('market_data.binance.futures_base_url');

        if (! is_string($configured) || ! str_starts_with($configured, 'https://')) {
            throw new \LogicException('Binance base URLs must use HTTPS.');
        }

        return rtrim($configured, '/');
    }

    private function configuredTimeout(): int
    {
        $timeout = (int) config('market_data.request_timeout_ms', 4000);
        if ($timeout <= 0) {
            throw new \LogicException('The market-data request timeout must be positive.');
        }

        return $timeout;
    }

    private function decimalString(mixed $value, string $field): string
    {
        if (! is_string($value) || ! preg_match('/^-?\d+(?:\.\d+)?$/', $value)) {
            throw new BinanceMarketDataException("Binance returned an invalid decimal string for {$field}.");
        }

        return $value;
    }

    private function timestampMilliseconds(mixed $value, string $field): int
    {
        if (! is_int($value) && ! (is_string($value) && ctype_digit($value))) {
            throw new BinanceMarketDataException("Binance returned an invalid millisecond {$field}.");
        }

        $milliseconds = (int) $value;
        if ($milliseconds <= 0) {
            throw new BinanceMarketDataException("Binance returned an invalid millisecond {$field}.");
        }

        return $milliseconds;
    }

    private function dateTimeFromMilliseconds(int $milliseconds): CarbonImmutable
    {
        $seconds = intdiv($milliseconds, 1000);
        $remainingMilliseconds = $milliseconds % 1000;

        return CarbonImmutable::createFromTimestampUTC($seconds)->addMilliseconds($remainingMilliseconds);
    }

    private function retryAfterSeconds(Response $response): int
    {
        $header = trim($response->header('Retry-After'));
        if ($header !== '' && ctype_digit($header)) {
            return max(1, (int) $header);
        }

        return max(1, (int) config('market_data.binance.default_retry_after_seconds', 60));
    }

    private function enforceCooldown(MarketType $marketType): void
    {
        $retryAt = Cache::get($this->cooldownCacheKey($marketType));
        if (! is_int($retryAt)) {
            return;
        }

        $remaining = $retryAt - CarbonImmutable::now('UTC')->getTimestamp();
        if ($remaining > 0) {
            throw new BinanceRateLimitException($remaining);
        }

        Cache::forget($this->cooldownCacheKey($marketType));
    }

    private function startCooldown(MarketType $marketType, int $seconds): void
    {
        $retryAt = CarbonImmutable::now('UTC')->addSeconds($seconds);
        Cache::put($this->cooldownCacheKey($marketType), $retryAt->getTimestamp(), $retryAt);
    }

    private function recordSuccess(): void
    {
        $now = CarbonImmutable::now('UTC');
        Cache::put($this->healthCacheKey(), [
            'healthy' => true,
            'last_success_at' => $now->toIso8601String(),
            'message' => null,
        ], $now->addDay());
    }

    private function recordFailure(string $message): void
    {
        $existing = Cache::get($this->healthCacheKey());
        $now = CarbonImmutable::now('UTC');
        Cache::put($this->healthCacheKey(), [
            'healthy' => false,
            'last_success_at' => is_array($existing) ? ($existing['last_success_at'] ?? null) : null,
            'message' => $message,
        ], $now->addDay());
    }

    private function cooldownCacheKey(MarketType $marketType): string
    {
        return "market_data:binance:cooldown:{$marketType->value}";
    }

    private function healthCacheKey(): string
    {
        return 'market_data:binance:health';
    }
}
