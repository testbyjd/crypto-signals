<?php

namespace App\Domain\Signals\Exceptions;

use RuntimeException;

class SignalValidationException extends RuntimeException
{
    /**
     * @param  array<string, string>  $errors
     */
    public function __construct(
        string $message,
        public readonly array $errors = [],
    ) {
        parent::__construct($message);
    }
}
