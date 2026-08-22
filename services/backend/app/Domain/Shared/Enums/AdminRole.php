<?php

namespace App\Domain\Shared\Enums;

enum AdminRole: string
{
    case SuperAdmin = 'SUPER_ADMIN';
    case Editor = 'EDITOR';
    case Viewer = 'VIEWER';

    public function canPublish(): bool
    {
        return match ($this) {
            self::SuperAdmin, self::Editor => true,
            self::Viewer => false,
        };
    }

    public function canCorrect(): bool
    {
        return $this->canPublish();
    }
}
