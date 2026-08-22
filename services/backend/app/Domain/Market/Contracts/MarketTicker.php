<?php

namespace App\Domain\Market\Contracts;

class MarketTicker
{
    public function __construct(
        public readonly string $symbol,
        public readonly string $lastPrice,
        public readonly ?string $changePercent24h = null,
        public readonly ?string $high24h = null,
        public readonly ?string $low24h = null,
        public readonly ?string $volume24h = null,
        public readonly ?\DateTimeInterface $providerTimestamp = null,
    ) {}
}
