<?php

namespace App\Domain\Performance;

use App\Domain\Shared\Enums\MarketType;
use App\Models\PerformanceSnapshot;
use App\Models\Signal;
use Illuminate\Support\Collection;

class PerformanceAggregator
{
    /** @var array<string, int> */
    public const RANGE_DAYS = [
        '7d' => 7,
        '30d' => 30,
        '90d' => 90,
    ];

    /**
     * @return array<int, PerformanceSnapshot>
     */
    public function rebuildAll(): array
    {
        $snapshots = [];

        foreach (array_keys(self::RANGE_DAYS) as $rangeKey) {
            foreach (['ALL', MarketType::Spot->value, MarketType::Futures->value] as $marketFilter) {
                $snapshots[] = $this->rebuildRange($rangeKey, $marketFilter);
            }
        }

        $snapshots[] = $this->rebuildRange('all', 'ALL');

        return $snapshots;
    }

    public function rebuildRange(string $rangeKey, string $marketTypeFilter = 'ALL'): PerformanceSnapshot
    {
        $signals = $this->signalsForRange($rangeKey, $marketTypeFilter);
        $metrics = $this->calculateMetrics($signals);

        return PerformanceSnapshot::query()->updateOrCreate(
            [
                'range_key' => $rangeKey,
                'market_type_filter' => $marketTypeFilter,
            ],
            array_merge($metrics, [
                'methodology_version' => '1.0',
                'calculated_at' => now(),
            ]),
        );
    }

    /**
     * @return Collection<int, Signal>
     */
    public function signalsForRange(string $rangeKey, string $marketTypeFilter): Collection
    {
        $query = Signal::query()
            ->with(['instrument.exchange', 'targets', 'events'])
            ->whereNotNull('published_at');

        if ($rangeKey !== 'all') {
            $days = self::RANGE_DAYS[$rangeKey] ?? 30;
            $query->where('published_at', '>=', now()->subDays($days));
        }

        if ($marketTypeFilter !== 'ALL') {
            $query->whereHas('instrument', fn ($q) => $q->where('market_type', $marketTypeFilter));
        }

        return $query->get();
    }

    /**
     * @param  Collection<int, Signal>  $signals
     * @return array<string, mixed>
     */
    public function calculateMetrics(Collection $signals): array
    {
        $published = $signals->count();
        $triggered = 0;
        $wins = 0;
        $losses = 0;
        $ambiguous = 0;
        $expired = 0;
        $cancelled = 0;
        $notTriggered = 0;
        $tp1Hits = 0;
        $tp2Hits = 0;
        $tp3Hits = 0;
        $returns = [];
        $currentLosingStreak = 0;
        $maxLosingStreak = 0;

        $closedSignals = $signals
            ->filter(fn (Signal $s) => $s->status->isClosed())
            ->sortBy('closed_at');

        foreach ($signals as $signal) {
            if ($signal->entry_triggered_at !== null) {
                $triggered++;
            }

            if ($signal->targets->firstWhere('sequence', 1)?->hit_at !== null) {
                $tp1Hits++;
            }
            if ($signal->targets->firstWhere('sequence', 2)?->hit_at !== null) {
                $tp2Hits++;
            }
            if ($signal->targets->firstWhere('sequence', 3)?->hit_at !== null) {
                $tp3Hits++;
            }
        }

        foreach ($closedSignals as $signal) {
            $outcome = SignalOutcomeClassifier::classify($signal);

            match ($outcome) {
                SignalOutcome::Win => (function () use (&$wins, &$currentLosingStreak, &$returns, $signal): void {
                    $wins++;
                    $currentLosingStreak = 0;
                    $normalized = SignalOutcomeClassifier::normalizedReturn($signal);
                    if ($normalized !== null) {
                        $returns[] = $normalized;
                    }
                })(),
                SignalOutcome::Loss => (function () use (&$losses, &$currentLosingStreak, &$maxLosingStreak, &$returns, $signal): void {
                    $losses++;
                    $currentLosingStreak++;
                    $maxLosingStreak = max($maxLosingStreak, $currentLosingStreak);
                    $normalized = SignalOutcomeClassifier::normalizedReturn($signal);
                    if ($normalized !== null) {
                        $returns[] = $normalized;
                    }
                })(),
                SignalOutcome::Ambiguous => (function () use (&$ambiguous, &$losses, &$currentLosingStreak, &$maxLosingStreak): void {
                    $ambiguous++;
                    $losses++;
                    $currentLosingStreak++;
                    $maxLosingStreak = max($maxLosingStreak, $currentLosingStreak);
                })(),
                SignalOutcome::Expired => $expired++,
                SignalOutcome::Cancelled => $cancelled++,
                SignalOutcome::NotTriggered => $notTriggered++,
                SignalOutcome::Open => null,
            };
        }

        $decided = $wins + $losses;
        $winRate = $decided > 0 ? bcdiv((string) $wins, (string) $decided, 4) : null;

        return [
            'sample_size' => $published,
            'published_count' => $published,
            'triggered_count' => $triggered,
            'wins' => $wins,
            'losses' => $losses,
            'expired_count' => $expired,
            'cancelled_count' => $cancelled,
            'not_triggered_count' => $notTriggered,
            'ambiguous_count' => $ambiguous,
            'tp1_hits' => $tp1Hits,
            'tp2_hits' => $tp2Hits,
            'tp3_hits' => $tp3Hits,
            'win_rate' => $winRate,
            'average_return' => $this->average($returns),
            'median_return' => $this->median($returns),
            'max_losing_streak' => $maxLosingStreak,
        ];
    }

    /**
     * @param  array<int, string>  $values
     */
    private function average(array $values): ?string
    {
        if ($values === []) {
            return null;
        }

        $sum = '0';
        foreach ($values as $value) {
            $sum = bcadd($sum, $value, 4);
        }

        return bcdiv($sum, (string) count($values), 4);
    }

    /**
     * @param  array<int, string>  $values
     */
    private function median(array $values): ?string
    {
        if ($values === []) {
            return null;
        }

        sort($values, SORT_NUMERIC);
        $middle = (int) floor(count($values) / 2);

        if (count($values) % 2 === 0) {
            return bcdiv(bcadd($values[$middle - 1], $values[$middle], 4), '2', 4);
        }

        return $values[$middle];
    }
}
