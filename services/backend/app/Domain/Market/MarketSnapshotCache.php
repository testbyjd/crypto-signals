<?php

namespace App\Domain\Market;

use App\Domain\Market\Contracts\MarketDataProvider;
use App\Domain\Market\Contracts\MarketTicker;
use App\Models\Instrument;
use App\Models\MarketSnapshot;
use Illuminate\Support\Facades\Cache;

class MarketSnapshotCache
{
    public function __construct(
        private readonly MarketDataProvider $provider,
    ) {}

    public function refreshInstrument(Instrument $instrument): MarketSnapshot
    {
        $ticker = $this->provider->getTicker($instrument);

        return $this->storeSnapshot($instrument, $ticker);
    }

    /**
     * @param  array<int, Instrument>  $instruments
     * @return array<int, MarketSnapshot>
     */
    public function refreshBatch(array $instruments): array
    {
        $groups = [];
        foreach ($instruments as $index => $instrument) {
            $marketType = $instrument->market_type?->value ?? 'UNCLASSIFIED';
            $groups[$marketType][$index] = $instrument;
        }

        $snapshots = [];
        foreach ($groups as $marketInstruments) {
            // The provider contract keys tickers by symbol. Fetching each market
            // type separately prevents a shared symbol such as BTCUSDT from
            // ever resolving a futures quote for spot (or vice versa).
            $tickers = $this->provider->getBatchTickers(array_values($marketInstruments));

            foreach ($marketInstruments as $index => $instrument) {
                $ticker = $tickers[$instrument->symbol] ?? $this->provider->getTicker($instrument);
                $snapshots[$index] = $this->storeSnapshot($instrument, $ticker);
            }
        }

        ksort($snapshots, SORT_NUMERIC);

        return array_values($snapshots);
    }

    public function getCachedTicker(Instrument $instrument): ?MarketSnapshot
    {
        return Cache::remember(
            $this->cacheKey($instrument),
            (int) config('market_data.cache_ttl_seconds', 60),
            fn () => MarketSnapshot::query()
                ->where('instrument_id', $instrument->id)
                ->where('provider', $this->provider->name())
                ->first(),
        );
    }

    private function storeSnapshot(Instrument $instrument, MarketTicker $ticker): MarketSnapshot
    {
        $provider = $this->provider->name();

        $snapshot = MarketSnapshot::query()->updateOrCreate(
            [
                'instrument_id' => $instrument->id,
                'provider' => $provider,
            ],
            [
                'last_price' => $ticker->lastPrice,
                'change_percent_24h' => $ticker->changePercent24h,
                'high_24h' => $ticker->high24h,
                'low_24h' => $ticker->low24h,
                'volume_24h' => $ticker->volume24h,
                'provider_timestamp' => $ticker->providerTimestamp,
                'cached_at' => now(),
            ],
        );

        Cache::put(
            $this->cacheKey($instrument),
            $snapshot,
            (int) config('market_data.cache_ttl_seconds', 60),
        );

        return $snapshot;
    }

    private function cacheKey(Instrument $instrument): string
    {
        return 'market_snapshot:'.hash('sha256', $this->provider->name()).':'.$instrument->id;
    }
}
