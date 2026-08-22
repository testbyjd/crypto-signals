<?php

namespace App\Domain\Performance;

use App\Models\Signal;
use Carbon\CarbonImmutable;
use Illuminate\Support\Collection;

final readonly class PerformanceAggregate
{
    /**
     * @param  array<string, mixed>  $metrics
     * @param  array<string, int>  $outcomeDistribution
     * @param  Collection<int, Signal>  $closedSignals
     */
    public function __construct(
        public string $rangeKey,
        public string $marketTypeFilter,
        public array $metrics,
        public array $outcomeDistribution,
        public Collection $closedSignals,
        public ?CarbonImmutable $rangeStart,
        public CarbonImmutable $rangeEnd,
        public int $minimumCompletedSetups,
    ) {}

    public function completedCount(): int
    {
        return (int) $this->metrics['wins'] + (int) $this->metrics['losses'];
    }

    public function hasSufficientData(): bool
    {
        return $this->completedCount() >= $this->minimumCompletedSetups;
    }
}
