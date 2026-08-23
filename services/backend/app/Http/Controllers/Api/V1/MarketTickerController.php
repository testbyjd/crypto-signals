<?php

namespace App\Http\Controllers\Api\V1;

use App\Domain\Market\CanonicalMarketSnapshotService;
use App\Http\Controllers\Controller;
use App\Http\Resources\TickerResource;
use App\Models\Instrument;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class MarketTickerController extends Controller
{
    public function __invoke(Request $request, CanonicalMarketSnapshotService $marketSnapshots): JsonResponse
    {
        $symbols = collect(explode(',', $request->string('symbols')->value()))
            ->map(fn ($s) => trim(strtoupper($s)))
            ->filter()
            ->unique()
            ->values();

        $instruments = Instrument::query()
            ->whereIn('symbol', $symbols)
            ->with('exchange')
            ->orderBy('symbol')
            ->orderBy('id')
            ->get()
            ->unique('symbol')
            ->values();

        $canonicalSnapshots = $marketSnapshots->refreshMany($instruments->all());

        $snapshots = Instrument::query()
            ->whereIn('id', $instruments->pluck('id'))
            ->with(['marketSnapshot', 'exchange'])
            ->orderBy('symbol')
            ->get()
            ->filter(fn (Instrument $i) => $i->marketSnapshot !== null);

        return response()->json([
            'data' => $snapshots->map(function (Instrument $instrument) use ($canonicalSnapshots, $request) {
                $resource = new TickerResource(
                    $instrument->marketSnapshot,
                    $canonicalSnapshots[(int) $instrument->id],
                );

                return $resource->toArray($request);
            })->values(),
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
                'marketData' => $marketSnapshots->providerState(),
            ],
        ]);
    }
}
