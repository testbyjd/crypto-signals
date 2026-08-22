<?php

namespace App\Domain\Market;

use Carbon\CarbonImmutable;
use Carbon\CarbonInterface;

final class CandleInterval
{
    /** @var array<string, string> */
    private const TIMEFRAME_MAP = [
        '15M' => '15m',
        '30M' => '30m',
        '1H' => '1h',
        '4H' => '4h',
        '1D' => '1d',
        '1W' => '1w',
    ];

    /** @var array<string, int> */
    private const SECONDS = [
        '15m' => 900,
        '30m' => 1800,
        '1h' => 3600,
        '4h' => 14400,
        '1d' => 86400,
        '1w' => 604800,
    ];

    /** @return array<string, string> */
    public static function timeframeMap(): array
    {
        return self::TIMEFRAME_MAP;
    }

    public static function forTimeframe(string $timeframe): ?string
    {
        return self::TIMEFRAME_MAP[strtoupper(trim($timeframe))] ?? null;
    }

    public static function isSupported(string $interval): bool
    {
        return isset(self::SECONDS[$interval]);
    }

    public static function seconds(string $interval): int
    {
        return self::SECONDS[$interval]
            ?? throw new \InvalidArgumentException("Unsupported candle interval [{$interval}].");
    }

    public static function floor(CarbonInterface|\DateTimeInterface $time, string $interval): CarbonImmutable
    {
        self::seconds($interval);
        $utc = CarbonImmutable::instance($time)->utc();

        return match ($interval) {
            '1d' => $utc->startOfDay(),
            '1w' => $utc->startOfWeek(CarbonInterface::MONDAY)->startOfDay(),
            default => CarbonImmutable::createFromTimestampUTC(
                intdiv($utc->getTimestamp(), self::seconds($interval)) * self::seconds($interval),
            ),
        };
    }
}
