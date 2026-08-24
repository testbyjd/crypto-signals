<?php

namespace App\Http\Controllers\Api\V1;

use App\Http\Controllers\Controller;
use App\Models\Instrument;
use Illuminate\Http\JsonResponse;

class MarketInstrumentController extends Controller
{
    public function __invoke(): JsonResponse
    {
        $instruments = Instrument::query()
            ->where('enabled', true)
            ->whereNotNull('market_type')
            ->whereHas('exchange', fn ($query) => $query->where('enabled', true))
            ->with('exchange')
            ->orderBy('symbol')
            ->orderBy('id')
            ->get()
            // Watchlists are symbol-based today, so expose one canonical,
            // backend-enabled instrument per addable symbol.
            ->unique('symbol')
            ->values();

        return response()->json([
            'data' => $instruments->map(fn (Instrument $instrument) => [
                'symbol' => $instrument->symbol,
                'exchange' => $instrument->exchange->name,
                'marketType' => $instrument->market_type->value,
                'baseAsset' => $instrument->base_asset,
                'quoteAsset' => $instrument->quote_asset,
            ])->values(),
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ]);
    }
}
