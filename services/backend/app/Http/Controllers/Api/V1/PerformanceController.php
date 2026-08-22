<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\PerformanceSnapshot;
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

    public function __invoke(Request $request): JsonResponse
    {
        $range = $request->string('range', '30d')->value();
        $marketType = strtoupper($request->string('market_type', 'all')->value());

        $snapshot = PerformanceSnapshot::query()
            ->where('range_key', $range)
            ->where('market_type_filter', $marketType === 'ALL' ? 'ALL' : $marketType)
            ->first();

        if ($snapshot === null) {
            $snapshot = $this->buildPlaceholderSnapshot($range, $marketType);
        }

        $triggered = (int) ($snapshot->triggered_count ?? $snapshot->sample_size);
        $tp1Eligible = max($triggered, 1);
        $tp1Hits = (int) ($snapshot->tp1_hits ?? 0);

        return response()->json([
            'data' => [
                'range' => $range,
                'marketType' => strtolower($marketType),
                'sampleSize' => $snapshot->sample_size,
                'publishedCount' => (int) ($snapshot->published_count ?? $snapshot->sample_size),
                'triggeredCount' => $triggered,
                'wins' => $snapshot->wins,
                'losses' => $snapshot->losses,
                'expired' => $snapshot->expired_count,
                'cancelled' => $snapshot->cancelled_count,
                'notTriggered' => $snapshot->not_triggered_count,
                'ambiguous' => $snapshot->ambiguous_count,
                'winRate' => $snapshot->win_rate !== null ? number_format((float) $snapshot->win_rate, 4, '.', '') : null,
                'tp1HitRate' => $triggered > 0
                    ? number_format($tp1Hits / $triggered, 4, '.', '')
                    : null,
                'tp1HitCount' => $tp1Hits,
                'tp1Eligible' => $triggered,
                'averageReturn' => $snapshot->average_return !== null
                    ? number_format((float) $snapshot->average_return, 4, '.', '')
                    : null,
                'maxLosingStreak' => (int) ($snapshot->max_losing_streak ?? 0),
                'methodologyVersion' => $snapshot->methodology_version,
                'exclusionsNote' => self::EXCLUSIONS_NOTE,
                'calculatedAt' => $snapshot->calculated_at->utc()->toIso8601String(),
            ],
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ]);
    }

    private function buildPlaceholderSnapshot(string $range, string $marketType): PerformanceSnapshot
    {
        return new PerformanceSnapshot([
            'range_key' => $range,
            'market_type_filter' => $marketType === 'ALL' ? 'ALL' : $marketType,
            'sample_size' => 0,
            'wins' => 0,
            'losses' => 0,
            'expired_count' => 0,
            'cancelled_count' => 0,
            'not_triggered_count' => 0,
            'ambiguous_count' => 0,
            'win_rate' => null,
            'methodology_version' => '1.0',
            'calculated_at' => now(),
        ]);
    }
}
