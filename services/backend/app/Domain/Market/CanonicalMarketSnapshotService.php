<?php

namespace App\Domain\Market;

use App\Domain\Market\Contracts\CanonicalMarketSnapshot;
use App\Domain\Market\Contracts\MarketDataProvider;
use App\Domain\Market\Exceptions\MarketDataUnavailableException;
use App\Models\Instrument;
use App\Models\MarketSnapshot;
use Carbon\CarbonImmutable;
use Illuminate\Support\Facades\Log;

final class CanonicalMarketSnapshotService
{
    private string $lastSource = 'provider';

    private ?CarbonImmutable $lastAsOf = null;

    private ?string $lastMessage = null;

    public function __construct(
        private readonly MarketDataProvider $provider,
        private readonly MarketSnapshotCache $snapshotCache,
    ) {}

    public function refresh(Instrument $instrument, string $timeframe = 'QUOTE'): CanonicalMarketSnapshot
    {
        $instrument->loadMissing('exchange');

        try {
            $snapshot = $this->snapshotCache->refreshInstrument($instrument);
            $this->markProviderSuccess($snapshot);

            return $this->fromStored($instrument, $snapshot, $timeframe, 'provider');
        } catch (\Throwable $exception) {
            $this->logProviderFailure($instrument, $exception);
            $snapshot = $this->snapshotCache->getCachedTicker($instrument);
            if ($snapshot === null) {
                throw new MarketDataUnavailableException($this->provider->name(), $exception);
            }

            $this->markStaleFallback([$snapshot]);

            return $this->fromStored($instrument, $snapshot, $timeframe, 'stale_cache', forceStale: true);
        }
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

        try {
            $storedSnapshots = $this->snapshotCache->refreshBatch($instruments);
            $this->markProviderSuccess(...$storedSnapshots);
            $source = 'provider';
            $forceStale = false;
        } catch (\Throwable $exception) {
            $this->logProviderFailure(null, $exception);
            $storedSnapshots = [];

            foreach ($instruments as $instrument) {
                $snapshot = $this->snapshotCache->getCachedTicker($instrument);
                if ($snapshot === null) {
                    throw new MarketDataUnavailableException($this->provider->name(), $exception);
                }
                $storedSnapshots[] = $snapshot;
            }

            $this->markStaleFallback($storedSnapshots);
            $source = 'stale_cache';
            $forceStale = true;
        }

        $contracts = [];

        foreach ($storedSnapshots as $index => $storedSnapshot) {
            $instrument = $instruments[$index];
            $contracts[(int) $instrument->id] = $this->fromStored(
                $instrument,
                $storedSnapshot,
                $timeframe,
                $source,
                $forceStale,
            );
        }

        return $contracts;
    }

    /** @return array<string, mixed> */
    public function providerState(): array
    {
        if ($this->lastSource === 'stale_cache') {
            return [
                'provider' => $this->provider->name(),
                'source' => 'stale_cache',
                'mode' => $this->provider->isDevelopmentOnly() ? 'development' : 'production',
                'developmentData' => $this->provider->isDevelopmentOnly(),
                'freshness' => 'stale',
                'asOf' => $this->lastAsOf?->toIso8601String(),
                'message' => $this->lastMessage,
            ];
        }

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
        string $source,
        bool $forceStale = false,
    ): CanonicalMarketSnapshot {
        $asOf = CarbonImmutable::instance($snapshot->provider_timestamp ?? $snapshot->cached_at)->utc();
        $instrument->setRelation('marketSnapshot', $snapshot);

        return new CanonicalMarketSnapshot(
            provider: $snapshot->provider,
            source: $source,
            symbol: $instrument->symbol,
            exchange: $instrument->exchange->name,
            timeframe: strtoupper($timeframe),
            price: bcadd((string) $snapshot->last_price, '0', (int) $instrument->price_scale),
            asOf: $asOf,
            freshness: $forceStale ? 'stale' : $this->freshnessFor($asOf),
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

    private function markProviderSuccess(MarketSnapshot ...$snapshots): void
    {
        $this->lastSource = 'provider';
        $this->lastMessage = null;
        $this->lastAsOf = collect($snapshots)
            ->map(fn (MarketSnapshot $snapshot) => CarbonImmutable::instance(
                $snapshot->provider_timestamp ?? $snapshot->cached_at,
            )->utc())
            ->sortDesc()
            ->first();
    }

    /** @param array<int, MarketSnapshot> $snapshots */
    private function markStaleFallback(array $snapshots): void
    {
        $this->lastSource = 'stale_cache';
        $this->lastMessage = 'The provider is unavailable. Previously cached market prices are shown.';
        $this->lastAsOf = collect($snapshots)
            ->map(fn (MarketSnapshot $snapshot) => CarbonImmutable::instance(
                $snapshot->provider_timestamp ?? $snapshot->cached_at,
            )->utc())
            ->sortDesc()
            ->first();
    }

    private function logProviderFailure(?Instrument $instrument, \Throwable $exception): void
    {
        Log::warning('Market ticker provider request failed.', [
            'provider' => $this->provider->name(),
            'instrument_id' => $instrument?->id,
            'exception' => $exception::class,
        ]);
    }
}
