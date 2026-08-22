<?php

namespace App\Domain\Market\Contracts;

final class MarketCandleBatch
{
    /**
     * @param  array<int, MarketCandle>  $candles
     */
    public function __construct(
        public readonly array $candles,
        public readonly \DateTimeInterface $fetchedAt,
    ) {}
}
