<?php

namespace App\Domain\Market;

use App\Domain\Market\Contracts\MarketDataProvider;
use App\Models\Instrument;
use Carbon\CarbonInterface;

class MarketDataIngestionService
{
    public function __construct(
        private readonly MarketDataProvider $provider,
        private readonly MarketSnapshotCache $snapshotCache,
        private readonly MarketCandleRepository $candleRepository,
    ) {}

    /**
     * @return array{instruments: int, snapshots: int}
     */
    public function ingestPrices(): array
    {
        $instruments = Instrument::query()->where('enabled', true)->get();
        $this->snapshotCache->refreshBatch($instruments->all());

        return [
            'instruments' => $instruments->count(),
            'snapshots' => $instruments->count(),
        ];
    }

    /**
     * @return array{instruments: int, candles: int}
     */
    public function ingestCandles(
        string $interval = '1h',
        ?CarbonInterface $from = null,
        ?CarbonInterface $to = null,
    ): array {
        $from ??= now()->subDays(7);
        $to ??= now();

        $instruments = Instrument::query()->where('enabled', true)->get();
        $totalCandles = 0;

        foreach ($instruments as $instrument) {
            $batch = $this->provider->getCandles(
                $instrument,
                $interval,
                $from,
                $to,
                (int) config('market_data.request_timeout_ms', 4000),
            );
            $totalCandles += $this->candleRepository->upsertCandles($instrument, $interval, $batch->candles);
        }

        return [
            'instruments' => $instruments->count(),
            'candles' => $totalCandles,
        ];
    }
}
