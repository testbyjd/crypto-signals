<?php

namespace App\Domain\Signals;

use App\Domain\Shared\Enums\EventSource;
use App\Domain\Shared\Enums\SignalEventType;
use App\Models\Signal;
use App\Models\SignalEvent;
use App\Models\User;

class SignalEventRecorder
{
    public function record(
        Signal $signal,
        SignalEventType $type,
        EventSource $source,
        ?string $marketPrice = null,
        ?array $payload = null,
        ?User $actor = null,
        ?string $reason = null,
        ?\DateTimeInterface $occurredAt = null,
        ?string $idempotencyKey = null,
    ): SignalEvent {
        $occurredAt ??= now();
        $idempotencyKey ??= sprintf(
            '%s:%s:%s',
            $signal->id,
            $type->value,
            $occurredAt->format('Y-m-d\TH:i:s\Z'),
        );

        return SignalEvent::query()->firstOrCreate(
            ['idempotency_key' => $idempotencyKey],
            [
                'signal_id' => $signal->id,
                'type' => $type,
                'occurred_at' => $occurredAt,
                'source' => $source,
                'market_price' => $marketPrice,
                'payload_json' => $payload,
                'actor_admin_id' => $actor?->id,
                'reason' => $reason,
            ],
        );
    }
}
