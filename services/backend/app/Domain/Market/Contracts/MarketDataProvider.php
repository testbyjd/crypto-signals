<?php

namespace App\Domain\Market\Contracts;

use App\Models\Instrument;

interface MarketDataProvider
{
    /** Stable adapter identifier used for cache and persistence isolation. */
    public function name(): string;

    /** True only for providers whose values must never be presented as production data. */
    public function isDevelopmentOnly(): bool;

    public function getTicker(Instrument $instrument): MarketTicker;

    /**
     * @param  array<int, Instrument>  $instruments
     * @return array<string, MarketTicker>
     */
    public function getBatchTickers(array $instruments): array;

    /**
     * Providers that perform network I/O must apply the supplied timeout to
     * the complete upstream request, including connection establishment.
     */
    public function getCandles(
        Instrument $instrument,
        string $interval,
        \DateTimeInterface $from,
        \DateTimeInterface $to,
        int $timeoutMilliseconds,
    ): MarketCandleBatch;

    public function health(): MarketProviderHealth;
}
