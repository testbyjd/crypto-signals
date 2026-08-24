<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\DailyBrief;
use App\Support\FinancialDisclaimer;
use App\Support\LegalUrls;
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
                'privacyPolicyUrl' => LegalUrls::privacyPolicy(),
                'riskDisclosureUrl' => LegalUrls::riskDisclosure(),
                'supportUrl' => LegalUrls::support(),
                'supportEmail' => LegalUrls::supportEmail(),
                'publicSignalBaseUrl' => LegalUrls::publicSignalBase(),
                'performanceUrl' => LegalUrls::performance(),
                'financialDisclaimer' => FinancialDisclaimer::TEXT,
            ],
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ]);
    }
}
