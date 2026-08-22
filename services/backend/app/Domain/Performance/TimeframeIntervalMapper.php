<?php

namespace App\Domain\Performance;

use App\Domain\Market\CandleInterval;
use App\Models\Signal;
use Carbon\CarbonInterface;

class TimeframeIntervalMapper
{
    public static function toCandleInterval(string $timeframe): string
    {
        return CandleInterval::forTimeframe($timeframe) ?? '1h';
    }

    public static function evaluationHorizon(Signal $signal): CarbonInterface
    {
        if ($signal->closed_at !== null) {
            return $signal->closed_at;
        }

        return now();
    }
}
