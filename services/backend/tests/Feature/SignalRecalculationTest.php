<?php

namespace Tests\Feature;

use App\Domain\Performance\SignalLifecycleEvaluator;
use App\Domain\Performance\SignalRecalculationService;
use App\Domain\Shared\Enums\SignalEventType;
use App\Domain\Shared\Enums\SignalStatus;
use App\Domain\Signals\ManualOutcomeOverrideService;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\Support\PerformanceScenarioBuilder;
use Tests\TestCase;

class SignalRecalculationTest extends TestCase
{
    use RefreshDatabase;

    public function test_recalculation_is_idempotent_for_known_fixture(): void
    {
        $publishedAt = CarbonImmutable::parse('2026-08-01T10:00:00Z');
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

        CarbonImmutable::setTestNow($publishedAt->addHours(3));

        $service = app(SignalRecalculationService::class);
        $first = $service->recalculate($signal);
        $eventCountAfterFirst = $first->events()->count();
        $second = $service->recalculate($signal->fresh(['targets', 'events', 'instrument']));

        CarbonImmutable::setTestNow();

        $this->assertSame(SignalStatus::Won, $first->status);
        $this->assertSame($first->status, $second->status);
        $this->assertSame(
            $first->entry_triggered_at?->toIso8601String(),
            $second->entry_triggered_at?->toIso8601String(),
        );
        $this->assertSame($eventCountAfterFirst, $second->events()->count());
    }

    public function test_manual_override_blocks_automatic_reclassification(): void
    {
        $publishedAt = CarbonImmutable::parse('2026-08-01T10:00:00Z');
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

        app(ManualOutcomeOverrideService::class)->override(
            $signal,
            $builder->admin(),
            SignalStatus::Lost,
            'Exchange outage required manual close.',
        );

        CarbonImmutable::setTestNow($publishedAt->addHours(3));
        $evaluated = app(SignalLifecycleEvaluator::class)->evaluate($signal->fresh(['targets', 'events', 'instrument']));
        CarbonImmutable::setTestNow();

        $this->assertSame(SignalStatus::Lost, $evaluated->status);
        $this->assertTrue(
            $evaluated->events->contains(fn ($event) => $event->type === SignalEventType::ManualOutcomeOverride),
        );
    }
}
