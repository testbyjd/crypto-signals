<?php

namespace App\Http\Controllers\Api\V1;

use App\Domain\Market\Contracts\MarketDataProvider;
use App\Http\Controllers\Controller;
use App\Models\DailyBrief;
use App\Support\LegalUrls;
use Illuminate\Http\JsonResponse;

class BootstrapController extends Controller
{
    public function __invoke(MarketDataProvider $provider): JsonResponse
    {
        $health = $provider->health();
        $brief = DailyBrief::query()
            ->whereNotNull('published_at')
            ->orderByDesc('brief_date')
            ->first();

        return response()->json([
            'data' => [
                'appName' => 'Crypto Signals - Impax24',
                'minimumSupportedVersion' => '1.0.0',
                'legalUrls' => [
                    'privacyPolicy' => LegalUrls::privacyPolicy(),
                    'riskDisclosure' => LegalUrls::riskDisclosure(),
                    'support' => LegalUrls::support(),
                ],
                'supportedFilters' => [
                    'status' => ['active', 'closed', 'all'],
                    'marketType' => ['spot', 'futures', 'all'],
                    'direction' => ['long', 'short'],
                    'risk' => ['low', 'medium', 'high'],
                ],
                'marketDataHealth' => [
                    'status' => $health->healthy ? 'healthy' : 'degraded',
                    'provider' => $health->provider,
                    'lastSuccessAt' => $health->lastSuccessAt?->utc()->toIso8601String(),
                    'message' => $health->message,
                ],
                'dailyBrief' => $brief ? [
                    'date' => $brief->brief_date->toDateString(),
                    'marketState' => $brief->market_state->value,
                    'title' => $brief->title,
                    'summary' => $brief->summary,
                    'publishedAt' => $brief->published_at?->utc()->toIso8601String(),
                ] : null,
            ],
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ]);
    }
}
