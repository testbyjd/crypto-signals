<?php

namespace App\Domain\Shared\Enums;

enum MarketState: string
{
    case Bullish = 'BULLISH';
    case Neutral = 'NEUTRAL';
    case Volatile = 'VOLATILE';
    case RiskOff = 'RISK_OFF';
}
