<?php

namespace App\Domain\Market\Exceptions;

final class BinanceRateLimitException extends BinanceMarketDataException
{
    public function __construct(
        public readonly int $retryAfterSeconds,
        ?\Throwable $previous = null,
    ) {
        parent::__construct(
            "Binance rate limit cooldown is active for {$retryAfterSeconds} seconds.",
            previous: $previous,
        );
    }
}
