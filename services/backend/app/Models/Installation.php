<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Installation extends Model
{
    public $incrementing = false;

    protected $keyType = 'string';

    protected $fillable = [
        'id',
        'secret_hash',
        'fcm_token_encrypted',
        'platform',
        'app_version',
        'locale',
        'timezone',
        'notifications_enabled',
        'last_seen_at',
    ];

    protected function casts(): array
    {
        return [
            'notifications_enabled' => 'boolean',
            'last_seen_at' => 'datetime',
        ];
    }

    public function preferences(): HasOne
    {
        return $this->hasOne(InstallationPreference::class);
    }
}
