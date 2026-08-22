<?php

namespace App\Models;

use App\Domain\Signals\Exceptions\ImmutablePublishedSignalException;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class SignalTarget extends Model
{
    protected $fillable = [
        'signal_id',
        'sequence',
        'price',
        'allocation_percent',
        'hit_at',
    ];

    protected function casts(): array
    {
        return [
            'price' => 'decimal:8',
            'allocation_percent' => 'decimal:4',
            'hit_at' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        static::updating(function (SignalTarget $target): void {
            $signal = $target->signal()->first();

            if ($signal?->isPublished() && $target->isDirty('price')) {
                throw ImmutablePublishedSignalException::forField('targets.price');
            }
        });

        // Guarding price alone is not enough: a target could be deleted and
        // recreated at a different price, which would silently rewrite the
        // published setup. The target set is fixed once a signal is published.
        static::deleting(function (SignalTarget $target): void {
            if ($target->signal()->first()?->isPublished()) {
                throw ImmutablePublishedSignalException::forField('targets.delete');
            }
        });

        static::creating(function (SignalTarget $target): void {
            if (Signal::whereKey($target->signal_id)->first()?->isPublished()) {
                throw ImmutablePublishedSignalException::forField('targets.create');
            }
        });
    }

    public function signal(): BelongsTo
    {
        return $this->belongsTo(Signal::class);
    }
}
