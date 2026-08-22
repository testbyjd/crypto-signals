<?php

namespace Tests\Feature;

use App\Domain\Performance\PerformanceAggregator;
use App\Domain\Performance\SignalLifecycleEvaluator;
use App\Domain\Performance\SignalRecalculationService;
use App\Domain\Shared\Enums\MarketType;
use App\Domain\Signals\SignalCorrectionService;
use App\Models\Signal;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\DB;
use Tests\Support\PerformanceScenarioBuilder;
use Tests\TestCase;

class PerformanceAggregatorTest extends TestCase
{
    use RefreshDatabase;

    public function test_aggregates_exact_expected_counts_for_fixture_set(): void
    {
        $publishedAt = CarbonImmutable::parse('2026-08-01T10:00:00Z');

        $this->seedWinScenario($publishedAt);
        $this->seedLossScenario($publishedAt->addHours(1));
        $this->seedAmbiguousScenario($publishedAt->addHours(2));
        $this->seedExpiredScenario($publishedAt->addHours(3));
        $this->seedCancelledScenario($publishedAt->addHours(4));

        CarbonImmutable::setTestNow($publishedAt->addDays(2));
        app(SignalRecalculationService::class)->evaluateAllActive();
        $snapshot = app(PerformanceAggregator::class)->rebuildRange('all', 'ALL');
        CarbonImmutable::setTestNow();

        $this->assertSame(5, $snapshot->sample_size);
        $this->assertSame(1, $snapshot->wins);
        $this->assertSame(2, $snapshot->losses);
        $this->assertSame(1, $snapshot->ambiguous_count);
        $this->assertSame(1, $snapshot->expired_count);
        $this->assertSame(1, $snapshot->cancelled_count);
        $this->assertSame('0.3333', $snapshot->win_rate);
    }

    public function test_performance_api_uses_the_same_records_for_metrics_and_curve_data(): void
    {
        $publishedAt = CarbonImmutable::parse('2026-08-01T10:00:00Z');

        $this->seedWinScenario($publishedAt);
        $this->seedLossScenario($publishedAt->addHours(1));
        $this->seedAmbiguousScenario($publishedAt->addHours(2));
        $this->seedExpiredScenario($publishedAt->addHours(3));
        $this->seedCancelledScenario($publishedAt->addHours(4));

        CarbonImmutable::setTestNow($publishedAt->addDays(2));
        $response = $this->getJson('/v1/performance?range=all');
        CarbonImmutable::setTestNow();

        $response->assertOk()->assertJsonPath('data.publishedCount', 5)
            ->assertJsonPath('data.triggeredCount', 3)
            ->assertJsonPath('data.wins', 1)
            ->assertJsonPath('data.losses', 2)
            ->assertJsonPath('data.confirmedLosses', 1)
            ->assertJsonPath('data.ambiguous', 1)
            ->assertJsonCount(5, 'data.closedRecords');

        $records = collect($response->json('data.closedRecords'));
        $this->assertSame(1, $records->where('outcome', 'WIN')->count());
        $this->assertSame(1, $records->where('outcome', 'LOSS')->count());
        $this->assertSame(1, $records->where('outcome', 'AMBIGUOUS')->count());
        $this->assertSame(2, $records->whereNotNull('normalizedReturn')->count());
    }

    public function test_market_type_segments_share_the_canonical_metrics_curve_and_distribution_path(): void
    {
        $publishedAt = CarbonImmutable::parse('2026-08-01T10:00:00Z');

        $this->seedWinScenario($publishedAt, MarketType::Spot);
        $this->seedAmbiguousScenario($publishedAt->addHour(), MarketType::Spot);
        $this->seedExpiredScenario($publishedAt->addHours(2), MarketType::Spot);
        $this->seedWinScenario($publishedAt->addHours(3), MarketType::Futures);
        $this->seedLossScenario($publishedAt->addHours(4), MarketType::Futures);
        $unclassified = $this->seedWinScenario($publishedAt->addHours(5), MarketType::Spot);
        // Simulate genuinely unclassified legacy data without going through
        // the model guard that protects market type after publication.
        DB::table('instruments')
            ->where('id', $unclassified->instrument_id)
            ->update(['market_type' => null]);

        CarbonImmutable::setTestNow($publishedAt->addDays(2));
        $response = $this->getJson('/v1/performance?range=all');
        $spotResponse = $this->getJson('/v1/performance?range=all&market_type=spot');
        $futuresResponse = $this->getJson('/v1/performance?range=all&market_type=futures');
        CarbonImmutable::setTestNow();

        $response->assertOk()
            ->assertJsonPath('data.publishedCount', 6)
            ->assertJsonPath('data.completedCount', 5)
            ->assertJsonPath('data.minimumCompletedSetups', 5)
            ->assertJsonPath('data.sufficientData', true)
            ->assertJsonPath('data.unclassifiedPublishedCount', 1)
            ->assertJsonPath('data.unclassifiedClosedCount', 1)
            ->assertJsonPath('data.marketTypeSegments.0.marketType', 'SPOT')
            ->assertJsonPath('data.marketTypeSegments.0.publishedCount', 3)
            ->assertJsonPath('data.marketTypeSegments.0.completedCount', 2)
            ->assertJsonPath('data.marketTypeSegments.0.sufficientData', false)
            ->assertJsonPath('data.marketTypeSegments.0.wins', 1)
            ->assertJsonPath('data.marketTypeSegments.0.losses', 1)
            ->assertJsonPath('data.marketTypeSegments.0.ambiguous', 1)
            ->assertJsonPath('data.marketTypeSegments.0.outcomeDistribution.WIN', 1)
            ->assertJsonPath('data.marketTypeSegments.0.outcomeDistribution.LOSS', 0)
            ->assertJsonPath('data.marketTypeSegments.0.outcomeDistribution.AMBIGUOUS', 1)
            ->assertJsonPath('data.marketTypeSegments.1.marketType', 'FUTURES')
            ->assertJsonPath('data.marketTypeSegments.1.publishedCount', 2)
            ->assertJsonPath('data.marketTypeSegments.1.completedCount', 2)
            ->assertJsonPath('data.marketTypeSegments.1.sufficientData', false)
            ->assertJsonPath('data.marketTypeSegments.1.wins', 1)
            ->assertJsonPath('data.marketTypeSegments.1.losses', 1)
            ->assertJsonCount(6, 'data.closedRecords')
            ->assertJsonCount(3, 'data.marketTypeSegments.0.closedRecords')
            ->assertJsonCount(2, 'data.marketTypeSegments.1.closedRecords');

        $spot = collect($response->json('data.marketTypeSegments.0.closedRecords'));
        $futures = collect($response->json('data.marketTypeSegments.1.closedRecords'));
        $allRecords = collect($response->json('data.closedRecords'));

        $this->assertTrue($spot->every(fn (array $record): bool => $record['marketType'] === 'SPOT'));
        $this->assertTrue($futures->every(fn (array $record): bool => $record['marketType'] === 'FUTURES'));
        $this->assertSame(1, $spot->whereNotNull('normalizedReturn')->count());
        $this->assertSame(2, $futures->whereNotNull('normalizedReturn')->count());
        $this->assertSame(1, $allRecords->whereNull('marketType')->count());
        $this->assertSame(
            $response->json('data.exclusionsNote'),
            $response->json('data.marketTypeSegments.0.exclusionsNote'),
        );
        $this->assertSame(
            $response->json('data.methodologyVersion'),
            $response->json('data.marketTypeSegments.1.methodologyVersion'),
        );
        $this->assertSame(
            $response->json('data.range'),
            $response->json('data.marketTypeSegments.0.range'),
        );

        $spotResponse->assertOk()
            ->assertJsonPath('data.marketType', 'spot')
            ->assertJsonPath('data.publishedCount', 3)
            ->assertJsonCount(3, 'data.closedRecords');
        $futuresResponse->assertOk()
            ->assertJsonPath('data.marketType', 'futures')
            ->assertJsonPath('data.publishedCount', 2)
            ->assertJsonCount(2, 'data.closedRecords');

        $this->assertTrue(collect($spotResponse->json('data.closedRecords'))->every(
            fn (array $record): bool => $record['marketType'] === 'SPOT',
        ));
        $this->assertTrue(collect($futuresResponse->json('data.closedRecords'))->every(
            fn (array $record): bool => $record['marketType'] === 'FUTURES',
        ));

        $this->assertSame(6, array_sum($response->json('data.outcomeDistribution')));
        $this->assertSame(3, array_sum($response->json('data.marketTypeSegments.0.outcomeDistribution')));
        $this->assertSame(2, array_sum($response->json('data.marketTypeSegments.1.outcomeDistribution')));
    }

    public function test_market_segment_is_sufficient_at_the_api_owned_threshold(): void
    {
        $publishedAt = CarbonImmutable::parse('2026-08-01T10:00:00Z');

        for ($index = 0; $index < 5; $index++) {
            $this->seedWinScenario(
                $publishedAt->addHours($index * 3),
                MarketType::Futures,
            );
        }

        CarbonImmutable::setTestNow($publishedAt->addDays(2));
        $response = $this->getJson('/v1/performance?range=all');
        CarbonImmutable::setTestNow();

        $response->assertOk()
            ->assertJsonPath('data.marketTypeSegments.1.marketType', 'FUTURES')
            ->assertJsonPath('data.marketTypeSegments.1.completedCount', 5)
            ->assertJsonPath('data.marketTypeSegments.1.minimumCompletedSetups', 5)
            ->assertJsonPath('data.marketTypeSegments.1.sufficientData', true)
            ->assertJsonPath('data.marketTypeSegments.1.winRate', '1.0000')
            ->assertJsonCount(5, 'data.marketTypeSegments.1.closedRecords');
    }

    public function test_snapshot_rebuild_covers_every_range_and_market_segment(): void
    {
        $snapshots = app(PerformanceAggregator::class)->rebuildAll();

        $this->assertCount(12, $snapshots);
        foreach (['7d', '30d', '90d', 'all'] as $range) {
            foreach (['ALL', 'SPOT', 'FUTURES'] as $marketType) {
                $this->assertDatabaseHas('performance_snapshots', [
                    'range_key' => $range,
                    'market_type_filter' => $marketType,
                ]);
            }
        }
    }

    private function seedWinScenario(
        CarbonImmutable $publishedAt,
        MarketType $marketType = MarketType::Spot,
    ): Signal {
        $builder = new PerformanceScenarioBuilder(marketType: $marketType);
        $signal = $builder->publishSignal(
            '61200.00',
            '61800.00',
            '59800.00',
            ['63200.00'],
            $publishedAt,
            $publishedAt->addHours(24),
        );
        $builder->addCandle($publishedAt->addHour(), '61600.00', '61900.00', '61500.00', '61700.00');
        $builder->addCandle($publishedAt->addHours(2), '61700.00', '63300.00', '61600.00', '63100.00');
        app(SignalLifecycleEvaluator::class)->evaluate($signal);

        return $signal;
    }

    private function seedLossScenario(
        CarbonImmutable $publishedAt,
        MarketType $marketType = MarketType::Spot,
    ): Signal {
        $builder = new PerformanceScenarioBuilder(marketType: $marketType);
        $signal = $builder->publishSignal(
            '61200.00',
            '61800.00',
            '59800.00',
            ['63200.00'],
            $publishedAt,
            $publishedAt->addHours(24),
        );
        $builder->addCandle($publishedAt->addHour(), '61600.00', '61900.00', '61500.00', '61700.00');
        $builder->addCandle($publishedAt->addHours(2), '61700.00', '61800.00', '59700.00', '59900.00');
        app(SignalLifecycleEvaluator::class)->evaluate($signal);

        return $signal;
    }

    private function seedAmbiguousScenario(
        CarbonImmutable $publishedAt,
        MarketType $marketType = MarketType::Spot,
    ): Signal {
        $builder = new PerformanceScenarioBuilder(marketType: $marketType);
        $signal = $builder->publishSignal(
            '61200.00',
            '61800.00',
            '59800.00',
            ['63200.00'],
            $publishedAt,
            $publishedAt->addHours(24),
        );
        $builder->addCandle($publishedAt->addHour(), '61600.00', '61900.00', '61500.00', '61700.00');
        $builder->addCandle($publishedAt->addHours(2), '61700.00', '63300.00', '59700.00', '61000.00');
        app(SignalLifecycleEvaluator::class)->evaluate($signal);

        return $signal;
    }

    private function seedExpiredScenario(
        CarbonImmutable $publishedAt,
        MarketType $marketType = MarketType::Spot,
    ): Signal {
        $builder = new PerformanceScenarioBuilder(marketType: $marketType);
        $signal = $builder->publishSignal(
            '61200.00',
            '61800.00',
            '59800.00',
            ['63200.00'],
            $publishedAt,
            $publishedAt->addHours(2),
        );
        $builder->addCandle($publishedAt->addHour(), '59000.00', '59100.00', '58900.00', '59050.00');
        CarbonImmutable::setTestNow($publishedAt->addHours(3));
        app(SignalLifecycleEvaluator::class)->evaluate($signal);
        CarbonImmutable::setTestNow();

        return $signal;
    }

    private function seedCancelledScenario(
        CarbonImmutable $publishedAt,
        MarketType $marketType = MarketType::Spot,
    ): Signal {
        $builder = new PerformanceScenarioBuilder(marketType: $marketType);
        $signal = $builder->publishSignal(
            '61200.00',
            '61800.00',
            '59800.00',
            ['63200.00'],
            $publishedAt,
            $publishedAt->addHours(24),
        );

        app(SignalCorrectionService::class)->cancelBeforeEntry(
            $signal,
            $builder->admin(),
            'Setup invalidated before entry.',
        );

        return $signal;
    }
}
