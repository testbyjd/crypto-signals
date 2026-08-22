<?php

namespace App\Domain\Signals\Exceptions;

use RuntimeException;

class ImmutablePublishedSignalException extends RuntimeException
{
    public static function forField(string $field): self
    {
        return new self("Published signal field '{$field}' cannot be changed silently. Use a correction with a reason.");
    }
}
