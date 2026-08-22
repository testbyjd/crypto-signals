<?php

use App\Domain\Market\Providers\DeterministicDevelopmentMarketDataProvider;

return [
    // The built-in adapter is deterministic and development-only. Production
    // must register and select a real provider implementation explicitly.
    'provider' => env('MARKET_DATA_PROVIDER', 'development'),
    'provider_class' => env('MARKET_DATA_PROVIDER_CLASS'),
    'providers' => [
        'development' => DeterministicDevelopmentMarketDataProvider::class,
    ],
    'request_timeout_ms' => (int) env('MARKET_DATA_REQUEST_TIMEOUT_MS', 4000),
    'cache_ttl_seconds' => (int) env('MARKET_DATA_CACHE_TTL_SECONDS', 60),
    'fallback_cache_ttl_seconds' => (int) env('MARKET_DATA_FALLBACK_CACHE_TTL_SECONDS', 86400),
    'freshness_max_age_seconds' => (int) env('MARKET_DATA_FRESHNESS_MAX_AGE_SECONDS', 180),
    'max_candles_per_request' => (int) env('MARKET_DATA_MAX_CANDLES_PER_REQUEST', 500),
    'default_chart_candles' => (int) env('MARKET_DATA_DEFAULT_CHART_CANDLES', 240),
];
