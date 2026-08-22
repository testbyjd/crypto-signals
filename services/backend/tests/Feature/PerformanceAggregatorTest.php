<?php

namespace Tests\Feature;

use App\Domain\Performance\PerformanceAggregator;
use App\Domain\Performance\SignalLifecycleEvaluator;
use App\Domain\Performance\SignalRecalculationService;
use App\Domain\Signals\SignalCorrectionService;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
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

    private function seedWinScenario(CarbonImmutable $publishedAt): void
    {
        $builder = new PerformanceScenarioBuilder;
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
    }

    private function seedLossScenario(CarbonImmutable $publishedAt): void
    {
        $builder = new PerformanceScenarioBuilder;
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
    }

    private function seedAmbiguousScenario(CarbonImmutable $publishedAt): void
    {
        $builder = new PerformanceScenarioBuilder;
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
    }

    private function seedExpiredScenario(CarbonImmutable $publishedAt): void
    {
        $builder = new PerformanceScenarioBuilder;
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
    }

    private function seedCancelledScenario(CarbonImmutable $publishedAt): void
    {
        $builder = new PerformanceScenarioBuilder;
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
    }
}
