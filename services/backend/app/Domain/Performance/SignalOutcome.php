<?php

namespace App\Domain\Performance;

enum SignalOutcome: string
{
    case Win = 'WIN';
    case Loss = 'LOSS';
    case Ambiguous = 'AMBIGUOUS';
    case Expired = 'EXPIRED';
    case Cancelled = 'CANCELLED';
    case NotTriggered = 'NOT_TRIGGERED';
    case Open = 'OPEN';
}
