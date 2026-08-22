<?php

namespace App\Models;

use App\Domain\Shared\Enums\MarketType;
use App\Domain\Signals\Exceptions\ImmutablePublishedSignalException;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Instrument extends Model
{
    protected $fillable = [
        'exchange_id',
        'symbol',
        'base_asset',
        'quote_asset',
        'market_type',
        'price_scale',
        'quantity_scale',
        'enabled',
    ];

    protected function casts(): array
    {
        return [
            'market_type' => MarketType::class,
            'enabled' => 'boolean',
        ];
    }

    protected static function booted(): void
    {
        static::updating(function (Instrument $instrument): void {
            if (! $instrument->isDirty('market_type')) {
                return;
            }

            if ($instrument->signals()->whereNotNull('published_at')->exists()) {
                throw ImmutablePublishedSignalException::forField('instrument.market_type');
            }
        });
    }

    public function exchange(): BelongsTo
    {
        return $this->belongsTo(Exchange::class);
    }

    public function signals(): HasMany
    {
        return $this->hasMany(Signal::class);
    }

    public function marketSnapshot(): HasOne
    {
        return $this->hasOne(MarketSnapshot::class);
    }
}
