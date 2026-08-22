<?php

namespace App\Models;

use App\Domain\Shared\Enums\RiskLevel;
use App\Domain\Shared\Enums\SignalDirection;
use App\Domain\Shared\Enums\SignalStatus;
use App\Domain\Signals\Exceptions\ImmutablePublishedSignalException;
use Illuminate\Database\Eloquent\Concerns\HasUlids;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Signal extends Model
{
    use HasUlids;

    /** @var array<int, string> */
    public const IMMUTABLE_AFTER_PUBLISH = [
        'instrument_id',
        'direction',
        'entry_min',
        'entry_max',
        'stop_loss',
        'timeframe',
        'published_at',
    ];

    protected $fillable = [
        'public_slug',
        'instrument_id',
        'direction',
        'timeframe',
        'risk_level',
        'entry_min',
        'entry_max',
        'stop_loss',
        'expires_at',
        'rationale',
        'status',
        'published_at',
        'entry_triggered_at',
        'closed_at',
        'created_by',
        'methodology_version',
    ];

    protected function casts(): array
    {
        return [
            'direction' => SignalDirection::class,
            'risk_level' => RiskLevel::class,
            'status' => SignalStatus::class,
            'entry_min' => 'decimal:8',
            'entry_max' => 'decimal:8',
            'stop_loss' => 'decimal:8',
            'expires_at' => 'datetime',
            'published_at' => 'datetime',
            'entry_triggered_at' => 'datetime',
            'closed_at' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        static::updating(function (Signal $signal): void {
            // Compare against the stored value, not the pending one: the act of
            // publishing sets published_at, and that first transition is legal.
            if ($signal->getOriginal('published_at') === null) {
                return;
            }

            foreach (self::IMMUTABLE_AFTER_PUBLISH as $field) {
                if ($signal->isDirty($field)) {
                    throw ImmutablePublishedSignalException::forField($field);
                }
            }
        });
    }

    public function instrument(): BelongsTo
    {
        return $this->belongsTo(Instrument::class);
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function targets(): HasMany
    {
        return $this->hasMany(SignalTarget::class)->orderBy('sequence');
    }

    public function events(): HasMany
    {
        return $this->hasMany(SignalEvent::class)->orderBy('occurred_at');
    }

    public function revisions(): HasMany
    {
        return $this->hasMany(SignalRevision::class)->orderBy('revision_number');
    }

    public function isPublished(): bool
    {
        return $this->published_at !== null;
    }
}
