<?php

namespace App\Domain\Market\Contracts;

use App\Models\Instrument;

interface MarketDataProvider
{
    public function getTicker(Instrument $instrument): MarketTicker;

    /**
     * @param  array<int, Instrument>  $instruments
     * @return array<string, MarketTicker>
     */
    public function getBatchTickers(array $instruments): array;

    /**
     * @return array<int, MarketCandle>
     */
    public function getCandles(
        Instrument $instrument,
        string $interval,
        \DateTimeInterface $from,
        \DateTimeInterface $to,
    ): array;

    public function health(): MarketProviderHealth;
}
