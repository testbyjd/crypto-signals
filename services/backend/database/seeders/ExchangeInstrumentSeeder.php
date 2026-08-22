<?php

namespace Database\Seeders;

use App\Domain\Shared\Enums\MarketType;
use App\Models\Exchange;
use App\Models\Instrument;
use Illuminate\Database\Seeder;

class ExchangeInstrumentSeeder extends Seeder
{
    public function run(): void
    {
        $exchange = Exchange::query()->updateOrCreate(
            ['code' => 'BINANCE'],
            [
                'name' => 'Binance',
                'enabled' => true,
                'market_data_provider' => 'development-deterministic',
            ],
        );

        $instruments = [
            ['BTCUSDT', 'BTC', 'USDT', MarketType::Futures, 2, 4],
            ['BTCUSDT', 'BTC', 'USDT', MarketType::Spot, 2, 4],
            ['ETHUSDT', 'ETH', 'USDT', MarketType::Spot, 2, 4],
            ['ETHUSDT', 'ETH', 'USDT', MarketType::Futures, 2, 4],
            ['SOLUSDT', 'SOL', 'USDT', MarketType::Futures, 2, 4],
        ];

        foreach ($instruments as [$symbol, $base, $quote, $type, $priceScale, $qtyScale]) {
            Instrument::query()->updateOrCreate(
                [
                    'exchange_id' => $exchange->id,
                    'symbol' => $symbol,
                    'market_type' => $type,
                ],
                [
                    'base_asset' => $base,
                    'quote_asset' => $quote,
                    'price_scale' => $priceScale,
                    'quantity_scale' => $qtyScale,
                    'enabled' => true,
                ],
            );
        }
    }
}
