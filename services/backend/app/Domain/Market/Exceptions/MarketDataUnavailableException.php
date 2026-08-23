<?php

namespace App\Domain\Market\Exceptions;

final class MarketDataUnavailableException extends \RuntimeException
{
    public function __construct(
        public readonly string $provider,
        ?\Throwable $previous = null,
    ) {
        parent::__construct(
            'Market data is temporarily unavailable and no cached snapshot exists.',
            previous: $previous,
        );
    }
}
