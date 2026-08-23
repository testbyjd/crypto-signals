<?php

namespace Tests\Feature;

use App\Domain\Market\Contracts\MarketDataProvider;
use App\Models\Signal;
use Carbon\CarbonImmutable;
use Database\Seeders\DatabaseSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class MarketSnapshotConsistencyTest extends TestCase
{
    use RefreshDatabase;

    protected function tearDown(): void
    {
        CarbonImmutable::setTestNow();
        parent::tearDown();
    }

    public function test_every_eth_price_surface_uses_the_same_canonical_snapshot(): void
    {
        CarbonImmutable::setTestNow('2026-08-23T12:34:00Z');
        $this->seed(DatabaseSeeder::class);
        $slug = Signal::query()
            ->whereHas('instrument', fn ($query) => $query->where('symbol', 'ETHUSDT'))
            ->value('public_slug');
        $this->assertNotNull($slug);

        $home = $this->getJson('/v1/home')->assertOk();
        $watchlist = $this->getJson('/v1/markets/tickers?symbols=ETHUSDT')->assertOk();
        $signals = $this->getJson('/v1/signals')->assertOk();
        $detail = $this->getJson("/v1/signals/{$slug}")->assertOk();
        $candles = $this->getJson("/v1/signals/{$slug}/candles")->assertOk();

        $homeEth = collect($home->json('data.marketPulse'))->firstWhere('symbol', 'ETHUSDT');
        $canonicalPrice = $homeEth['marketSnapshot']['price'];
        $canonicalAsOf = $homeEth['marketSnapshot']['asOf'];
        $latestCandle = collect($candles->json('data.candles'))->last();

        $this->assertSame('3440.00', $canonicalPrice);
        $this->assertSame($canonicalPrice, $homeEth['lastPrice']);
        $this->assertSame($canonicalPrice, $watchlist->json('data.0.lastPrice'));
        $this->assertSame($canonicalPrice, $watchlist->json('data.0.marketSnapshot.price'));
        $this->assertSame($canonicalPrice, $detail->json('data.currentPrice'));
        $this->assertSame($canonicalPrice, $detail->json('data.marketSnapshot.price'));
        $this->assertSame($canonicalPrice, $candles->json('data.lastPrice'));
        $this->assertSame($canonicalPrice, $candles->json('data.marketSnapshot.price'));
        $this->assertSame($canonicalPrice, $latestCandle['close']);
        $this->assertSame($canonicalAsOf, $watchlist->json('data.0.marketSnapshot.asOf'));
        $this->assertSame($canonicalAsOf, $detail->json('data.marketSnapshot.asOf'));
        $this->assertSame($canonicalAsOf, $candles->json('data.marketSnapshot.asOf'));
        $this->assertSame('matched', $candles->json('meta.priceReconciliation.status'));
        $this->assertTrue($candles->json('meta.priceReconciliation.sameProvider'));
        $this->assertTrue($candles->json('meta.priceReconciliation.sameSource'));
        $this->assertStringContainsString(
            'candle timestamp is its interval open',
            $candles->json('meta.priceReconciliation.reason'),
        );

        foreach ([$home, $signals, $detail, $watchlist, $candles] as $response) {
            $response
                ->assertJsonPath('meta.marketData.provider', 'development-deterministic')
                ->assertJsonPath('meta.marketData.mode', 'development')
                ->assertJsonPath('meta.marketData.developmentData', true)
                ->assertJsonPath('meta.marketData.freshness', 'fresh');
        }

        $detail->assertJsonStructure([
            'data' => [
                'marketSnapshot' => [
                    'provider',
                    'source',
                    'symbol',
                    'exchange',
                    'timeframe',
                    'price',
                    'asOf',
                    'freshness',
                    'developmentData',
                ],
            ],
        ]);
    }

    public function test_production_refuses_the_deterministic_provider(): void
    {
        $this->app->detectEnvironment(fn () => 'production');
        $this->app->forgetInstance(MarketDataProvider::class);

        try {
            $this->app->make(MarketDataProvider::class);
            $this->fail('The development provider resolved in production.');
        } catch (\LogicException $exception) {
            $this->assertSame(
                'A development-only market-data provider cannot run in production.',
                $exception->getMessage(),
            );
        } finally {
            $this->app->detectEnvironment(fn () => 'testing');
            $this->app->forgetInstance(MarketDataProvider::class);
        }
    }
}
