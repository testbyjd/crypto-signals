<?php

namespace App\Http\Controllers\Api\V1;

use App\Domain\Market\CanonicalMarketSnapshotService;
use App\Domain\Shared\Enums\SignalStatus;
use App\Http\Controllers\Controller;
use App\Http\Resources\SignalDetailResource;
use App\Http\Resources\SignalSummaryResource;
use App\Models\Signal;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class SignalFeedController extends Controller
{
    public function index(
        Request $request,
        CanonicalMarketSnapshotService $marketSnapshots,
    ): JsonResponse {
        $query = Signal::query()
            ->with(['instrument.exchange', 'targets'])
            ->whereNot('status', SignalStatus::Draft);

        $status = $request->string('status', 'active')->lower()->value();
        if ($status === 'active') {
            $query->whereIn('status', [SignalStatus::Published, SignalStatus::EntryTriggered]);
        } elseif ($status === 'closed') {
            $query->whereNotIn('status', [SignalStatus::Published, SignalStatus::EntryTriggered, SignalStatus::Draft]);
        }

        if ($request->filled('market_type') && $request->string('market_type')->lower() !== 'all') {
            $marketType = strtoupper($request->string('market_type')->value());
            $query->whereHas('instrument', fn ($q) => $q->where('market_type', $marketType));
        }

        if ($request->filled('direction')) {
            $query->where('direction', strtoupper($request->string('direction')->value()));
        }

        if ($request->filled('risk')) {
            $query->where('risk_level', strtoupper($request->string('risk')->value()));
        }

        if ($request->filled('search')) {
            $search = $request->string('search')->value();
            $query->whereHas('instrument', fn ($q) => $q->where('symbol', 'ilike', "%{$search}%"));
        }

        $query->orderByDesc('published_at');

        $paginator = $query->cursorPaginate(20);

        return response()->json([
            'data' => SignalSummaryResource::collection($paginator->items()),
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
                'nextCursor' => $paginator->nextCursor()?->encode(),
                'prevCursor' => $paginator->previousCursor()?->encode(),
                'marketData' => $marketSnapshots->providerState(),
            ],
        ]);
    }

    public function show(
        string $publicSlug,
        CanonicalMarketSnapshotService $marketSnapshots,
    ): JsonResponse {
        $signal = Signal::query()
            ->with(['instrument.exchange', 'targets', 'events'])
            ->where('public_slug', $publicSlug)
            ->whereNot('status', SignalStatus::Draft)
            ->firstOrFail();
        $marketSnapshot = $marketSnapshots->refresh($signal->instrument, $signal->timeframe);

        return response()->json([
            'data' => new SignalDetailResource($signal, $marketSnapshot),
            'meta' => [
                'serverTime' => now()->utc()->toIso8601String(),
                'marketData' => $marketSnapshots->providerState(),
            ],
        ]);
    }
}
