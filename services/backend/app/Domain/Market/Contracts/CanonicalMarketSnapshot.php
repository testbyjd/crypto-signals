<?php

namespace App\Domain\Market\Contracts;

use Carbon\CarbonImmutable;

/**
 * The single public price contract used by every market-price surface.
 */
final readonly class CanonicalMarketSnapshot
{
    public function __construct(
        public string $provider,
        public string $source,
        public string $symbol,
        public string $exchange,
        public string $timeframe,
        public string $price,
        public CarbonImmutable $asOf,
        public string $freshness,
        public bool $developmentData,
    ) {}

    /** @return array<string, mixed> */
    public function toArray(): array
    {
        return [
            'provider' => $this->provider,
            'source' => $this->source,
            'symbol' => $this->symbol,
            'exchange' => $this->exchange,
            'timeframe' => $this->timeframe,
            'price' => $this->price,
            'asOf' => $this->asOf->toIso8601String(),
            'freshness' => $this->freshness,
            'developmentData' => $this->developmentData,
        ];
    }
}
