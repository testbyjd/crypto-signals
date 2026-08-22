<?php

namespace App\Domain\Performance;

use App\Domain\Market\MarketCandleRepository;
use App\Domain\Shared\Enums\EventSource;
use App\Domain\Shared\Enums\SignalEventType;
use App\Domain\Shared\Enums\SignalStatus;
use App\Domain\Signals\SignalEventRecorder;
use App\Models\MarketCandle;
use App\Models\Signal;
use App\Models\SignalEvent;
use App\Models\SignalTarget;
use Carbon\CarbonInterface;
use Illuminate\Support\Collection;

class SignalLifecycleEvaluator
{
    public function __construct(
        private readonly MarketCandleRepository $candleRepository,
        private readonly SignalEventRecorder $eventRecorder,
    ) {}

    public function evaluate(Signal $signal): Signal
    {
        $signal->load(['instrument', 'targets', 'events']);

        if ($signal->status === SignalStatus::Draft) {
            return $signal;
        }

        if ($signal->status === SignalStatus::CancelledBeforeEntry) {
            return $signal;
        }

        $manualOverride = $this->latestManualOverride($signal);
        if ($manualOverride !== null) {
            $this->applyManualOverride($signal, $manualOverride);

            return $signal->fresh(['instrument', 'targets', 'events']);
        }

        $interval = TimeframeIntervalMapper::toCandleInterval($signal->timeframe);
        $publishedAt = $signal->published_at ?? now();
        $horizon = TimeframeIntervalMapper::evaluationHorizon($signal);

        /** @var Collection<int, MarketCandle> $candles */
        $candles = $this->candleRepository->candlesForSignal(
            $signal->instrument,
            $interval,
            $publishedAt,
            $horizon,
        );

        $this->resetProjectionFields($signal);

        $entryTriggered = false;
        $entryAt = null;
        $tp1Hit = false;
        $terminal = false;

        $targets = $signal->targets->sortBy('sequence')->values();
        $entryMin = (string) $signal->entry_min;
        $entryMax = (string) $signal->entry_max;
        $stopLoss = (string) $signal->stop_loss;
        $direction = $signal->direction;

        foreach ($candles as $candle) {
            $openTime = $candle->open_time;
            $high = (string) $candle->high;
            $low = (string) $candle->low;

            if ($openTime->lt($publishedAt)) {
                continue;
            }

            if (! $entryTriggered) {
                if ($openTime->gt($signal->expires_at)) {
                    $this->closeExpiredNotTriggered($signal, $signal->expires_at);
                    $terminal = true;
                    break;
                }

                if (! CandleSequenceAnalyzer::candleOverlapsEntryZone($high, $low, $entryMin, $entryMax)) {
                    continue;
                }

                $entryTriggered = true;
                $entryAt = $openTime;
                $signal->status = SignalStatus::EntryTriggered;
                $signal->entry_triggered_at = $openTime;
                $signal->save();

                $this->eventRecorder->record(
                    $signal,
                    SignalEventType::EntryTriggered,
                    EventSource::Engine,
                    marketPrice: CandleSequenceAnalyzer::entryMidpoint($entryMin, $entryMax),
                    payload: ['candleOpenTime' => $openTime->utc()->toIso8601String()],
                    occurredAt: $openTime,
                    idempotencyKey: $this->eventKey($signal, SignalEventType::EntryTriggered, $openTime),
                );
            }

            if ($terminal) {
                break;
            }

            $nextTarget = $targets->first(fn (SignalTarget $t) => $t->hit_at === null);

            if ($nextTarget === null) {
                $this->closeAsWin($signal, $openTime);
                $terminal = true;
                break;
            }

            $stopTouched = CandleSequenceAnalyzer::isStopTouched($direction, $high, $low, $stopLoss);
            $targetTouched = CandleSequenceAnalyzer::isTargetTouched(
                $direction,
                $high,
                $low,
                (string) $nextTarget->price,
            );

            if (! $tp1Hit && $stopTouched && $targetTouched && $nextTarget->sequence === 1) {
                $this->closeAmbiguous($signal, $openTime, $high, $low, $stopLoss, (string) $nextTarget->price);
                $terminal = true;
                break;
            }

            if (! $tp1Hit && $stopTouched) {
                $this->closeAsLoss($signal, $openTime, $stopLoss);
                $terminal = true;
                break;
            }

            if ($targetTouched) {
                $nextTarget->hit_at = $openTime;
                $nextTarget->save();

                $this->eventRecorder->record(
                    $signal,
                    SignalEventType::TargetHit,
                    EventSource::Engine,
                    marketPrice: (string) $nextTarget->price,
                    payload: [
                        'sequence' => $nextTarget->sequence,
                        'candleOpenTime' => $openTime->utc()->toIso8601String(),
                    ],
                    occurredAt: $openTime,
                    idempotencyKey: $this->eventKey(
                        $signal,
                        SignalEventType::TargetHit,
                        $openTime,
                        (string) $nextTarget->sequence,
                    ),
                );

                if ($nextTarget->sequence === 1) {
                    $tp1Hit = true;
                }

                $remaining = $targets->filter(fn (SignalTarget $t) => $t->hit_at === null)->count();

                if ($remaining === 0) {
                    $this->closeAsWin($signal, $openTime);
                    $terminal = true;
                    break;
                }

                $signal->status = SignalStatus::TargetPartial;
                $signal->save();
            }
        }

        if (! $terminal && ! $entryTriggered && now()->gt($signal->expires_at)) {
            $this->closeExpiredNotTriggered($signal, $signal->expires_at);
        }

        return $signal->fresh(['instrument', 'targets', 'events']);
    }

    private function resetProjectionFields(Signal $signal): void
    {
        if ($signal->status === SignalStatus::CancelledBeforeEntry) {
            return;
        }

        $signal->entry_triggered_at = null;
        $signal->closed_at = null;
        $signal->status = SignalStatus::Published;

        foreach ($signal->targets as $target) {
            if ($target->hit_at !== null) {
                $target->hit_at = null;
                $target->save();
            }
        }

        $signal->save();
    }

    private function closeExpiredNotTriggered(Signal $signal, CarbonInterface $occurredAt): void
    {
        $signal->status = SignalStatus::ExpiredNotTriggered;
        $signal->closed_at = $occurredAt;
        $signal->save();

        $this->eventRecorder->record(
            $signal,
            SignalEventType::Expired,
            EventSource::Engine,
            payload: ['reason' => 'expired_without_entry'],
            occurredAt: $occurredAt,
            idempotencyKey: $this->eventKey($signal, SignalEventType::Expired, $occurredAt),
        );
    }

    private function closeAsLoss(Signal $signal, CarbonInterface $occurredAt, string $stopLoss): void
    {
        $signal->status = SignalStatus::Lost;
        $signal->closed_at = $occurredAt;
        $signal->save();

        $this->eventRecorder->record(
            $signal,
            SignalEventType::StopHit,
            EventSource::Engine,
            marketPrice: $stopLoss,
            payload: ['candleOpenTime' => $occurredAt->utc()->toIso8601String()],
            occurredAt: $occurredAt,
            idempotencyKey: $this->eventKey($signal, SignalEventType::StopHit, $occurredAt),
        );
    }

    private function closeAsWin(Signal $signal, CarbonInterface $occurredAt): void
    {
        $signal->status = SignalStatus::Won;
        $signal->closed_at = $occurredAt;
        $signal->save();
    }

    private function closeAmbiguous(
        Signal $signal,
        CarbonInterface $occurredAt,
        string $high,
        string $low,
        string $stopLoss,
        string $targetPrice,
    ): void {
        $signal->status = SignalStatus::Ambiguous;
        $signal->closed_at = $occurredAt;
        $signal->save();

        $this->eventRecorder->record(
            $signal,
            SignalEventType::AmbiguousCandleDetected,
            EventSource::Engine,
            payload: [
                'candleOpenTime' => $occurredAt->utc()->toIso8601String(),
                'high' => $high,
                'low' => $low,
                'stopLoss' => $stopLoss,
                'targetPrice' => $targetPrice,
            ],
            occurredAt: $occurredAt,
            idempotencyKey: $this->eventKey($signal, SignalEventType::AmbiguousCandleDetected, $occurredAt),
        );
    }

    private function latestManualOverride(Signal $signal): ?SignalEvent
    {
        return $signal->events
            ->where('type', SignalEventType::ManualOutcomeOverride)
            ->sortByDesc('occurred_at')
            ->first();
    }

    private function applyManualOverride(Signal $signal, SignalEvent $event): void
    {
        $payload = $event->payload_json ?? [];
        $statusValue = $payload['status'] ?? null;

        if ($statusValue === null) {
            return;
        }

        $signal->status = SignalStatus::from($statusValue);
        $signal->closed_at = $event->occurred_at;

        if (isset($payload['entryTriggeredAt'])) {
            $signal->entry_triggered_at = $payload['entryTriggeredAt'];
        }

        $signal->save();
    }

    private function eventKey(
        Signal $signal,
        SignalEventType $type,
        CarbonInterface $occurredAt,
        ?string $suffix = null,
    ): string {
        $key = sprintf('%s:%s:%s', $signal->id, $type->value, $occurredAt->format('Y-m-d\TH:i:s\Z'));

        return $suffix !== null ? $key.':'.$suffix : $key;
    }
}
