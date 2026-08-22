<?php

namespace App\Domain\Market;

use App\Domain\Market\Contracts\MarketCandle;
use App\Domain\Market\Contracts\MarketCandleBatch;
use App\Domain\Market\Contracts\MarketDataProvider;
use App\Models\Instrument;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Log;

final class OhlcMarketDataService
{
    public function __construct(
        private readonly MarketDataProvider $provider,
    ) {}

    public function getCandles(
        Instrument $instrument,
        string $interval,
        CarbonImmutable $from,
        CarbonImmutable $to,
    ): OhlcMarketDataResult {
        if (! CandleInterval::isSupported($interval)) {
            throw new \InvalidArgumentException("Unsupported candle interval [{$interval}].");
        }

        $from = CandleInterval::floor($from, $interval);
        $to = CandleInterval::floor($to, $interval);
        $cacheKey = $this->cacheKey($instrument, $interval, $from, $to);

        $freshPayload = Cache::get($cacheKey.':fresh');
        if (is_array($freshPayload)) {
            return $this->resultFromPayload($freshPayload, $interval, $from, $to, 'cache');
        }

        try {
            $batch = $this->provider->getCandles(
                $instrument,
                $interval,
                $from,
                $to,
                (int) config('market_data.request_timeout_ms', 4000),
            );
            $payload = $this->payloadFor($this->validatedBatch($batch, $interval, $from, $to));
            $freshTtl = (int) config('market_data.cache_ttl_seconds', 60);
            $fallbackTtl = (int) config('market_data.fallback_cache_ttl_seconds', 86400);

            Cache::put($cacheKey.':fresh', $payload, $freshTtl);
            Cache::put($cacheKey.':fallback', $payload, $fallbackTtl);

            return $this->resultFromPayload($payload, $interval, $from, $to, 'provider');
        } catch (\Throwable $exception) {
            Log::warning('OHLC market-data provider request failed.', [
                'provider' => $this->provider->name(),
                'instrument_id' => $instrument->id,
                'interval' => $interval,
                'exception' => $exception::class,
            ]);

            $fallbackPayload = Cache::get($cacheKey.':fallback');
            if (is_array($fallbackPayload)) {
                return $this->resultFromPayload(
                    $fallbackPayload,
                    $interval,
                    $from,
                    $to,
                    'stale_cache',
                    forceStale: true,
                    failureCode: 'PROVIDER_UNAVAILABLE',
                    message: 'The provider is unavailable. A previously cached candle range is shown.',
                );
            }

            return new OhlcMarketDataResult(
                candles: [],
                provider: $this->provider->name(),
                developmentProvider: $this->provider->isDevelopmentOnly(),
                freshnessStatus: 'unavailable',
                source: 'none',
                fetchedAt: null,
                cachedAt: null,
                maxAgeSeconds: (int) config('market_data.freshness_max_age_seconds', 180),
                complete: false,
                expectedCandleCount: $this->expectedCandleCount($interval, $from, $to),
                gaps: [[
                    'from' => $from,
                    'to' => $to,
                    'missingCandleCount' => $this->expectedCandleCount($interval, $from, $to),
                ]],
                failureCode: 'PROVIDER_UNAVAILABLE',
                message: 'Candle data is temporarily unavailable. No candle values were substituted.',
            );
        }
    }

    private function validatedBatch(
        MarketCandleBatch $batch,
        string $interval,
        CarbonImmutable $from,
        CarbonImmutable $to,
    ): MarketCandleBatch {
        $byTimestamp = [];

        foreach ($batch->candles as $candle) {
            if (! $candle instanceof MarketCandle) {
                throw new \UnexpectedValueException('Provider returned a non-candle value.');
            }

            $timestamp = CarbonImmutable::instance($candle->openTime)->utc();
            if (! $timestamp->equalTo(CandleInterval::floor($timestamp, $interval))) {
                throw new \UnexpectedValueException('Provider returned a candle outside the interval boundary.');
            }
            if ($timestamp->isBefore($from) || $timestamp->isAfter($to)) {
                throw new \UnexpectedValueException('Provider returned a candle outside the requested range.');
            }
            if (isset($byTimestamp[$timestamp->getTimestamp()])) {
                throw new \UnexpectedValueException('Provider returned duplicate candle timestamps.');
            }

            $this->assertValidDecimal($candle->open, 'open');
            $this->assertValidDecimal($candle->high, 'high');
            $this->assertValidDecimal($candle->low, 'low');
            $this->assertValidDecimal($candle->close, 'close');
            $this->assertValidDecimal($candle->volume, 'volume');
            if (bccomp($candle->high, $candle->open, 8) < 0
                || bccomp($candle->high, $candle->close, 8) < 0
                || bccomp($candle->low, $candle->open, 8) > 0
                || bccomp($candle->low, $candle->close, 8) > 0
                || bccomp($candle->volume, '0', 8) < 0) {
                throw new \UnexpectedValueException('Provider returned invalid OHLCV geometry.');
            }

            $byTimestamp[$timestamp->getTimestamp()] = new MarketCandle(
                openTime: $timestamp,
                open: $candle->open,
                high: $candle->high,
                low: $candle->low,
                close: $candle->close,
                volume: $candle->volume,
            );
        }

        ksort($byTimestamp, SORT_NUMERIC);

        return new MarketCandleBatch(
            candles: array_values($byTimestamp),
            fetchedAt: CarbonImmutable::instance($batch->fetchedAt)->utc(),
        );
    }

    private function assertValidDecimal(string $value, string $field): void
    {
        if (! preg_match('/^-?\d+(?:\.\d+)?$/', $value)) {
            throw new \UnexpectedValueException("Provider returned an invalid {$field} decimal.");
        }
    }

    /** @return array<string, mixed> */
    private function payloadFor(MarketCandleBatch $batch): array
    {
        $cachedAt = CarbonImmutable::now('UTC');

        return [
            'candles' => array_map(fn (MarketCandle $candle) => [
                'timestamp' => CarbonImmutable::instance($candle->openTime)->utc()->toIso8601String(),
                'open' => $candle->open,
                'high' => $candle->high,
                'low' => $candle->low,
                'close' => $candle->close,
                'volume' => $candle->volume,
            ], $batch->candles),
            'fetched_at' => CarbonImmutable::instance($batch->fetchedAt)->utc()->toIso8601String(),
            'cached_at' => $cachedAt->toIso8601String(),
        ];
    }

    /** @param array<string, mixed> $payload */
    private function resultFromPayload(
        array $payload,
        string $interval,
        CarbonImmutable $from,
        CarbonImmutable $to,
        string $source,
        bool $forceStale = false,
        ?string $failureCode = null,
        ?string $message = null,
    ): OhlcMarketDataResult {
        $candles = array_map(
            fn (array $candle) => new MarketCandle(
                openTime: CarbonImmutable::parse($candle['timestamp'])->utc(),
                open: (string) $candle['open'],
                high: (string) $candle['high'],
                low: (string) $candle['low'],
                close: (string) $candle['close'],
                volume: (string) $candle['volume'],
            ),
            $payload['candles'],
        );
        $fetchedAt = CarbonImmutable::parse($payload['fetched_at'])->utc();
        $cachedAt = CarbonImmutable::parse($payload['cached_at'])->utc();
        $maxAgeSeconds = (int) config('market_data.freshness_max_age_seconds', 180);
        $ageSeconds = max(0, CarbonImmutable::now('UTC')->diffInSeconds($fetchedAt, false) * -1);
        $gaps = $this->findGaps($candles, $interval, $from, $to);
        $complete = $gaps === [] && count($candles) === $this->expectedCandleCount($interval, $from, $to);

        if (! $complete && $message === null) {
            $message = 'The provider returned an incomplete range. Missing candles were not filled or interpolated.';
        }
        if ($this->provider->isDevelopmentOnly() && $message === null) {
            $message = 'Deterministic development candles are active; this is not production market data.';
        }

        return new OhlcMarketDataResult(
            candles: $candles,
            provider: $this->provider->name(),
            developmentProvider: $this->provider->isDevelopmentOnly(),
            freshnessStatus: $forceStale || $ageSeconds > $maxAgeSeconds ? 'stale' : 'fresh',
            source: $source,
            fetchedAt: $fetchedAt,
            cachedAt: $cachedAt,
            maxAgeSeconds: $maxAgeSeconds,
            complete: $complete,
            expectedCandleCount: $this->expectedCandleCount($interval, $from, $to),
            gaps: $gaps,
            failureCode: $failureCode,
            message: $message,
        );
    }

    /**
     * @param  array<int, MarketCandle>  $candles
     * @return array<int, array{from: CarbonImmutable, to: CarbonImmutable, missingCandleCount: int}>
     */
    private function findGaps(array $candles, string $interval, CarbonImmutable $from, CarbonImmutable $to): array
    {
        $present = [];
        foreach ($candles as $candle) {
            $present[CarbonImmutable::instance($candle->openTime)->getTimestamp()] = true;
        }

        $seconds = CandleInterval::seconds($interval);
        $gaps = [];
        $gapStart = null;
        $gapEnd = null;
        $gapCount = 0;

        for ($cursor = $from; $cursor->lessThanOrEqualTo($to); $cursor = $cursor->addSeconds($seconds)) {
            if (! isset($present[$cursor->getTimestamp()])) {
                $gapStart ??= $cursor;
                $gapEnd = $cursor;
                $gapCount++;

                continue;
            }

            if ($gapStart !== null && $gapEnd !== null) {
                $gaps[] = ['from' => $gapStart, 'to' => $gapEnd, 'missingCandleCount' => $gapCount];
                $gapStart = $gapEnd = null;
                $gapCount = 0;
            }
        }

        if ($gapStart !== null && $gapEnd !== null) {
            $gaps[] = ['from' => $gapStart, 'to' => $gapEnd, 'missingCandleCount' => $gapCount];
        }

        return $gaps;
    }

    private function expectedCandleCount(string $interval, CarbonImmutable $from, CarbonImmutable $to): int
    {
        if ($to->isBefore($from)) {
            return 0;
        }

        return intdiv($to->getTimestamp() - $from->getTimestamp(), CandleInterval::seconds($interval)) + 1;
    }

    private function cacheKey(
        Instrument $instrument,
        string $interval,
        CarbonImmutable $from,
        CarbonImmutable $to,
    ): string {
        return implode(':', [
            'ohlc',
            hash('sha256', $this->provider->name()),
            $instrument->id,
            $interval,
            $from->getTimestamp(),
            $to->getTimestamp(),
        ]);
    }
}
