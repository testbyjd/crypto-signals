<?php

namespace App\Domain\Performance;

use App\Domain\Shared\Enums\SignalDirection;

/**
 * Pure decimal-safe candle touch detection for signal evaluation.
 */
final class CandleSequenceAnalyzer
{
    public static function candleOverlapsEntryZone(
        string $high,
        string $low,
        string $entryMin,
        string $entryMax,
    ): bool {
        return bccomp($low, $entryMax, 8) <= 0 && bccomp($high, $entryMin, 8) >= 0;
    }

    public static function isStopTouched(
        SignalDirection $direction,
        string $high,
        string $low,
        string $stopLoss,
    ): bool {
        return match ($direction) {
            SignalDirection::Long => bccomp($low, $stopLoss, 8) <= 0,
            SignalDirection::Short => bccomp($high, $stopLoss, 8) >= 0,
        };
    }

    public static function isTargetTouched(
        SignalDirection $direction,
        string $high,
        string $low,
        string $targetPrice,
    ): bool {
        return match ($direction) {
            SignalDirection::Long => bccomp($high, $targetPrice, 8) >= 0,
            SignalDirection::Short => bccomp($low, $targetPrice, 8) <= 0,
        };
    }

    public static function entryMidpoint(string $entryMin, string $entryMax): string
    {
        return bcdiv(bcadd($entryMin, $entryMax, 8), '2', 8);
    }

    public static function normalizedReturn(
        SignalDirection $direction,
        string $entryPrice,
        string $exitPrice,
    ): string {
        if (bccomp($entryPrice, '0', 8) === 0) {
            return '0';
        }

        $delta = match ($direction) {
            SignalDirection::Long => bcsub($exitPrice, $entryPrice, 8),
            SignalDirection::Short => bcsub($entryPrice, $exitPrice, 8),
        };

        return bcmul(bcdiv($delta, $entryPrice, 8), '100', 4);
    }
}
