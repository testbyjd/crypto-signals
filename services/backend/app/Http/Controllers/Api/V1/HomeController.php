<?php

namespace App\Http\Controllers\Api\V1;

use App\Domain\Market\MarketSnapshotCache;
use App\Domain\Shared\Enums\SignalStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\SignalSummaryResource;
use App\Models\DailyBrief;
use App\Models\Instrument;
use App\Models\Signal;
use Illuminate\Http\JsonResponse;

class HomeController extends Controller
{
    public function __invoke(MarketSnapshotCache $marketCache): JsonResponse
    {
        $instruments = Instrument::query()
            ->where('enabled', true)
            ->whereIn('symbol', ['BTCUSDT', 'ETHUSDT'])
            ->with('exchange')
            ->get();

        $marketCache->refreshBatch($instruments->all());

        // The same symbol exists on more than one exchange and market type, so
        // an unfiltered lookup returned BTCUSDT and ETHUSDT twice each. The home
        // pulse carries one row per symbol, so collapse them deterministically.
        $snapshots = Instrument::query()
            ->whereIn('symbol', ['BTCUSDT', 'ETHUSDT'])
            ->with(['marketSnapshot', 'exchange'])
            ->orderBy('symbol')
            ->orderBy('id')
            ->get()
            ->unique('symbol')
            ->values();

        $activeSignals = Signal::query()
            ->with(['instrument.exchange', 'targets'])
            ->whereIn('status', [SignalStatus::Published, SignalStatus::EntryTriggered])
            ->orderByDesc('published_at')
            ->limit(5)
            ->get();

        $recentOutcomes = Signal::query()
            ->with(['instrument.exchange', 'targets'])
            ->whereIn('status', [
                SignalStatus::TargetHit,
                SignalStatus::StopHit,
                SignalStatus::Expired,
                SignalStatus::CancelledBeforeEntry,
            ])
            ->orderByDesc('closed_at')
            ->limit(5)
            ->get();

        $brief = DailyBrief::query()
            ->whereNotNull('published_at')
            ->orderByDesc('brief_date')
            ->first();

        return response()->json([
            'data' => [
                'marketState' => $brief?->market_state->value ?? 'NEUTRAL',
                'marketPulse' => $snapshots->map(fn (Instrument $instrument) => [
                    'symbol' => $instrument->symbol,
                    'lastPrice' => $instrument->marketSnapshot
                        ? number_format((float) $instrument->marketSnapshot->last_price, 2, '.', '')
                        : null,
                    'changePercent24h' => $instrument->marketSnapshot?->change_percent_24h
                        ? number_format((float) $instrument->marketSnapshot->change_percent_24h, 2, '.', '')
                        : null,
                    'volume24h' => $instrument->marketSnapshot?->volume_24h !== null
                        ? number_format((float) $instrument->marketSnapshot->volume_24h, 8, '.', '')
                        : null,
                    'cachedAt' => $instrument->marketSnapshot?->cached_at?->utc()->toIso8601String(),
                ])->values(),
                'activeSignals' => SignalSummaryResource::collection($activeSignals),
                'recentOutcomes' => SignalSummaryResource::collection($recentOutcomes),
                'cacheTimestamps' => [
                    'marketData' => $snapshots->max(fn (Instrument $i) => $i->marketSnapshot?->cached_at?->utc()->toIso8601String()),
                    'signals' => Signal::query()->max('updated_at'),
                ],
            ],
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
            ],
        ]);
    }
}
