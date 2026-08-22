<?php

namespace App\Domain\Market;

use App\Domain\Market\Contracts\MarketDataProvider;
use App\Domain\Market\Contracts\MarketTicker;
use App\Models\Instrument;
use App\Models\MarketSnapshot;
use Illuminate\Support\Facades\Cache;

class MarketSnapshotCache
{
    private const CACHE_TTL_SECONDS = 30;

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
        $tickers = $this->provider->getBatchTickers($instruments);
        $snapshots = [];

        foreach ($instruments as $instrument) {
            $ticker = $tickers[$instrument->symbol] ?? $this->provider->getTicker($instrument);
            $snapshots[] = $this->storeSnapshot($instrument, $ticker);
        }

        return $snapshots;
    }

    public function getCachedTicker(Instrument $instrument): ?MarketSnapshot
    {
        return Cache::remember(
            $this->cacheKey($instrument),
            self::CACHE_TTL_SECONDS,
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

        Cache::put($this->cacheKey($instrument), $snapshot, self::CACHE_TTL_SECONDS);

        return $snapshot;
    }

    private function cacheKey(Instrument $instrument): string
    {
        return 'market_snapshot:'.hash('sha256', $this->provider->name()).':'.$instrument->id;
    }
}
