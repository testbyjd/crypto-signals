<?php

namespace App\Domain\Signals;

use App\Domain\Performance\PerformanceAggregator;
use App\Domain\Shared\Enums\EventSource;
use App\Domain\Shared\Enums\SignalEventType;
use App\Domain\Shared\Enums\SignalStatus;
use App\Models\Signal;
use App\Models\User;

class ManualOutcomeOverrideService
{
    public function __construct(
        private readonly SignalEventRecorder $eventRecorder,
        private readonly AdminAuditLogger $auditLogger,
        private readonly PerformanceAggregator $aggregator,
    ) {}

    public function override(Signal $signal, User $admin, SignalStatus $status, string $reason): Signal
    {
        if (! $signal->isPublished()) {
            throw new \RuntimeException('Only published signals can receive manual outcome overrides.');
        }

        if (trim($reason) === '') {
            throw new \RuntimeException('Override reason is required.');
        }

        $allowed = [
            SignalStatus::Won,
            SignalStatus::Lost,
            SignalStatus::Ambiguous,
            SignalStatus::ExpiredNotTriggered,
            SignalStatus::CancelledBeforeEntry,
            SignalStatus::TargetPartial,
        ];

        if (! in_array($status, $allowed, true)) {
            throw new \RuntimeException('Status is not allowed for manual override.');
        }

        $occurredAt = now();

        $this->eventRecorder->record(
            $signal,
            SignalEventType::ManualOutcomeOverride,
            EventSource::Admin,
            payload: [
                'status' => $status->value,
                'previousStatus' => $signal->status->value,
            ],
            actor: $admin,
            reason: $reason,
            occurredAt: $occurredAt,
            idempotencyKey: sprintf('%s:MANUAL_OUTCOME_OVERRIDE:%s', $signal->id, $occurredAt->format('Y-m-d\TH:i:s\Z')),
        );

        $signal->status = $status;
        $signal->closed_at = $occurredAt;
        $signal->save();

        $this->auditLogger->log($admin, 'signal.manual_outcome_override', Signal::class, (string) $signal->id, [
            'status' => $status->value,
            'reason' => $reason,
        ]);

        $this->aggregator->rebuildAll();

        return $signal->fresh(['instrument', 'targets', 'events']);
    }
}
