<?php

namespace App\Domain\Performance;

use App\Domain\Shared\Enums\SignalEventType;
use App\Domain\Shared\Enums\SignalStatus;
use App\Models\Signal;

class SignalOutcomeClassifier
{
    public static function classify(Signal $signal): SignalOutcome
    {
        if (! $signal->status->isClosed()) {
            return SignalOutcome::Open;
        }

        return match ($signal->status) {
            SignalStatus::CancelledBeforeEntry => SignalOutcome::Cancelled,
            SignalStatus::Expired,
            SignalStatus::ExpiredNotTriggered => SignalOutcome::Expired,
            SignalStatus::Ambiguous => SignalOutcome::Ambiguous,
            SignalStatus::Lost,
            SignalStatus::StopHit => SignalOutcome::Loss,
            SignalStatus::Won,
            SignalStatus::TargetHit,
            SignalStatus::TargetPartial => self::classifyWinLoss($signal),
            default => SignalOutcome::NotTriggered,
        };
    }

    private static function classifyWinLoss(Signal $signal): SignalOutcome
    {
        $tp1 = $signal->targets->firstWhere('sequence', 1);
        $tp1HitAt = $tp1?->hit_at;

        $stopEventAt = $signal->events
            ->first(fn ($event) => $event->type === SignalEventType::StopHit)
            ?->occurred_at;

        if ($tp1HitAt !== null) {
            if ($stopEventAt === null || $tp1HitAt->lte($stopEventAt)) {
                return SignalOutcome::Win;
            }

            return SignalOutcome::Loss;
        }

        if (in_array($signal->status, [SignalStatus::Lost, SignalStatus::StopHit], true)) {
            return SignalOutcome::Loss;
        }

        return SignalOutcome::Loss;
    }

    public static function normalizedReturn(Signal $signal): ?string
    {
        if ($signal->entry_triggered_at === null) {
            return null;
        }

        $entryPrice = CandleSequenceAnalyzer::entryMidpoint(
            (string) $signal->entry_min,
            (string) $signal->entry_max,
        );

        $outcome = self::classify($signal);

        $exitPrice = match ($outcome) {
            SignalOutcome::Win => (string) ($signal->targets->firstWhere('sequence', 1)?->price ?? $entryPrice),
            SignalOutcome::Loss => (string) $signal->stop_loss,
            default => null,
        };

        if ($exitPrice === null) {
            return null;
        }

        return CandleSequenceAnalyzer::normalizedReturn($signal->direction, $entryPrice, $exitPrice);
    }
}
