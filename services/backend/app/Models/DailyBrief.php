<?php

namespace App\Models;

use App\Domain\Shared\Enums\MarketState;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class DailyBrief extends Model
{
    protected $fillable = [
        'brief_date',
        'market_state',
        'title',
        'summary',
        'published_at',
        'created_by',
    ];

    protected function casts(): array
    {
        return [
            'brief_date' => 'date',
            'market_state' => MarketState::class,
            'published_at' => 'datetime',
        ];
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }
}
