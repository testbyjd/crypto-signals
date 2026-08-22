<?php

namespace App\Domain\Signals;

use App\Models\AdminAuditLog;
use App\Models\User;

class AdminAuditLogger
{
    public function log(
        ?User $admin,
        string $action,
        ?string $entityType = null,
        ?string $entityId = null,
        ?array $metadata = null,
    ): void {
        AdminAuditLog::query()->create([
            'admin_id' => $admin?->id,
            'action' => $action,
            'entity_type' => $entityType,
            'entity_id' => $entityId,
            'metadata_json' => $metadata,
            'ip_address' => request()?->ip(),
        ]);
    }
}
