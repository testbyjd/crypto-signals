<?php

namespace App\Domain\Performance;

use App\Domain\Shared\Enums\SignalStatus;
use App\Models\Signal;

class SignalRecalculationService
{
    public function __construct(
        private readonly SignalLifecycleEvaluator $evaluator,
        private readonly PerformanceAggregator $aggregator,
    ) {}

    public function recalculate(Signal $signal): Signal
    {
        $evaluated = $this->evaluator->evaluate($signal->fresh(['instrument', 'targets', 'events']));

        $this->aggregator->rebuildAll();

        return $evaluated;
    }

    /**
     * @return array{evaluated: int}
     */
    public function evaluateAllActive(): array
    {
        $signals = Signal::query()
            ->whereNotNull('published_at')
            ->whereIn('status', [
                SignalStatus::Published,
                SignalStatus::EntryTriggered,
                SignalStatus::TargetPartial,
            ])
            ->get();

        foreach ($signals as $signal) {
            $this->evaluator->evaluate($signal);
        }

        $this->aggregator->rebuildAll();

        return ['evaluated' => $signals->count()];
    }
}
