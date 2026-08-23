<?php

namespace Tests\Feature;

use App\Domain\Market\CanonicalMarketSnapshotService;
use App\Domain\Market\Contracts\MarketCandleBatch;
use App\Domain\Market\Contracts\MarketDataProvider;
use App\Domain\Market\Contracts\MarketProviderHealth;
use App\Domain\Market\Contracts\MarketTicker;
use App\Domain\Market\MarketSnapshotCache;
use App\Domain\Shared\Enums\MarketType;
use App\Models\Exchange;
use App\Models\Instrument;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Tests\TestCase;

class MarketSnapshotFailureTest extends TestCase
{
    use RefreshDatabase;

    protected function tearDown(): void
    {
        CarbonImmutable::setTestNow();
        parent::tearDown();
    }

    public function test_ticker_provider_failure_serves_an_explicit_stale_cached_snapshot(): void
    {
        CarbonImmutable::setTestNow('2026-08-23T12:00:00Z');
        Cache::flush();
        $provider = new ControllableTickerProvider;
        $this->app->instance(MarketDataProvider::class, $provider);
        $instrument = $this->instrument();
        $service = app(CanonicalMarketSnapshotService::class);

        $fresh = $service->refresh($instrument);
        $provider->fail = true;
        CarbonImmutable::setTestNow('2026-08-23T12:05:00Z');
        $fallback = $service->refresh($instrument);

        $this->assertSame('123.45000000', $fresh->price);
        $this->assertSame('provider', $fresh->source);
        $this->assertSame('123.45000000', $fallback->price);
        $this->assertSame('stale_cache', $fallback->source);
        $this->assertSame('stale', $fallback->freshness);
        $this->assertSame('stale_cache', $service->providerState()['source']);
        $this->assertSame('stale', $service->providerState()['freshness']);
    }

    public function test_ticker_provider_failure_without_cache_returns_explicit_unavailable_response(): void
    {
        Cache::flush();
        $provider = new ControllableTickerProvider;
        $provider->fail = true;
        $this->app->instance(MarketDataProvider::class, $provider);
        $this->instrument();

        $this->getJson('/v1/markets/tickers?symbols=BTCUSDT')
            ->assertStatus(503)
            ->assertExactJson([
                'error' => [
                    'code' => 'MARKET_DATA_UNAVAILABLE',
                    'message' => 'Market data is temporarily unavailable and no cached snapshot exists.',
                ],
            ]);
    }

    public function test_duplicate_symbols_are_batched_separately_by_market_type(): void
    {
        $provider = new ControllableTickerProvider;
        $this->app->instance(MarketDataProvider::class, $provider);
        $spot = $this->instrument();
        $futures = Instrument::query()->create([
            'exchange_id' => $spot->exchange_id,
            'symbol' => 'BTCUSDT',
            'base_asset' => 'BTC',
            'quote_asset' => 'USDT',
            'market_type' => MarketType::Futures,
            'price_scale' => 8,
            'quantity_scale' => 8,
            'enabled' => true,
        ]);

        $snapshots = app(MarketSnapshotCache::class)->refreshBatch([$spot, $futures]);

        $this->assertCount(2, $snapshots);
        $this->assertSame([['SPOT'], ['FUTURES']], $provider->batchMarketTypes);
    }

    private function instrument(): Instrument
    {
        $exchange = Exchange::query()->create([
            'code' => 'BINANCE',
            'name' => 'Binance',
            'enabled' => true,
            'market_data_provider' => 'binance',
        ]);

        return Instrument::query()->create([
            'exchange_id' => $exchange->id,
            'symbol' => 'BTCUSDT',
            'base_asset' => 'BTC',
            'quote_asset' => 'USDT',
            'market_type' => MarketType::Spot,
            'price_scale' => 8,
            'quantity_scale' => 8,
            'enabled' => true,
        ]);
    }
}

final class ControllableTickerProvider implements MarketDataProvider
{
    public bool $fail = false;

    /** @var array<int, array<int, string>> */
    public array $batchMarketTypes = [];

    public function name(): string
    {
        return 'test-ticker-provider';
    }

    public function isDevelopmentOnly(): bool
    {
        return false;
    }

    public function getTicker(Instrument $instrument): MarketTicker
    {
        if ($this->fail) {
            throw new \RuntimeException('Deliberate ticker provider failure.');
        }

        return new MarketTicker(
            symbol: $instrument->symbol,
            lastPrice: '123.45000000',
            changePercent24h: '1.2500',
            high24h: '124.00000000',
            low24h: '120.00000000',
            volume24h: '9876.54321000',
            providerTimestamp: CarbonImmutable::now('UTC'),
        );
    }

    public function getBatchTickers(array $instruments): array
    {
        if ($this->fail) {
            throw new \RuntimeException('Deliberate ticker provider failure.');
        }

        $this->batchMarketTypes[] = array_map(
            fn (Instrument $instrument): string => $instrument->market_type?->value ?? 'UNCLASSIFIED',
            $instruments,
        );

        $tickers = [];
        foreach ($instruments as $instrument) {
            $tickers[$instrument->symbol] = $this->getTicker($instrument);
        }

        return $tickers;
    }

    public function getCandles(
        Instrument $instrument,
        string $interval,
        \DateTimeInterface $from,
        \DateTimeInterface $to,
        int $timeoutMilliseconds,
    ): MarketCandleBatch {
        throw new \RuntimeException('Candles are not used in this test.');
    }

    public function health(): MarketProviderHealth
    {
        return new MarketProviderHealth(
            healthy: ! $this->fail,
            provider: $this->name(),
            lastSuccessAt: $this->fail ? null : CarbonImmutable::now('UTC'),
        );
    }
}
