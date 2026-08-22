<?php

namespace App\Models;

use App\Domain\Shared\Enums\MarketType;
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
