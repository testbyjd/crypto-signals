<?php

namespace App\Http\Controllers\Api\V1;

use App\Domain\Market\CandleInterval;
use App\Domain\Market\CanonicalMarketSnapshotService;
use App\Domain\Market\Contracts\CanonicalMarketSnapshot;
use App\Domain\Market\OhlcMarketDataResult;
use App\Domain\Market\OhlcMarketDataService;
use App\Domain\Shared\Enums\SignalStatus;
use App\Http\Controllers\Controller;
use App\Models\Signal;
use Carbon\CarbonImmutable;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

final class SignalCandleController extends Controller
{
    public function __invoke(
        Request $request,
        string $publicSlug,
        OhlcMarketDataService $marketData,
        CanonicalMarketSnapshotService $marketSnapshots,
    ): JsonResponse {
        $signal = Signal::query()
            ->with('instrument.exchange')
            ->where('public_slug', $publicSlug)
            ->whereNot('status', SignalStatus::Draft)
            ->firstOrFail();

        $interval = CandleInterval::forTimeframe($signal->timeframe);
        if ($interval === null) {
            return $this->unsupportedTimeframeResponse($signal, $marketSnapshots);
        }

        $range = $this->resolveRange($request, $signal, $interval);
        if ($range instanceof JsonResponse) {
            return $range;
        }
        [$from, $to] = $range;

        $result = $marketData->getCandles($signal->instrument, $interval, $from, $to);
        $marketSnapshot = $marketSnapshots->refresh($signal->instrument, $signal->timeframe);

        return $this->responseFor(
            $signal,
            $interval,
            $from,
            $to,
            $result,
            $marketSnapshot,
            $marketSnapshots->providerState(),
        );
    }

    /**
     * @return array{0: CarbonImmutable, 1: CarbonImmutable}|JsonResponse
     */
    private function resolveRange(Request $request, Signal $signal, string $interval): array|JsonResponse
    {
        try {
            $now = CarbonImmutable::now('UTC');
            $to = $request->filled('to')
                ? CarbonImmutable::parse($request->string('to')->value())->utc()
                : CarbonImmutable::instance($signal->closed_at ?? $now)->utc();
            if ($to->isAfter($now)) {
                return $this->rangeError('RANGE_IN_FUTURE', 'The candle range cannot extend into the future.');
            }

            $intervalSeconds = CandleInterval::seconds($interval);
            $defaultCount = max(2, (int) config('market_data.default_chart_candles', 240));
            $defaultFrom = CarbonImmutable::instance($signal->published_at ?? $to)
                ->utc()
                ->subSeconds($intervalSeconds * 12);
            $earliestDefault = $to->subSeconds($intervalSeconds * ($defaultCount - 1));
            if ($defaultFrom->isBefore($earliestDefault)) {
                $defaultFrom = $earliestDefault;
            }

            $from = $request->filled('from')
                ? CarbonImmutable::parse($request->string('from')->value())->utc()
                : $defaultFrom;
        } catch (\Throwable) {
            return $this->rangeError('INVALID_RANGE_TIMESTAMP', 'Range timestamps must be valid ISO-8601 values.');
        }

        $from = CandleInterval::floor($from, $interval);
        $to = CandleInterval::floor($to, $interval);
        if ($from->isAfter($to)) {
            return $this->rangeError('INVALID_RANGE_ORDER', 'The from timestamp must not be after the to timestamp.');
        }

        $count = intdiv($to->getTimestamp() - $from->getTimestamp(), CandleInterval::seconds($interval)) + 1;
        if ($count > (int) config('market_data.max_candles_per_request', 500)) {
            return $this->rangeError('RANGE_TOO_LARGE', 'The requested range contains too many candles.');
        }

        return [$from, $to];
    }

    private function responseFor(
        Signal $signal,
        string $interval,
        CarbonImmutable $from,
        CarbonImmutable $to,
        OhlcMarketDataResult $result,
        CanonicalMarketSnapshot $marketSnapshot,
        array $providerState,
    ): JsonResponse {
        $first = $result->candles[0] ?? null;
        $last = $result->candles === [] ? null : $result->candles[array_key_last($result->candles)];
        $now = CarbonImmutable::now('UTC');

        return response()->json([
            'data' => [
                'symbol' => $signal->instrument->symbol,
                'exchange' => $signal->instrument->exchange->name,
                'marketType' => $signal->instrument->market_type?->value,
                'timeframe' => $signal->timeframe,
                'interval' => $interval,
                'lastPrice' => $marketSnapshot->price,
                'lastPriceAt' => $marketSnapshot->asOf->toIso8601String(),
                'marketSnapshot' => $marketSnapshot->toArray(),
                'candles' => array_map(fn ($candle) => [
                    'timestamp' => CarbonImmutable::instance($candle->openTime)->utc()->toIso8601String(),
                    'open' => $candle->open,
                    'high' => $candle->high,
                    'low' => $candle->low,
                    'close' => $candle->close,
                    'volume' => $candle->volume,
                ], $result->candles),
            ],
            'meta' => [
                'serverTime' => $now->toIso8601String(),
                'provider' => $result->provider,
                'developmentProvider' => $result->developmentProvider,
                'availability' => $result->isAvailable() ? 'available' : 'unavailable',
                'freshness' => [
                    'status' => $result->freshnessStatus,
                    'source' => $result->source,
                    'fetchedAt' => $result->fetchedAt?->toIso8601String(),
                    'cachedAt' => $result->cachedAt?->toIso8601String(),
                    'ageSeconds' => $result->fetchedAt
                        ? (int) $now->diffInSeconds($result->fetchedAt, true)
                        : null,
                    'maxAgeSeconds' => $result->maxAgeSeconds,
                ],
                'range' => [
                    'from' => $from->toIso8601String(),
                    'to' => $to->toIso8601String(),
                    'actualFrom' => $first
                        ? CarbonImmutable::instance($first->openTime)->utc()->toIso8601String()
                        : null,
                    'actualTo' => $last
                        ? CarbonImmutable::instance($last->openTime)->utc()->toIso8601String()
                        : null,
                ],
                'completeness' => [
                    'complete' => $result->complete,
                    'expectedCandleCount' => $result->expectedCandleCount,
                    'returnedCandleCount' => count($result->candles),
                    'missingCandleCount' => array_sum(array_column($result->gaps, 'missingCandleCount')),
                    'gaps' => array_map(fn (array $gap) => [
                        'from' => $gap['from']->toIso8601String(),
                        'to' => $gap['to']->toIso8601String(),
                        'missingCandleCount' => $gap['missingCandleCount'],
                    ], $result->gaps),
                ],
                'failureCode' => $result->failureCode,
                'message' => $result->message,
                'marketData' => $providerState,
                'priceReconciliation' => $this->priceReconciliation(
                    $marketSnapshot,
                    $result,
                    $last,
                    $interval,
                ),
            ],
        ]);
    }

    /** @return array<string, mixed> */
    private function priceReconciliation(
        CanonicalMarketSnapshot $snapshot,
        OhlcMarketDataResult $result,
        mixed $lastCandle,
        string $interval,
    ): array {
        if ($lastCandle === null) {
            return [
                'status' => 'unavailable',
                'quotePrice' => $snapshot->price,
                'quoteAsOf' => $snapshot->asOf->toIso8601String(),
                'candleClose' => null,
                'candleOpenAt' => null,
                'sameProvider' => $snapshot->provider === $result->provider,
                'quoteSource' => $snapshot->source,
                'candleSource' => $result->source,
                'sameSource' => $snapshot->source === $result->source,
                'reason' => 'No latest candle is available to compare with the header quote.',
            ];
        }

        $matches = bccomp($snapshot->price, $lastCandle->close, 8) === 0;
        $candleOpenAt = CarbonImmutable::instance($lastCandle->openTime)->utc();
        $sameSource = $snapshot->source === $result->source;
        $reason = ! $sameSource
            ? "The header quote comes from {$snapshot->source} while the latest {$interval} candle range comes from {$result->source}; their values and timestamps are shown separately."
            : ($matches
                ? "The header quote matches the latest {$interval} candle close; the candle timestamp is its interval open."
                : "The header quote is newer than the latest {$interval} candle close, so their values and timestamps are shown separately.");

        return [
            'status' => $matches ? 'matched' : 'quote_newer_than_candle',
            'quotePrice' => $snapshot->price,
            'quoteAsOf' => $snapshot->asOf->toIso8601String(),
            'candleClose' => $lastCandle->close,
            'candleOpenAt' => $candleOpenAt->toIso8601String(),
            'sameProvider' => $snapshot->provider === $result->provider,
            'quoteSource' => $snapshot->source,
            'candleSource' => $result->source,
            'sameSource' => $sameSource,
            'reason' => $reason,
        ];
    }

    private function unsupportedTimeframeResponse(
        Signal $signal,
        CanonicalMarketSnapshotService $marketSnapshots,
    ): JsonResponse {
        $snapshot = $marketSnapshots->refresh($signal->instrument, $signal->timeframe);

        return response()->json([
            'data' => [
                'symbol' => $signal->instrument->symbol,
                'exchange' => $signal->instrument->exchange->name,
                'marketType' => $signal->instrument->market_type?->value,
                'timeframe' => $signal->timeframe,
                'interval' => null,
                'lastPrice' => $snapshot->price,
                'lastPriceAt' => $snapshot->asOf->toIso8601String(),
                'marketSnapshot' => $snapshot->toArray(),
                'candles' => [],
            ],
            'meta' => [
                'serverTime' => CarbonImmutable::now('UTC')->toIso8601String(),
                'provider' => 'none',
                'developmentProvider' => false,
                'availability' => 'unavailable',
                'freshness' => [
                    'status' => 'unavailable',
                    'source' => 'none',
                    'fetchedAt' => null,
                    'cachedAt' => null,
                    'ageSeconds' => null,
                    'maxAgeSeconds' => (int) config('market_data.freshness_max_age_seconds', 180),
                ],
                'range' => [
                    'from' => null,
                    'to' => null,
                    'actualFrom' => null,
                    'actualTo' => null,
                ],
                'completeness' => [
                    'complete' => false,
                    'expectedCandleCount' => 0,
                    'returnedCandleCount' => 0,
                    'missingCandleCount' => 0,
                    'gaps' => [],
                ],
                'failureCode' => 'UNSUPPORTED_TIMEFRAME',
                'message' => 'This signal timeframe is not supported for candles. No substitute interval was used.',
                'marketData' => $marketSnapshots->providerState(),
                'priceReconciliation' => [
                    'status' => 'unavailable',
                    'quotePrice' => $snapshot->price,
                    'quoteAsOf' => $snapshot->asOf->toIso8601String(),
                    'candleClose' => null,
                    'candleOpenAt' => null,
                    'sameProvider' => false,
                    'quoteSource' => $snapshot->source,
                    'candleSource' => 'none',
                    'sameSource' => false,
                    'reason' => 'This timeframe has no candle series to compare with the header quote.',
                ],
            ],
        ]);
    }

    private function rangeError(string $code, string $message): JsonResponse
    {
        return response()->json([
            'error' => [
                'code' => $code,
                'message' => $message,
            ],
        ], 422);
    }
}
