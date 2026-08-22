<?php

namespace App\Models;

use App\Domain\Shared\Enums\EventSource;
use App\Domain\Shared\Enums\SignalEventType;
use Illuminate\Database\Eloquent\Concerns\HasUlids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class SignalEvent extends Model
{
    use HasUlids;

    protected $fillable = [
        'signal_id',
        'type',
        'occurred_at',
        'source',
        'market_price',
        'payload_json',
        'idempotency_key',
        'actor_admin_id',
        'reason',
    ];

    protected function casts(): array
    {
        return [
            'type' => SignalEventType::class,
            'source' => EventSource::class,
            'market_price' => 'decimal:8',
            'payload_json' => 'array',
            'occurred_at' => 'datetime',
        ];
    }

    public function signal(): BelongsTo
    {
        return $this->belongsTo(Signal::class);
    }

    public function actor(): BelongsTo
    {
        return $this->belongsTo(User::class, 'actor_admin_id');
    }
}
