<?php

namespace App\Domain\Shared\Enums;

enum SignalStatus: string
{
    case Draft = 'DRAFT';
    case Published = 'PUBLISHED';
    case EntryTriggered = 'ENTRY_TRIGGERED';
    case TargetHit = 'TARGET_HIT';
    case StopHit = 'STOP_HIT';
    case Expired = 'EXPIRED';
    case CancelledBeforeEntry = 'CANCELLED_BEFORE_ENTRY';
    case Ambiguous = 'AMBIGUOUS';

    public function isActive(): bool
    {
        return in_array($this, [self::Published, self::EntryTriggered], true);
    }

    public function isClosed(): bool
    {
        return ! $this->isActive() && $this !== self::Draft;
    }
}
