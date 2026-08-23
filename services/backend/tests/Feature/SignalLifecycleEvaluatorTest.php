<?php

namespace Tests\Feature;

use App\Domain\Performance\SignalLifecycleEvaluator;
use App\Domain\Performance\SignalOutcome;
use App\Domain\Performance\SignalOutcomeClassifier;
use App\Domain\Shared\Enums\MarketType;
use App\Domain\Shared\Enums\SignalDirection;
use App\Domain\Shared\Enums\SignalEventType;
use App\Domain\Shared\Enums\SignalStatus;
use App\Domain\Signals\SignalCorrectionService;
use Carbon\CarbonImmutable;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\Support\PerformanceScenarioBuilder;
use Tests\TestCase;

class SignalLifecycleEvaluatorTest extends TestCase
{
    use RefreshDatabase;

    private CarbonImmutable $publishedAt;

    protected function setUp(): void
    {
        parent::setUp();
        $this->publishedAt = CarbonImmutable::parse('2026-08-01T10:00:00Z');
    }

    public function test_long_spot_win_hits_tp1_before_stop(): void
    {
        $builder = new PerformanceScenarioBuilder(marketType: MarketType::Spot, direction: SignalDirection::Long);
        $expiresAt = $this->publishedAt->addHours(24);

        $signal = $builder->publishSignal(
            '61200.00',
            '61800.00',
            '59800.00',
            ['63200.00'],
            $this->publishedAt,
            $expiresAt,
        );

        $builder->addCandle($this->publishedAt->addHour(), '61600.00', '61900.00', '61500.00', '61700.00');
        $builder->addCandle($this->publishedAt->addHours(2), '61700.00', '63300.00', '61600.00', '63100.00');

        CarbonImmutable::setTestNow($this->publishedAt->addHours(3));
        $evaluated = app(SignalLifecycleEvaluator::class)->evaluate($signal);
        CarbonImmutable::setTestNow();

        $this->assertSame(SignalStatus::Won, $evaluated->status);
        $this->assertNotNull($evaluated->entry_triggered_at);
        $this->assertNotNull($evaluated->targets->first()->hit_at);
        $this->assertTrue($evaluated->closed_at?->equalTo($this->publishedAt->addHours(2)));
        $this->assertSame(
            [
                SignalEventType::Published,
                SignalEventType::EntryTriggered,
                SignalEventType::TargetHit,
            ],
            $evaluated->events->pluck('type')->all(),
        );
        $this->assertSame(SignalOutcome::Win, SignalOutcomeClassifier::classify($evaluated));
        $this->assertSame('2.7642', SignalOutcomeClassifier::normalizedReturn($evaluated));
    }

    public function test_long_futures_loss_hits_stop_before_tp1(): void
    {
        $builder = new PerformanceScenarioBuilder(marketType: MarketType::Futures, direction: SignalDirection::Long);
        $expiresAt = $this->publishedAt->addHours(24);

        $signal = $builder->publishSignal(
            '61200.00',
            '61800.00',
            '59800.00',
            ['63200.00'],
            $this->publishedAt,
            $expiresAt,
        );

        $builder->addCandle($this->publishedAt->addHour(), '61600.00', '61900.00', '61500.00', '61700.00');
        $builder->addCandle($this->publishedAt->addHours(2), '61700.00', '61800.00', '59700.00', '59900.00');

        CarbonImmutable::setTestNow($this->publishedAt->addHours(3));
        $evaluated = app(SignalLifecycleEvaluator::class)->evaluate($signal);
        CarbonImmutable::setTestNow();

        $this->assertSame(SignalStatus::Lost, $evaluated->status);
        $this->assertNotNull($evaluated->entry_triggered_at);
        $this->assertTrue($evaluated->closed_at?->equalTo($this->publishedAt->addHours(2)));
        $this->assertSame(
            [
                SignalEventType::Published,
                SignalEventType::EntryTriggered,
                SignalEventType::StopHit,
            ],
            $evaluated->events->pluck('type')->all(),
        );
        $this->assertSame('59800.00000000', (string) $evaluated->events->last()->market_price);
        $this->assertSame(SignalOutcome::Loss, SignalOutcomeClassifier::classify($evaluated));
        $this->assertSame('-2.7642', SignalOutcomeClassifier::normalizedReturn($evaluated));
    }

    public function test_short_spot_win(): void
    {
        $builder = new PerformanceScenarioBuilder(marketType: MarketType::Spot, direction: SignalDirection::Short);
        $expiresAt = $this->publishedAt->addHours(24);

        $signal = $builder->publishSignal(
            '60000.00',
            '60600.00',
            '61800.00',
            ['58000.00'],
            $this->publishedAt,
            $expiresAt,
        );

        $builder->addCandle($this->publishedAt->addHour(), '60400.00', '60500.00', '60100.00', '60200.00');
        $builder->addCandle($this->publishedAt->addHours(2), '60200.00', '60300.00', '57900.00', '58100.00');

        CarbonImmutable::setTestNow($this->publishedAt->addHours(3));
        $evaluated = app(SignalLifecycleEvaluator::class)->evaluate($signal);
        CarbonImmutable::setTestNow();

        $this->assertSame(SignalStatus::Won, $evaluated->status);
        $this->assertSame(SignalOutcome::Win, SignalOutcomeClassifier::classify($evaluated));
        $this->assertSame('3.8142', SignalOutcomeClassifier::normalizedReturn($evaluated));
    }

    public function test_short_futures_loss(): void
    {
        $builder = new PerformanceScenarioBuilder(marketType: MarketType::Futures, direction: SignalDirection::Short);
        $expiresAt = $this->publishedAt->addHours(24);

        $signal = $builder->publishSignal(
            '60000.00',
            '60600.00',
            '61800.00',
            ['58000.00'],
            $this->publishedAt,
            $expiresAt,
        );

        $builder->addCandle($this->publishedAt->addHour(), '60400.00', '60500.00', '60100.00', '60200.00');
        $builder->addCandle($this->publishedAt->addHours(2), '60200.00', '61900.00', '60100.00', '61700.00');

        CarbonImmutable::setTestNow($this->publishedAt->addHours(3));
        $evaluated = app(SignalLifecycleEvaluator::class)->evaluate($signal);
        CarbonImmutable::setTestNow();

        $this->assertSame(SignalStatus::Lost, $evaluated->status);
        $this->assertSame(SignalOutcome::Loss, SignalOutcomeClassifier::classify($evaluated));
    }

    public function test_multi_target_partial_then_full_win(): void
    {
        $builder = new PerformanceScenarioBuilder(direction: SignalDirection::Long);
        $expiresAt = $this->publishedAt->addHours(48);

        $signal = $builder->publishSignal(
            '61200.00',
            '61800.00',
            '59800.00',
            ['63200.00', '64800.00'],
            $this->publishedAt,
            $expiresAt,
        );

        $builder->addCandle($this->publishedAt->addHour(), '61600.00', '61900.00', '61500.00', '61700.00');
        $builder->addCandle($this->publishedAt->addHours(2), '61700.00', '63300.00', '61600.00', '63100.00');

        CarbonImmutable::setTestNow($this->publishedAt->addHours(3));
        $partial = app(SignalLifecycleEvaluator::class)->evaluate($signal->fresh(['targets', 'events', 'instrument']));
        CarbonImmutable::setTestNow();

        $this->assertSame(SignalStatus::TargetPartial, $partial->status);
        $this->assertNotNull($partial->targets->firstWhere('sequence', 1)?->hit_at);
        $this->assertNull($partial->targets->firstWhere('sequence', 2)?->hit_at);

        $builder->addCandle($this->publishedAt->addHours(4), '63100.00', '64900.00', '63000.00', '64700.00');

        CarbonImmutable::setTestNow($this->publishedAt->addHours(5));
        $final = app(SignalLifecycleEvaluator::class)->evaluate($partial->fresh(['targets', 'events', 'instrument']));
        CarbonImmutable::setTestNow();

        $this->assertSame(SignalStatus::Won, $final->status);
        $this->assertNotNull($final->targets->firstWhere('sequence', 2)?->hit_at);
        $this->assertSame(2, $final->events->where('type', SignalEventType::TargetHit)->count());
    }

    public function test_gap_entry_still_triggers(): void
    {
        $builder = new PerformanceScenarioBuilder(direction: SignalDirection::Long);
        $expiresAt = $this->publishedAt->addHours(24);

        $signal = $builder->publishSignal(
            '61200.00',
            '61800.00',
            '59800.00',
            ['63200.00'],
            $this->publishedAt,
            $expiresAt,
        );

        $builder->addCandle($this->publishedAt->addHour(), '62500.00', '63400.00', '61100.00', '63000.00');

        CarbonImmutable::setTestNow($this->publishedAt->addHours(2));
        $evaluated = app(SignalLifecycleEvaluator::class)->evaluate($signal);
        CarbonImmutable::setTestNow();

        $this->assertSame(SignalStatus::Won, $evaluated->status);
        $this->assertNotNull($evaluated->entry_triggered_at);
    }

    public function test_expired_without_entry(): void
    {
        $builder = new PerformanceScenarioBuilder(direction: SignalDirection::Long);
        $expiresAt = $this->publishedAt->addHours(2);

        $signal = $builder->publishSignal(
            '61200.00',
            '61800.00',
            '59800.00',
            ['63200.00'],
            $this->publishedAt,
            $expiresAt,
        );

        $builder->addCandle($this->publishedAt->addHour(), '59000.00', '59100.00', '58900.00', '59050.00');

        CarbonImmutable::setTestNow($expiresAt->addHour());
        $evaluated = app(SignalLifecycleEvaluator::class)->evaluate($signal);
        CarbonImmutable::setTestNow();

        $this->assertSame(SignalStatus::ExpiredNotTriggered, $evaluated->status);
        $this->assertNull($evaluated->entry_triggered_at);
        $this->assertTrue($evaluated->closed_at?->equalTo($expiresAt));
        $this->assertSame(
            [SignalEventType::Published, SignalEventType::Expired],
            $evaluated->events->pluck('type')->all(),
        );
        $this->assertSame('expired_without_entry', $evaluated->events->last()->payload_json['reason']);
        $this->assertSame(SignalOutcome::Expired, SignalOutcomeClassifier::classify($evaluated));
    }

    public function test_cancellation_before_entry_is_excluded_from_win_loss(): void
    {
        $builder = new PerformanceScenarioBuilder(direction: SignalDirection::Long);
        $expiresAt = $this->publishedAt->addHours(24);

        $signal = $builder->publishSignal(
            '61200.00',
            '61800.00',
            '59800.00',
            ['63200.00'],
            $this->publishedAt,
            $expiresAt,
        );

        app(SignalCorrectionService::class)->cancelBeforeEntry(
            $signal,
            $builder->admin(),
            'News invalidates setup.',
        );

        CarbonImmutable::setTestNow($this->publishedAt->addHours(2));
        $evaluated = app(SignalLifecycleEvaluator::class)->evaluate($signal->fresh(['targets', 'events', 'instrument']));
        CarbonImmutable::setTestNow();

        $this->assertSame(SignalStatus::CancelledBeforeEntry, $evaluated->status);
        $this->assertSame(SignalOutcome::Cancelled, SignalOutcomeClassifier::classify($evaluated));
    }

    public function test_same_candle_tp1_and_stop_is_ambiguous(): void
    {
        $builder = new PerformanceScenarioBuilder(direction: SignalDirection::Long);
        $expiresAt = $this->publishedAt->addHours(24);

        $signal = $builder->publishSignal(
            '61200.00',
            '61800.00',
            '59800.00',
            ['63200.00'],
            $this->publishedAt,
            $expiresAt,
        );

        $builder->addCandle($this->publishedAt->addHour(), '61600.00', '61900.00', '61500.00', '61700.00');
        $builder->addCandle($this->publishedAt->addHours(2), '61700.00', '63300.00', '59700.00', '61000.00');

        CarbonImmutable::setTestNow($this->publishedAt->addHours(3));
        $evaluated = app(SignalLifecycleEvaluator::class)->evaluate($signal);
        CarbonImmutable::setTestNow();

        $this->assertSame(SignalStatus::Ambiguous, $evaluated->status);
        $this->assertTrue(
            $evaluated->events->contains(fn ($event) => $event->type === SignalEventType::AmbiguousCandleDetected),
        );
        $this->assertSame(SignalOutcome::Ambiguous, SignalOutcomeClassifier::classify($evaluated));
    }
}
