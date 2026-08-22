<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class MarketSnapshot extends Model
{
    protected $fillable = [
        'instrument_id',
        'last_price',
        'change_percent_24h',
        'high_24h',
        'low_24h',
        'volume_24h',
        'provider',
        'provider_timestamp',
        'cached_at',
    ];

    protected function casts(): array
    {
        return [
            'last_price' => 'decimal:8',
            'change_percent_24h' => 'decimal:4',
            'high_24h' => 'decimal:8',
            'low_24h' => 'decimal:8',
            'volume_24h' => 'decimal:8',
            'provider_timestamp' => 'datetime',
            'cached_at' => 'datetime',
        ];
    }

    public function instrument(): BelongsTo
    {
        return $this->belongsTo(Instrument::class);
    }
}
