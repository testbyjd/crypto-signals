<?php

namespace App\Domain\Market\Contracts;

class MarketProviderHealth
{
    public function __construct(
        public readonly bool $healthy,
        public readonly string $provider,
        public readonly ?\DateTimeInterface $lastSuccessAt = null,
        public readonly ?string $message = null,
    ) {}
}
