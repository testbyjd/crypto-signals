<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class InstallationPreference extends Model
{
    protected $primaryKey = 'installation_id';

    public $incrementing = false;

    protected $keyType = 'string';

    protected $fillable = [
        'installation_id',
        'categories_enabled',
        'quiet_hours_start',
        'quiet_hours_end',
        'subscribed_instruments',
    ];

    protected function casts(): array
    {
        return [
            'categories_enabled' => 'array',
            'subscribed_instruments' => 'array',
        ];
    }

    public function installation(): BelongsTo
    {
        return $this->belongsTo(Installation::class);
    }
}
