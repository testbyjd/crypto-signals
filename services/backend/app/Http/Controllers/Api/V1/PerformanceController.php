<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\PerformanceSnapshot;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class PerformanceController extends Controller
{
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

        return response()->json([
            'data' => [
                'range' => $range,
                'marketType' => strtolower($marketType),
                'sampleSize' => $snapshot->sample_size,
                'wins' => $snapshot->wins,
                'losses' => $snapshot->losses,
                'expired' => $snapshot->expired_count,
                'cancelled' => $snapshot->cancelled_count,
                'notTriggered' => $snapshot->not_triggered_count,
                'ambiguous' => $snapshot->ambiguous_count,
                'winRate' => $snapshot->win_rate !== null ? number_format((float) $snapshot->win_rate, 4, '.', '') : null,
                'methodologyVersion' => $snapshot->methodology_version,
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
