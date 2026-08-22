<?php

namespace App\Domain\Performance;

use App\Models\Signal;
use Carbon\CarbonInterface;

class TimeframeIntervalMapper
{
    /** @var array<string, string> */
    private const MAP = [
        '15M' => '15m',
        '30M' => '30m',
        '1H' => '1h',
        '4H' => '4h',
        '1D' => '1d',
        '1W' => '1w',
    ];

    public static function toCandleInterval(string $timeframe): string
    {
        $normalized = strtoupper(trim($timeframe));

        return self::MAP[$normalized] ?? '1h';
    }

    public static function evaluationHorizon(Signal $signal): CarbonInterface
    {
        if ($signal->closed_at !== null) {
            return $signal->closed_at;
        }

        return now();
    }
}
