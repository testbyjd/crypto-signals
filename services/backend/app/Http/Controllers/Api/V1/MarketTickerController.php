<?php

namespace App\Http\Controllers\Api\V1;

use App\Domain\Market\MarketSnapshotCache;
use App\Http\Controllers\Controller;
use App\Http\Resources\TickerResource;
use App\Models\Instrument;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class MarketTickerController extends Controller
{
    public function __invoke(Request $request, MarketSnapshotCache $marketCache): JsonResponse
    {
        $symbols = collect(explode(',', $request->string('symbols')->value()))
            ->map(fn ($s) => trim(strtoupper($s)))
            ->filter()
            ->unique()
            ->values();

        $instruments = Instrument::query()
            ->whereIn('symbol', $symbols)
            ->with(['exchange', 'marketSnapshot'])
            ->get()
            ->keyBy('symbol');

        $marketCache->refreshBatch($instruments->values()->all());

        $snapshots = Instrument::query()
            ->whereIn('symbol', $symbols)
            ->with(['marketSnapshot', 'exchange'])
            ->get()
            ->filter(fn (Instrument $i) => $i->marketSnapshot !== null);

        return response()->json([
            'data' => TickerResource::collection($snapshots->pluck('marketSnapshot')),
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ]);
    }
}
