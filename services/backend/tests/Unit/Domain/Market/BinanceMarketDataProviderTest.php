<?php

namespace Tests\Unit\Domain\Market;

use App\Domain\Market\CandleInterval;
use App\Domain\Market\Exceptions\BinanceMarketDataException;
use App\Domain\Market\Exceptions\BinanceRateLimitException;
use App\Domain\Market\OhlcMarketDataService;
use App\Domain\Market\Providers\BinanceMarketDataProvider;
use App\Domain\Shared\Enums\MarketType;
use App\Models\Instrument;
use Carbon\CarbonImmutable;
use Illuminate\Http\Client\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use PHPUnit\Framework\Attributes\DataProvider;
use Tests\TestCase;

class BinanceMarketDataProviderTest extends TestCase
{
    protected function setUp(): void
    {
        parent::setUp();
        Cache::flush();
        CarbonImmutable::setTestNow('2026-08-23T12:00:00Z');
    }

    protected function tearDown(): void
    {
        CarbonImmutable::setTestNow();
        parent::tearDown();
    }

    public function test_spot_ticker_parsing_preserves_decimal_strings_and_milliseconds(): void
    {
        Http::fake([
            'https://api.binance.com/api/v3/ticker/24hr*' => Http::response(
                $this->fixture('spot_ticker_24hr.json'),
            ),
        ]);

        $provider = $this->provider();
        $ticker = $provider->getTicker($this->instrument(MarketType::Spot));

        $this->assertSame('binance', $provider->name());
        $this->assertFalse($provider->isDevelopmentOnly());
        $this->assertSame('BTCUSDT', $ticker->symbol);
        $this->assertSame('61424.52000000', $ticker->lastPrice);
        $this->assertSame('-2.112', $ticker->changePercent24h);
        $this->assertSame('62987.12000000', $ticker->high24h);
        $this->assertSame('60812.34000000', $ticker->low24h);
        $this->assertSame('18234.56789012', $ticker->volume24h);
        $this->assertSame('2024-08-23 01:59:59.123', $ticker->providerTimestamp?->format('Y-m-d H:i:s.v'));

        Http::assertSent(function (Request $request): bool {
            return str_starts_with($request->url(), 'https://api.binance.com/api/v3/ticker/24hr')
                && $request['symbol'] === 'BTCUSDT'
                && ! $request->hasHeader('X-MBX-APIKEY');
        });
    }

    public function test_spot_batch_uses_the_selected_symbols_endpoint_once(): void
    {
        Http::fake([
            'https://api.binance.com/api/v3/ticker/24hr*' => Http::response(
                $this->fixture('spot_tickers_24hr.json'),
            ),
        ]);

        $tickers = $this->provider()->getBatchTickers([
            $this->instrument(MarketType::Spot, 'BTCUSDT'),
            $this->instrument(MarketType::Spot, 'ETHUSDT'),
        ]);

        $this->assertSame(['BTCUSDT', 'ETHUSDT'], array_keys($tickers));
        $this->assertSame('2625.87000000', $tickers['ETHUSDT']->lastPrice);
        Http::assertSentCount(1);
        Http::assertSent(function (Request $request): bool {
            return json_decode((string) $request['symbols'], true) === ['BTCUSDT', 'ETHUSDT']
                && $request['type'] === 'FULL';
        });
    }

    public function test_futures_ticker_and_klines_never_use_the_spot_host(): void
    {
        Http::fake(function (Request $request) {
            if (str_contains($request->url(), '/ticker/24hr')) {
                return Http::response($this->fixture('futures_ticker_24hr.json'));
            }

            return Http::response($this->fixture('futures_klines_1h.json'));
        });

        $instrument = $this->instrument(MarketType::Futures);
        $ticker = $this->provider()->getTicker($instrument);
        $batch = $this->provider()->getCandles(
            $instrument,
            '1h',
            CarbonImmutable::parse('2024-08-23T00:00:00Z'),
            CarbonImmutable::parse('2024-08-23T01:00:00Z'),
            2345,
        );

        $this->assertSame('61447.30000000', $ticker->lastPrice);
        $this->assertCount(2, $batch->candles);
        $this->assertSame('61119.10000000', $batch->candles[0]->open);
        $this->assertSame('61591.20000000', $batch->candles[1]->close);
        Http::assertSent(fn (Request $request): bool => str_starts_with(
            $request->url(),
            'https://fapi.binance.com/fapi/v1/',
        ));
        Http::assertNotSent(fn (Request $request): bool => str_starts_with(
            $request->url(),
            'https://api.binance.com/api/v3/',
        ));
    }

    #[DataProvider('signalTimeframes')]
    public function test_every_signal_timeframe_maps_to_a_binance_interval(
        string $timeframe,
        string $binanceInterval,
    ): void {
        $this->assertSame($binanceInterval, CandleInterval::forTimeframe($timeframe));
        $this->assertTrue(CandleInterval::isSupported($binanceInterval));
    }

    /** @return array<string, array{string, string}> */
    public static function signalTimeframes(): array
    {
        return [
            '15 minute' => ['15M', '15m'],
            '30 minute' => ['30M', '30m'],
            'one hour' => ['1H', '1h'],
            'four hour' => ['4H', '4h'],
            'one day' => ['1D', '1d'],
            'one week' => ['1W', '1w'],
        ];
    }

    public function test_invalid_numeric_price_payload_is_rejected_instead_of_float_cast(): void
    {
        $payload = $this->fixture('spot_ticker_24hr.json');
        $payload['lastPrice'] = 61424.52;
        Http::fake(['*' => Http::response($payload)]);

        $this->expectException(BinanceMarketDataException::class);
        $this->expectExceptionMessage('invalid decimal string');

        $this->provider()->getTicker($this->instrument(MarketType::Spot));
    }

    public function test_http_failure_is_reported_without_using_response_values(): void
    {
        Http::fake(['*' => Http::response(['code' => -1000, 'msg' => 'Internal error'], 500)]);

        $this->expectException(BinanceMarketDataException::class);
        $this->expectExceptionMessage('HTTP 500');

        $this->provider()->getTicker($this->instrument(MarketType::Spot));
    }

    #[DataProvider('rateLimitStatuses')]
    public function test_rate_limit_retry_after_suppresses_requests_until_cooldown_expires(int $status): void
    {
        Http::fakeSequence()
            ->push(['code' => -1003, 'msg' => 'Too many requests'], $status, ['Retry-After' => '7'])
            ->push($this->fixture('spot_ticker_24hr.json'));
        $provider = $this->provider();
        $instrument = $this->instrument(MarketType::Spot);

        try {
            $provider->getTicker($instrument);
            $this->fail('The Binance rate-limit response was accepted.');
        } catch (BinanceRateLimitException $exception) {
            $this->assertSame(7, $exception->retryAfterSeconds);
        }

        try {
            $provider->getTicker($instrument);
            $this->fail('A request was sent during the Binance cooldown.');
        } catch (BinanceRateLimitException $exception) {
            $this->assertSame(7, $exception->retryAfterSeconds);
        }

        Http::assertSentCount(1);
        CarbonImmutable::setTestNow('2026-08-23T12:00:08Z');

        $this->assertSame('61424.52000000', $provider->getTicker($instrument)->lastPrice);
        Http::assertSentCount(2);
    }

    /** @return array<string, array{int}> */
    public static function rateLimitStatuses(): array
    {
        return [
            'too many requests' => [429],
            'automatic ban' => [418],
        ];
    }

    public function test_provider_failure_uses_the_existing_ohlc_stale_cache_without_interpolation(): void
    {
        config([
            'market_data.cache_ttl_seconds' => 0,
            'market_data.fallback_cache_ttl_seconds' => 3600,
        ]);
        Http::fakeSequence()
            ->push($this->fixture('spot_klines_1h.json'))
            ->push(['code' => -1000, 'msg' => 'Internal error'], 500);
        $service = new OhlcMarketDataService($this->provider());
        $instrument = $this->instrument(MarketType::Spot);
        $from = CarbonImmutable::parse('2024-08-23T00:00:00Z');
        $to = CarbonImmutable::parse('2024-08-23T01:00:00Z');

        $fresh = $service->getCandles($instrument, '1h', $from, $to);
        $fallback = $service->getCandles($instrument, '1h', $from, $to);

        $this->assertSame('provider', $fresh->source);
        $this->assertSame('stale_cache', $fallback->source);
        $this->assertSame('stale', $fallback->freshnessStatus);
        $this->assertSame('PROVIDER_UNAVAILABLE', $fallback->failureCode);
        $this->assertCount(2, $fallback->candles);
        $this->assertSame('61123.45000000', $fallback->candles[0]->open);
        $this->assertSame('61587.34000000', $fallback->candles[1]->close);
        $this->assertTrue($fallback->complete);
    }

    private function provider(): BinanceMarketDataProvider
    {
        return app(BinanceMarketDataProvider::class);
    }

    private function instrument(MarketType $marketType, string $symbol = 'BTCUSDT'): Instrument
    {
        $instrument = new Instrument([
            'symbol' => $symbol,
            'base_asset' => str_replace('USDT', '', $symbol),
            'quote_asset' => 'USDT',
            'market_type' => $marketType,
            'price_scale' => 8,
            'quantity_scale' => 8,
            'enabled' => true,
        ]);
        $instrument->id = crc32($marketType->value.$symbol);

        return $instrument;
    }

    /** @return array<int|string, mixed> */
    private function fixture(string $filename): array
    {
        $contents = file_get_contents(dirname(__DIR__, 3).'/Fixtures/Binance/'.$filename);
        $this->assertNotFalse($contents);

        return json_decode($contents, true, flags: JSON_THROW_ON_ERROR);
    }
}
