<?php

namespace Tests\Feature;

use App\Models\Exchange;
use App\Models\Instrument;
use Database\Seeders\ExchangeInstrumentSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MarketInstrumentTest extends TestCase
{
    use RefreshDatabase;

    public function test_catalogue_only_exposes_enabled_classified_instruments(): void
    {
        $this->seed(ExchangeInstrumentSeeder::class);

        Instrument::query()->where('symbol', 'SOLUSDT')->update(['enabled' => false]);

        $exchange = Exchange::query()->where('code', 'BINANCE')->firstOrFail();
        Instrument::query()->create([
            'exchange_id' => $exchange->id,
            'symbol' => 'XRPUSDT',
            'base_asset' => 'XRP',
            'quote_asset' => 'USDT',
            'market_type' => null,
            'price_scale' => 4,
            'quantity_scale' => 2,
            'enabled' => true,
        ]);

        $response = $this->getJson('/v1/markets/instruments')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonStructure([
                'data' => [[
                    'symbol',
                    'exchange',
                    'marketType',
                    'baseAsset',
                    'quoteAsset',
                ]],
                'meta' => ['serverTime'],
            ]);

        $symbols = collect($response->json('data'))->pluck('symbol');
        $this->assertEqualsCanonicalizing(['BTCUSDT', 'ETHUSDT'], $symbols->all());
        $this->assertNotContains('SOLUSDT', $symbols);
        $this->assertNotContains('XRPUSDT', $symbols);
    }
}
