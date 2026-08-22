<?php

namespace App\Domain\Signals;

use App\Domain\Shared\Enums\EventSource;
use App\Domain\Shared\Enums\SignalEventType;
use App\Domain\Shared\Enums\SignalStatus;
use App\Models\Signal;
use App\Models\User;

class SignalPublishService
{
    public function __construct(
        private readonly SignalGeometryValidator $validator,
        private readonly SignalSlugGenerator $slugGenerator,
        private readonly SignalEventRecorder $eventRecorder,
        private readonly AdminAuditLogger $auditLogger,
    ) {}

    public function publish(Signal $signal, User $admin, ?string $marketPrice = null): Signal
    {
        if ($signal->status !== SignalStatus::Draft) {
            throw new \RuntimeException('Only draft signals can be published.');
        }

        $signal->load('targets');
        $this->validator->validatePublishedSignal($signal);

        $publishedAt = now();
        $signal->public_slug = $this->slugGenerator->generate($signal);
        $signal->status = SignalStatus::Published;
        $signal->published_at = $publishedAt;
        $signal->save();

        $this->eventRecorder->record(
            $signal,
            SignalEventType::Published,
            EventSource::Admin,
            $marketPrice,
            payload: [
                'entryMin' => (string) $signal->entry_min,
                'entryMax' => (string) $signal->entry_max,
                'stopLoss' => (string) $signal->stop_loss,
                'targets' => $signal->targets->map(fn ($t) => [
                    'sequence' => $t->sequence,
                    'price' => (string) $t->price,
                ])->all(),
            ],
            actor: $admin,
            occurredAt: $publishedAt,
        );

        $this->auditLogger->log($admin, 'signal.published', Signal::class, (string) $signal->id);

        return $signal->fresh(['instrument.exchange', 'targets', 'events']);
    }
}
