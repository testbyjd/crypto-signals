<?php

namespace App\Domain\Market\Contracts;

class MarketCandle
{
    public function __construct(
        public readonly \DateTimeInterface $openTime,
        public readonly string $open,
        public readonly string $high,
        public readonly string $low,
        public readonly string $close,
        public readonly ?string $volume = null,
    ) {}
}
