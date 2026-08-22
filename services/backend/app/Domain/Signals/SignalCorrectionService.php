<?php

namespace App\Domain\Signals;

use App\Domain\Shared\Enums\EventSource;
use App\Domain\Shared\Enums\SignalEventType;
use App\Domain\Shared\Enums\SignalStatus;
use App\Models\Signal;
use App\Models\User;

class SignalCorrectionService
{
    public function __construct(
        private readonly SignalEventRecorder $eventRecorder,
        private readonly AdminAuditLogger $auditLogger,
    ) {}

    /**
     * @param  array<string, mixed>  $changes
     */
    public function publishCorrection(Signal $signal, User $admin, array $changes, string $reason): Signal
    {
        if (! $signal->isPublished()) {
            throw new \RuntimeException('Only published signals can receive corrections.');
        }

        if (trim($reason) === '') {
            throw new \RuntimeException('Correction reason is required.');
        }

        $allowed = ['rationale', 'expires_at', 'risk_level'];
        $changedFields = [];

        foreach ($changes as $field => $value) {
            if (! in_array($field, $allowed, true)) {
                throw new \RuntimeException("Field '{$field}' cannot be corrected via this workflow.");
            }

            if ($signal->{$field} != $value) {
                $changedFields[$field] = [
                    'from' => $signal->{$field},
                    'to' => $value,
                ];
                $signal->{$field} = $value;
            }
        }

        if ($changedFields === []) {
            throw new \RuntimeException('No changes detected for correction.');
        }

        $signal->save();

        $revisionNumber = ($signal->revisions()->max('revision_number') ?? 0) + 1;

        $signal->revisions()->create([
            'revision_number' => $revisionNumber,
            'changed_fields_json' => $changedFields,
            'reason' => $reason,
            'published_at' => now(),
            'admin_id' => $admin->id,
        ]);

        $this->eventRecorder->record(
            $signal,
            SignalEventType::CorrectionPublished,
            EventSource::Admin,
            payload: ['changedFields' => $changedFields],
            actor: $admin,
            reason: $reason,
        );

        $this->auditLogger->log($admin, 'signal.correction_published', Signal::class, (string) $signal->id, [
            'revision_number' => $revisionNumber,
        ]);

        return $signal->fresh(['instrument.exchange', 'targets', 'events', 'revisions']);
    }

    public function cancelBeforeEntry(Signal $signal, User $admin, string $reason): Signal
    {
        if ($signal->status !== SignalStatus::Published) {
            throw new \RuntimeException('Only unpublished-entry signals can be cancelled.');
        }

        $signal->status = SignalStatus::CancelledBeforeEntry;
        $signal->closed_at = now();
        $signal->save();

        $this->eventRecorder->record(
            $signal,
            SignalEventType::CancelledBeforeEntry,
            EventSource::Admin,
            actor: $admin,
            reason: $reason,
        );

        $this->auditLogger->log($admin, 'signal.cancelled_before_entry', Signal::class, (string) $signal->id);

        return $signal->fresh(['instrument.exchange', 'targets', 'events']);
    }
}
