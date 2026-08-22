<?php

namespace App\Domain\Shared\Enums;

enum SignalStatus: string
{
    case Draft = 'DRAFT';
    case Published = 'PUBLISHED';
    case EntryTriggered = 'ENTRY_TRIGGERED';
    case TargetPartial = 'TARGET_PARTIAL';
    case TargetHit = 'TARGET_HIT';
    case Won = 'WON';
    case StopHit = 'STOP_HIT';
    case Lost = 'LOST';
    case Expired = 'EXPIRED';
    case ExpiredNotTriggered = 'EXPIRED_NOT_TRIGGERED';
    case CancelledBeforeEntry = 'CANCELLED_BEFORE_ENTRY';
    case Ambiguous = 'AMBIGUOUS';

    public function isActive(): bool
    {
        return in_array($this, [self::Published, self::EntryTriggered, self::TargetPartial], true);
    }

    public function isClosed(): bool
    {
        return ! $this->isActive() && $this !== self::Draft;
    }

    public function countsAsWin(): bool
    {
        return in_array($this, [self::TargetHit, self::TargetPartial, self::Won], true);
    }

    public function countsAsLoss(): bool
    {
        return in_array($this, [self::StopHit, self::Lost], true);
    }

    public function countsAsAmbiguous(): bool
    {
        return $this === self::Ambiguous;
    }
}
