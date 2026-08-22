<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class PerformanceSnapshot extends Model
{
    protected $fillable = [
        'range_key',
        'market_type_filter',
        'sample_size',
        'published_count',
        'triggered_count',
        'wins',
        'losses',
        'expired_count',
        'cancelled_count',
        'not_triggered_count',
        'ambiguous_count',
        'tp1_hits',
        'tp2_hits',
        'tp3_hits',
        'win_rate',
        'average_return',
        'median_return',
        'max_losing_streak',
        'methodology_version',
        'calculated_at',
    ];

    protected function casts(): array
    {
        return [
            'win_rate' => 'decimal:4',
            'average_return' => 'decimal:4',
            'median_return' => 'decimal:4',
            'calculated_at' => 'datetime',
        ];
    }
}
