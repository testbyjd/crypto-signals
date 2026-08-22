<?php

namespace App\Http\Controllers\Api\V1;

use App\Domain\Performance\PerformanceAggregator;
use App\Domain\Performance\SignalOutcomeClassifier;
use App\Http\Controllers\Controller;
use App\Models\Signal;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PerformanceController extends Controller
{
    /**
     * PROJECT_MASTER_SPEC.md 5.5 requires the UI to state that these are excluded.
     * The API is the source of truth for the wording so web and mobile cannot drift.
     */
    public const EXCLUSIONS_NOTE = 'Headline performance is calculated without leverage. '
        .'Fees, spread, slippage and funding are not included. '
        .'Cancelled-before-entry and not-triggered setups are excluded from win-rate denominators. '
        .'Ambiguous same-candle outcomes are counted as losses in headline metrics and also shown separately.';

    public function __invoke(Request $request, PerformanceAggregator $aggregator): JsonResponse
    {
        $requestedRange = strtolower($request->string('range', '30d')->value());
        $range = in_array($requestedRange, ['7d', '30d', '90d', 'all'], true)
            ? $requestedRange
            : '30d';
        $marketType = strtoupper($request->string('market_type', 'all')->value());
        $marketType = in_array($marketType, ['ALL', 'SPOT', 'FUTURES'], true)
            ? $marketType
            : 'ALL';

        // Every value in this trust surface is calculated from this one
        // range-filtered collection. Snapshot rows remain available to the
        // public web page and rebuild command, but the API never mixes a
        // seeded aggregate with unrelated signal-feed rows.
        $signals = $aggregator->signalsForRange($range, $marketType);
        $metrics = $aggregator->calculateMetrics($signals);
        $triggered = (int) $metrics['triggered_count'];
        $tp1Hits = (int) $metrics['tp1_hits'];
        $closedRecords = $signals
            ->filter(fn (Signal $signal) => $signal->status->isClosed())
            ->sortByDesc(fn (Signal $signal) => $signal->closed_at ?? $signal->updated_at)
            ->values()
            ->map(fn (Signal $signal) => $this->closedRecord($signal));

        return response()->json([
            'data' => [
                'range' => $range,
                'marketType' => strtolower($marketType),
                'sampleSize' => (int) $metrics['sample_size'],
                'publishedCount' => (int) $metrics['published_count'],
                'triggeredCount' => $triggered,
                'wins' => (int) $metrics['wins'],
                // Per methodology, ambiguous outcomes are included in the
                // headline loss count and also exposed separately below.
                'losses' => (int) $metrics['losses'],
                'confirmedLosses' => max(
                    (int) $metrics['losses'] - (int) $metrics['ambiguous_count'],
                    0,
                ),
                'expired' => (int) $metrics['expired_count'],
                'cancelled' => (int) $metrics['cancelled_count'],
                'notTriggered' => (int) $metrics['not_triggered_count'],
                'ambiguous' => (int) $metrics['ambiguous_count'],
                'winRate' => $metrics['win_rate'],
                'tp1HitRate' => $triggered > 0
                    ? number_format($tp1Hits / $triggered, 4, '.', '')
                    : null,
                'tp1HitCount' => $tp1Hits,
                'tp1Eligible' => $triggered,
                'tp2HitCount' => (int) $metrics['tp2_hits'],
                'tp3HitCount' => (int) $metrics['tp3_hits'],
                'averageReturn' => $metrics['average_return'],
                'medianReturn' => $metrics['median_return'],
                'maxLosingStreak' => (int) $metrics['max_losing_streak'],
                'closedRecords' => $closedRecords,
                'methodologyVersion' => '1.0',
                'exclusionsNote' => self::EXCLUSIONS_NOTE,
                'calculatedAt' => now()->utc()->toIso8601String(),
            ],
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ]);
    }

    /**
     * @return array<string, string|null>
     */
    private function closedRecord(Signal $signal): array
    {
        $instrument = $signal->instrument;

        return [
            'slug' => $signal->public_slug,
            'pairLabel' => $instrument->base_asset.'/'.$instrument->quote_asset,
            'direction' => $signal->direction->value,
            'marketType' => $instrument->market_type->value,
            'outcome' => SignalOutcomeClassifier::classify($signal)->value,
            'closedAt' => ($signal->closed_at ?? $signal->updated_at)->utc()->toIso8601String(),
            'normalizedReturn' => SignalOutcomeClassifier::normalizedReturn($signal),
        ];
    }
}
