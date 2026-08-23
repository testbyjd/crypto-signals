<?php

namespace App\Domain\Market;

use App\Domain\Market\Contracts\CanonicalMarketSnapshot;
use App\Domain\Market\Contracts\MarketDataProvider;
use App\Models\Instrument;
use App\Models\MarketSnapshot;
use Carbon\CarbonImmutable;

final class CanonicalMarketSnapshotService
{
    public function __construct(
        private readonly MarketDataProvider $provider,
        private readonly MarketSnapshotCache $snapshotCache,
    ) {}

    public function refresh(Instrument $instrument, string $timeframe = 'QUOTE'): CanonicalMarketSnapshot
    {
        $instrument->loadMissing('exchange');

        return $this->fromStored(
            $instrument,
            $this->snapshotCache->refreshInstrument($instrument),
            $timeframe,
        );
    }

    /**
     * @param  array<int, Instrument>  $instruments
     * @return array<int, CanonicalMarketSnapshot> Indexed by instrument ID.
     */
    public function refreshMany(array $instruments, string $timeframe = 'QUOTE'): array
    {
        if ($instruments === []) {
            return [];
        }

        foreach ($instruments as $instrument) {
            $instrument->loadMissing('exchange');
        }

        $storedSnapshots = $this->snapshotCache->refreshBatch($instruments);
        $contracts = [];

        foreach ($storedSnapshots as $index => $storedSnapshot) {
            $instrument = $instruments[$index];
            $contracts[(int) $instrument->id] = $this->fromStored(
                $instrument,
                $storedSnapshot,
                $timeframe,
            );
        }

        return $contracts;
    }

    /** @return array<string, mixed> */
    public function providerState(): array
    {
        $health = $this->provider->health();
        $asOf = $health->lastSuccessAt === null
            ? null
            : CarbonImmutable::instance($health->lastSuccessAt)->utc();

        return [
            'provider' => $this->provider->name(),
            'source' => 'provider',
            'mode' => $this->provider->isDevelopmentOnly() ? 'development' : 'production',
            'developmentData' => $this->provider->isDevelopmentOnly(),
            'freshness' => $health->healthy ? $this->freshnessFor($asOf) : 'unavailable',
            'asOf' => $asOf?->toIso8601String(),
            'message' => $health->message,
        ];
    }

    private function fromStored(
        Instrument $instrument,
        MarketSnapshot $snapshot,
        string $timeframe,
    ): CanonicalMarketSnapshot {
        $asOf = CarbonImmutable::instance($snapshot->provider_timestamp ?? $snapshot->cached_at)->utc();

        return new CanonicalMarketSnapshot(
            provider: $snapshot->provider,
            source: 'provider',
            symbol: $instrument->symbol,
            exchange: $instrument->exchange->name,
            timeframe: strtoupper($timeframe),
            price: bcadd((string) $snapshot->last_price, '0', (int) $instrument->price_scale),
            asOf: $asOf,
            freshness: $this->freshnessFor($asOf),
            developmentData: $this->provider->isDevelopmentOnly(),
        );
    }

    private function freshnessFor(?CarbonImmutable $asOf): string
    {
        if ($asOf === null) {
            return 'unavailable';
        }

        $ageSeconds = (int) CarbonImmutable::now('UTC')->diffInSeconds($asOf, true);

        return $ageSeconds > (int) config('market_data.freshness_max_age_seconds', 180)
            ? 'stale'
            : 'fresh';
    }
}
