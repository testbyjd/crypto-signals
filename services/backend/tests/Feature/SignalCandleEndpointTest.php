<?php

namespace Tests\Feature;

use App\Domain\Market\CandleInterval;
use App\Domain\Market\Contracts\MarketCandleBatch;
use App\Domain\Market\Contracts\MarketDataProvider;
use App\Domain\Market\Contracts\MarketProviderHealth;
use App\Domain\Market\Contracts\MarketTicker;
use App\Domain\Market\Providers\DeterministicDevelopmentMarketDataProvider;
use App\Models\Instrument;
use App\Models\Signal;
use Carbon\CarbonImmutable;
use Database\Seeders\DatabaseSeeder;
use Database\Seeders\ExchangeInstrumentSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Cache;
use Tests\TestCase;

class SignalCandleEndpointTest extends TestCase
{
    use RefreshDatabase;

    protected function tearDown(): void
    {
        CarbonImmutable::setTestNow();
        parent::tearDown();
    }

    public function test_development_provider_supports_every_signal_timeframe_with_complete_ohlcv(): void
    {
        $this->seed(ExchangeInstrumentSeeder::class);
        $instrument = Instrument::query()->firstOrFail();
        $provider = new DeterministicDevelopmentMarketDataProvider;
        $from = CarbonImmutable::parse('2026-08-20T00:00:00Z');

        foreach (CandleInterval::timeframeMap() as $interval) {
            $alignedFrom = CandleInterval::floor($from, $interval);
            $batch = $provider->getCandles(
                $instrument,
                $interval,
                $alignedFrom,
                $alignedFrom->addSeconds(CandleInterval::seconds($interval) * 2),
                250,
            );

            $this->assertCount(3, $batch->candles, "Interval {$interval} must return every requested candle.");
            $this->assertNotSame('', $batch->candles[0]->volume);
            $this->assertSame(
                $provider->getTicker($instrument)->lastPrice,
                $batch->candles[array_key_last($batch->candles)]->close,
                "Interval {$interval} must end at its development quote snapshot.",
            );
        }
    }

    public function test_endpoint_returns_complete_candles_and_reuses_the_cache(): void
    {
        CarbonImmutable::setTestNow('2026-08-23T12:34:00Z');
        $this->seed(DatabaseSeeder::class);
        Cache::flush();
        $provider = new ControllableCandleProvider;
        $this->app->instance(MarketDataProvider::class, $provider);
        $slug = Signal::query()->whereNotNull('public_slug')->value('public_slug');

        $first = $this->getJson("/v1/signals/{$slug}/candles")
            ->assertOk()
            ->assertJsonPath('meta.availability', 'available')
            ->assertJsonPath('meta.completeness.complete', true)
            ->assertJsonPath('meta.freshness.source', 'provider')
            ->assertJsonPath('meta.provider', 'test-candle-provider')
            ->assertJsonPath('meta.developmentProvider', false)
            ->assertJsonStructure([
                'data' => [
                    'candles' => [['timestamp', 'open', 'high', 'low', 'close', 'volume']],
                ],
                'meta' => [
                    'freshness' => ['status', 'source', 'fetchedAt', 'cachedAt', 'ageSeconds', 'maxAgeSeconds'],
                    'range' => ['from', 'to', 'actualFrom', 'actualTo'],
                    'completeness' => ['complete', 'expectedCandleCount', 'returnedCandleCount', 'missingCandleCount', 'gaps'],
                ],
            ]);

        $this->assertSame(4000, $provider->lastTimeoutMilliseconds);
        $this->assertSame(
            $first->json('meta.completeness.expectedCandleCount'),
            $first->json('meta.completeness.returnedCandleCount'),
        );

        $this->getJson("/v1/signals/{$slug}/candles")
            ->assertOk()
            ->assertJsonPath('meta.freshness.source', 'cache');
        $this->assertSame(1, $provider->candleRequests);
    }

    public function test_incomplete_provider_range_is_reported_without_filling_the_gap(): void
    {
        CarbonImmutable::setTestNow('2026-08-23T12:00:00Z');
        $this->seed(DatabaseSeeder::class);
        Cache::flush();
        $provider = new ControllableCandleProvider;
        $provider->omitMiddleCandle = true;
        $this->app->instance(MarketDataProvider::class, $provider);
        $slug = Signal::query()->whereNotNull('public_slug')->value('public_slug');

        $response = $this->getJson(
            "/v1/signals/{$slug}/candles?from=2026-08-23T00:00:00Z&to=2026-08-23T12:00:00Z",
        )
            ->assertOk()
            ->assertJsonPath('meta.completeness.complete', false)
            ->assertJsonPath('meta.completeness.missingCandleCount', 1)
            ->assertJsonCount(1, 'meta.completeness.gaps');

        $this->assertSame(
            $response->json('meta.completeness.returnedCandleCount') + 1,
            $response->json('meta.completeness.expectedCandleCount'),
        );
        $this->assertStringContainsString('not filled', $response->json('meta.message'));
    }

    public function test_provider_failure_returns_explicit_unavailable_response_without_candles(): void
    {
        CarbonImmutable::setTestNow('2026-08-23T12:00:00Z');
        $this->seed(DatabaseSeeder::class);
        Cache::flush();
        $provider = new ControllableCandleProvider;
        $provider->fail = true;
        $this->app->instance(MarketDataProvider::class, $provider);
        $slug = Signal::query()->whereNotNull('public_slug')->value('public_slug');

        $this->getJson("/v1/signals/{$slug}/candles")
            ->assertOk()
            ->assertJsonPath('data.candles', [])
            ->assertJsonPath('meta.availability', 'unavailable')
            ->assertJsonPath('meta.freshness.status', 'unavailable')
            ->assertJsonPath('meta.completeness.complete', false)
            ->assertJsonPath('meta.failureCode', 'PROVIDER_UNAVAILABLE');
    }

    public function test_provider_failure_can_fall_back_to_an_explicit_stale_cached_range(): void
    {
        CarbonImmutable::setTestNow('2026-08-23T12:00:00Z');
        $this->seed(DatabaseSeeder::class);
        Cache::flush();
        $provider = new ControllableCandleProvider;
        $this->app->instance(MarketDataProvider::class, $provider);
        $slug = Signal::query()->whereNotNull('public_slug')->value('public_slug');
        $path = "/v1/signals/{$slug}/candles?from=2026-08-23T00:00:00Z&to=2026-08-23T12:00:00Z";

        $this->getJson($path)->assertOk()->assertJsonPath('meta.freshness.source', 'provider');
        CarbonImmutable::setTestNow('2026-08-23T12:04:00Z');
        $provider->fail = true;

        $this->getJson($path)
            ->assertOk()
            ->assertJsonPath('meta.availability', 'available')
            ->assertJsonPath('meta.freshness.status', 'stale')
            ->assertJsonPath('meta.freshness.source', 'stale_cache')
            ->assertJsonPath('meta.failureCode', 'PROVIDER_UNAVAILABLE');
        $this->assertSame(2, $provider->candleRequests);
    }
}

final class ControllableCandleProvider implements MarketDataProvider
{
    public int $candleRequests = 0;

    public ?int $lastTimeoutMilliseconds = null;

    public bool $fail = false;

    public bool $omitMiddleCandle = false;

    public function name(): string
    {
        return 'test-candle-provider';
    }

    public function isDevelopmentOnly(): bool
    {
        return false;
    }

    public function getTicker(Instrument $instrument): MarketTicker
    {
        return new MarketTicker($instrument->symbol, '100.00');
    }

    public function getBatchTickers(array $instruments): array
    {
        return [];
    }

    public function getCandles(
        Instrument $instrument,
        string $interval,
        \DateTimeInterface $from,
        \DateTimeInterface $to,
        int $timeoutMilliseconds,
    ): MarketCandleBatch {
        $this->candleRequests++;
        $this->lastTimeoutMilliseconds = $timeoutMilliseconds;
        if ($this->fail) {
            throw new \RuntimeException('Deliberate provider failure.');
        }

        $delegate = new DeterministicDevelopmentMarketDataProvider;
        $batch = $delegate->getCandles($instrument, $interval, $from, $to, $timeoutMilliseconds);
        $candles = $batch->candles;
        if ($this->omitMiddleCandle && count($candles) > 2) {
            array_splice($candles, intdiv(count($candles), 2), 1);
        }

        return new MarketCandleBatch($candles, CarbonImmutable::now('UTC'));
    }

    public function health(): MarketProviderHealth
    {
        return new MarketProviderHealth(! $this->fail, $this->name(), CarbonImmutable::now('UTC'));
    }
}
