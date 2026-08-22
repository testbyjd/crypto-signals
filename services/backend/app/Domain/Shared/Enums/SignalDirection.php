<?php

namespace App\Domain\Shared\Enums;

enum SignalDirection: string
{
    case Long = 'LONG';
    case Short = 'SHORT';
}
