<?php

namespace App\Domain\Market;

use App\Domain\Market\Contracts\MarketCandle;
use Carbon\CarbonImmutable;

final class OhlcMarketDataResult
{
    /**
     * @param  array<int, MarketCandle>  $candles
     * @param  array<int, array{from: CarbonImmutable, to: CarbonImmutable, missingCandleCount: int}>  $gaps
     */
    public function __construct(
        public readonly array $candles,
        public readonly string $provider,
        public readonly bool $developmentProvider,
        public readonly string $freshnessStatus,
        public readonly string $source,
        public readonly ?CarbonImmutable $fetchedAt,
        public readonly ?CarbonImmutable $cachedAt,
        public readonly int $maxAgeSeconds,
        public readonly bool $complete,
        public readonly int $expectedCandleCount,
        public readonly array $gaps,
        public readonly ?string $failureCode = null,
        public readonly ?string $message = null,
    ) {}

    public function isAvailable(): bool
    {
        return $this->candles !== [];
    }
}
