<?php

namespace Tests\Live;

use App\Domain\Market\CandleInterval;
use App\Domain\Market\Contracts\MarketDataProvider;
use App\Domain\Shared\Enums\MarketType;
use App\Models\Instrument;
use Carbon\CarbonImmutable;
use Tests\TestCase;

class BinanceMarketDataProviderLiveTest extends TestCase
{
    public function test_public_spot_and_futures_market_data(): void
    {
        if (getenv('RUN_BINANCE_LIVE_SMOKE') !== '1') {
            $this->markTestSkipped('Set RUN_BINANCE_LIVE_SMOKE=1 to call Binance public REST.');
        }

        config(['market_data.provider' => 'binance']);
        $this->app->forgetInstance(MarketDataProvider::class);
        $provider = app(MarketDataProvider::class);
        $to = CandleInterval::floor(CarbonImmutable::now('UTC'), '1h');
        $from = $to->subHour();

        $this->assertSame('binance', $provider->name());
        $this->assertFalse($provider->isDevelopmentOnly());

        foreach ([MarketType::Spot, MarketType::Futures] as $marketType) {
            $instrument = new Instrument([
                'symbol' => 'BTCUSDT',
                'base_asset' => 'BTC',
                'quote_asset' => 'USDT',
                'market_type' => $marketType,
                'price_scale' => 8,
                'quantity_scale' => 8,
                'enabled' => true,
            ]);
            $ticker = $provider->getTicker($instrument);
            $candles = $provider->getCandles($instrument, '1h', $from, $to, 4000);

            $this->assertSame('BTCUSDT', $ticker->symbol);
            $this->assertMatchesRegularExpression('/^\d+(?:\.\d+)?$/', $ticker->lastPrice);
            $this->assertNotEmpty($candles->candles);
        }
    }
}
