<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\DailyBrief;
use Illuminate\Http\JsonResponse;

class ContentController extends Controller
{
    public function dailyBrief(): JsonResponse
    {
        $brief = DailyBrief::query()
            ->whereNotNull('published_at')
            ->orderByDesc('brief_date')
            ->firstOrFail();

        return response()->json([
            'data' => [
                'date' => $brief->brief_date->toDateString(),
                'marketState' => $brief->market_state->value,
                'title' => $brief->title,
                'summary' => $brief->summary,
                'publishedAt' => $brief->published_at?->utc()->toIso8601String(),
            ],
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ]);
    }

    public function legal(): JsonResponse
    {
        return response()->json([
            'data' => [
                'privacyPolicyUrl' => url('/legal/privacy'),
                'riskDisclosureUrl' => url('/legal/risk'),
                'supportUrl' => url('/legal/support'),
                'publicSignalBaseUrl' => url('/signals'),
                'performanceUrl' => url('/performance'),
            ],
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ]);
    }
}
