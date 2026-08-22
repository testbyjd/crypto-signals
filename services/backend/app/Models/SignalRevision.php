<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class SignalRevision extends Model
{
    protected $fillable = [
        'signal_id',
        'revision_number',
        'changed_fields_json',
        'reason',
        'published_at',
        'admin_id',
    ];

    protected function casts(): array
    {
        return [
            'changed_fields_json' => 'array',
            'published_at' => 'datetime',
        ];
    }

    public function signal(): BelongsTo
    {
        return $this->belongsTo(Signal::class);
    }

    public function admin(): BelongsTo
    {
        return $this->belongsTo(User::class, 'admin_id');
    }
}
