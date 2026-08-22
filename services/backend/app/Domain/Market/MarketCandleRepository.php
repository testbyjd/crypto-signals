<?php

namespace App\Domain\Market;

use App\Domain\Market\Contracts\MarketCandle as MarketCandleDto;
use App\Domain\Market\Contracts\MarketDataProvider;
use App\Models\Instrument;
use App\Models\MarketCandle;
use Carbon\CarbonInterface;
use Illuminate\Support\Collection;

class MarketCandleRepository
{
    public function __construct(
        private readonly MarketDataProvider $provider,
    ) {}

    /**
     * @return Collection<int, MarketCandle>
     */
    public function candlesForSignal(
        Instrument $instrument,
        string $interval,
        CarbonInterface $from,
        CarbonInterface $to,
    ): Collection {
        return MarketCandle::query()
            ->where('instrument_id', $instrument->id)
            ->where('interval', $interval)
            ->where('provider', $this->provider->health()->provider)
            ->where('open_time', '>=', $from)
            ->where('open_time', '<=', $to)
            ->orderBy('open_time')
            ->get();
    }

    /**
     * @param  array<int, MarketCandleDto>  $candles
     */
    public function upsertCandles(Instrument $instrument, string $interval, array $candles): int
    {
        $provider = $this->provider->health()->provider;
        $count = 0;

        foreach ($candles as $candle) {
            MarketCandle::query()->updateOrCreate(
                [
                    'instrument_id' => $instrument->id,
                    'interval' => $interval,
                    'open_time' => $candle->openTime,
                    'provider' => $provider,
                ],
                [
                    'open' => $candle->open,
                    'high' => $candle->high,
                    'low' => $candle->low,
                    'close' => $candle->close,
                    'volume' => $candle->volume,
                ],
            );
            $count++;
        }

        return $count;
    }
}
