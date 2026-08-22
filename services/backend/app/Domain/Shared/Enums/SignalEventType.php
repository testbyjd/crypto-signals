<?php

namespace App\Domain\Shared\Enums;

enum SignalEventType: string
{
    case Published = 'PUBLISHED';
    case EntryTriggered = 'ENTRY_TRIGGERED';
    case TargetHit = 'TARGET_HIT';
    case StopHit = 'STOP_HIT';
    case Expired = 'EXPIRED';
    case CancelledBeforeEntry = 'CANCELLED_BEFORE_ENTRY';
    case CorrectionPublished = 'CORRECTION_PUBLISHED';
    case ManualOutcomeOverride = 'MANUAL_OUTCOME_OVERRIDE';
    case AmbiguousCandleDetected = 'AMBIGUOUS_CANDLE_DETECTED';
}
