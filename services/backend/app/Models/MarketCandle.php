<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class MarketCandle extends Model
{
    protected $fillable = [
        'instrument_id',
        'interval',
        'open_time',
        'open',
        'high',
        'low',
        'close',
        'volume',
        'provider',
    ];

    protected function casts(): array
    {
        return [
            'open_time' => 'datetime',
            'open' => 'decimal:8',
            'high' => 'decimal:8',
            'low' => 'decimal:8',
            'close' => 'decimal:8',
            'volume' => 'decimal:8',
        ];
    }

    public function instrument(): BelongsTo
    {
        return $this->belongsTo(Instrument::class);
    }
}
