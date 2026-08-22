<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

class Exchange extends Model
{
    protected $fillable = [
        'code',
        'name',
        'enabled',
        'market_data_provider',
    ];

    protected function casts(): array
    {
        return [
            'enabled' => 'boolean',
        ];
    }

    public function instruments(): HasMany
    {
        return $this->hasMany(Instrument::class);
    }
}
