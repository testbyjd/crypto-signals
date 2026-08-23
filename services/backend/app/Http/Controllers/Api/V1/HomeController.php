<?php

namespace App\Http\Controllers\Api\V1;

use App\Domain\Market\CanonicalMarketSnapshotService;
use App\Domain\Shared\Enums\SignalStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\SignalSummaryResource;
use App\Models\DailyBrief;
use App\Models\Instrument;
use App\Models\Signal;
use Illuminate\Http\JsonResponse;

class HomeController extends Controller
{
    public function __invoke(CanonicalMarketSnapshotService $marketSnapshots): JsonResponse
    {
        $instruments = Instrument::query()
            ->where('enabled', true)
            ->whereIn('symbol', ['BTCUSDT', 'ETHUSDT'])
            ->with('exchange')
            ->orderBy('symbol')
            ->orderBy('id')
            ->get()
            ->unique('symbol')
            ->values();
        $snapshots = $marketSnapshots->refreshMany($instruments->all());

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
                'marketPulse' => $instruments->map(function (Instrument $instrument) use ($snapshots) {
                    $snapshot = $snapshots[(int) $instrument->id];

                    return [
                        'symbol' => $instrument->symbol,
                        'exchange' => $instrument->exchange->name,
                        'lastPrice' => $snapshot->price,
                        'changePercent24h' => $instrument->marketSnapshot?->change_percent_24h !== null
                            ? bcadd((string) $instrument->marketSnapshot->change_percent_24h, '0', 2)
                            : null,
                        'volume24h' => $instrument->marketSnapshot?->volume_24h !== null
                            ? bcadd((string) $instrument->marketSnapshot->volume_24h, '0', 8)
                            : null,
                        'cachedAt' => $snapshot->asOf->toIso8601String(),
                        'marketSnapshot' => $snapshot->toArray(),
                    ];
                })->values(),
                'activeSignals' => SignalSummaryResource::collection($activeSignals),
                'recentOutcomes' => SignalSummaryResource::collection($recentOutcomes),
                'cacheTimestamps' => [
                    'marketData' => collect($snapshots)->max(
                        fn ($snapshot) => $snapshot->asOf->toIso8601String(),
                    ),
                    'signals' => Signal::query()->max('updated_at'),
                ],
            ],
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
                'marketData' => $marketSnapshots->providerState(),
            ],
        ]);
    }
}
