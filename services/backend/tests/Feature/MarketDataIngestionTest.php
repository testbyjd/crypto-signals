<?php

namespace Tests\Feature;

use App\Domain\Market\MarketDataIngestionService;
use App\Models\Instrument;
use App\Models\MarketCandle;
use App\Models\MarketSnapshot;
use Database\Seeders\ExchangeInstrumentSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MarketDataIngestionTest extends TestCase
{
    use RefreshDatabase;

    public function test_price_ingestion_creates_snapshots(): void
    {
        $this->seed(ExchangeInstrumentSeeder::class);

        $result = app(MarketDataIngestionService::class)->ingestPrices();

        $this->assertGreaterThan(0, $result['instruments']);
        $this->assertSame(
            $result['instruments'],
            MarketSnapshot::query()->where('provider', 'development-deterministic')->count(),
        );
        $this->assertDatabaseMissing('market_snapshots', ['volume_24h' => null]);

        $this->getJson('/v1/markets/tickers?symbols=BTCUSDT,ETHUSDT')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.volume24h', '1234567.89000000');
    }

    public function test_candle_ingestion_upserts_ohlcv_rows(): void
    {
        $this->seed(ExchangeInstrumentSeeder::class);

        $before = MarketCandle::query()->count();
        $result = app(MarketDataIngestionService::class)->ingestCandles('1h');

        $this->assertGreaterThan(0, $result['candles']);
        $this->assertGreaterThan($before, MarketCandle::query()->count());
        $this->assertSame(
            Instrument::query()->where('enabled', true)->count(),
            MarketCandle::query()->distinct('instrument_id')->count('instrument_id'),
        );
    }
}
