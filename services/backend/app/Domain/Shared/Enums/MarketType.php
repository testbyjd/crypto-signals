<?php

namespace App\Domain\Shared\Enums;

enum MarketType: string
{
    case Spot = 'SPOT';
    case Futures = 'FUTURES';
}
