<?php

namespace App\Domain\Market\Providers;

use App\Domain\Market\CandleInterval;
use App\Domain\Market\Contracts\MarketCandle;
use App\Domain\Market\Contracts\MarketCandleBatch;
use App\Domain\Market\Contracts\MarketDataProvider;
use App\Domain\Market\Contracts\MarketProviderHealth;
use App\Domain\Market\Contracts\MarketTicker;
use App\Models\Instrument;
use Carbon\CarbonImmutable;

/**
 * Deterministic, offline-only development data.
 *
 * This adapter deliberately identifies itself as development-only in both the
 * provider contract and every public OHLC response. AppServiceProvider refuses
 * to resolve it in production so generated values cannot silently look live.
 */
final class DeterministicDevelopmentMarketDataProvider implements MarketDataProvider
{
    /** @var array<string, int> Base prices in cents. */
    private const BASE_PRICES = [
        'BTCUSDT' => 6_150_000,
        'ETHUSDT' => 344_000,
        'SOLUSDT' => 17_980,
    ];

    public function name(): string
    {
        return 'development-deterministic';
    }

    public function isDevelopmentOnly(): bool
    {
        return true;
    }

    public function getTicker(Instrument $instrument): MarketTicker
    {
        $price = $this->decimal(self::BASE_PRICES[$instrument->symbol] ?? 10_000);

        return new MarketTicker(
            symbol: $instrument->symbol,
            lastPrice: $price,
            changePercent24h: '1.25',
            high24h: bcadd($price, bcmul($price, '0.008', 2), 2),
            low24h: bcsub($price, bcmul($price, '0.007', 2), 2),
            volume24h: '1234567.89',
            providerTimestamp: CarbonImmutable::now('UTC'),
        );
    }

    public function getBatchTickers(array $instruments): array
    {
        $result = [];

        foreach ($instruments as $instrument) {
            $result[$instrument->symbol] = $this->getTicker($instrument);
        }

        return $result;
    }

    public function getCandles(
        Instrument $instrument,
        string $interval,
        \DateTimeInterface $from,
        \DateTimeInterface $to,
        int $timeoutMilliseconds,
    ): MarketCandleBatch {
        if (! CandleInterval::isSupported($interval)) {
            throw new \InvalidArgumentException("Unsupported candle interval [{$interval}].");
        }
        if ($timeoutMilliseconds <= 0) {
            throw new \InvalidArgumentException('The request timeout must be positive.');
        }

        $seconds = CandleInterval::seconds($interval);
        $cursor = CandleInterval::floor(CarbonImmutable::instance($from), $interval);
        $end = CandleInterval::floor(CarbonImmutable::instance($to), $interval);
        $baseCents = self::BASE_PRICES[$instrument->symbol] ?? 10_000;
        $marketType = $instrument->market_type?->value ?? 'UNCLASSIFIED';
        $symbolSeed = (int) sprintf('%u', crc32($instrument->symbol.'|'.$marketType));
        $movementUnit = max(1, intdiv($baseCents, 10_000));
        $candles = [];

        for (; $cursor->lessThanOrEqualTo($end); $cursor = $cursor->addSeconds($seconds)) {
            $slot = intdiv($cursor->getTimestamp(), $seconds);
            $openOffset = (($slot * 17 + $symbolSeed) % 401) - 200;
            $closeOffset = (($slot * 29 + $symbolSeed) % 101) - 50;
            $upperWick = (($slot * 7 + $symbolSeed) % 38) + 12;
            $lowerWick = (($slot * 11 + $symbolSeed) % 38) + 12;
            $openCents = max(1, $baseCents + $openOffset * $movementUnit);
            // The current development candle is part of the same deterministic
            // snapshot as the ticker. Its close must therefore end at the
            // quoted price instead of an unrelated pseudo-random value.
            $closeCents = $cursor->equalTo($end)
                ? $baseCents
                : max(1, $openCents + $closeOffset * $movementUnit);
            $highCents = max($openCents, $closeCents) + $upperWick * $movementUnit;
            $lowCents = max(1, min($openCents, $closeCents) - $lowerWick * $movementUnit);
            $volumeHundredths = 50_000 + (($slot * 31 + $symbolSeed) % 900_000);

            $candles[] = new MarketCandle(
                openTime: $cursor,
                open: $this->decimal($openCents),
                high: $this->decimal($highCents),
                low: $this->decimal($lowCents),
                close: $this->decimal($closeCents),
                volume: $this->decimal($volumeHundredths),
            );
        }

        return new MarketCandleBatch(
            candles: $candles,
            fetchedAt: CarbonImmutable::now('UTC'),
        );
    }

    public function health(): MarketProviderHealth
    {
        return new MarketProviderHealth(
            healthy: true,
            provider: $this->name(),
            lastSuccessAt: CarbonImmutable::now('UTC'),
            message: 'Deterministic development provider active; values are not production market data.',
        );
    }

    private function decimal(int $hundredths): string
    {
        return bcdiv((string) $hundredths, '100', 2);
    }
}
