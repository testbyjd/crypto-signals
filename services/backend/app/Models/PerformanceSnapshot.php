<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PerformanceSnapshot extends Model
{
    protected $fillable = [
        'range_key',
        'market_type_filter',
        'sample_size',
        'wins',
        'losses',
        'expired_count',
        'cancelled_count',
        'not_triggered_count',
        'ambiguous_count',
        'win_rate',
        'methodology_version',
        'calculated_at',
    ];

    protected function casts(): array
    {
        return [
            'win_rate' => 'decimal:4',
            'calculated_at' => 'datetime',
        ];
    }
}
