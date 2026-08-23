<?php

use App\Domain\Market\Providers\BinanceMarketDataProvider;
use App\Domain\Market\Providers\DeterministicDevelopmentMarketDataProvider;

return [
    // Binance is the production default. Select "development" explicitly for
    // deterministic offline data; AppServiceProvider still refuses it in prod.
    'provider' => env('MARKET_DATA_PROVIDER', 'binance'),
    'provider_class' => env('MARKET_DATA_PROVIDER_CLASS'),
    'providers' => [
        'binance' => BinanceMarketDataProvider::class,
        'development' => DeterministicDevelopmentMarketDataProvider::class,
    ],
    'request_timeout_ms' => (int) env('MARKET_DATA_REQUEST_TIMEOUT_MS', 4000),
    'cache_ttl_seconds' => (int) env('MARKET_DATA_CACHE_TTL_SECONDS', 60),
    'fallback_cache_ttl_seconds' => (int) env('MARKET_DATA_FALLBACK_CACHE_TTL_SECONDS', 86400),
    'freshness_max_age_seconds' => (int) env('MARKET_DATA_FRESHNESS_MAX_AGE_SECONDS', 180),
    'max_candles_per_request' => (int) env('MARKET_DATA_MAX_CANDLES_PER_REQUEST', 500),
    'default_chart_candles' => (int) env('MARKET_DATA_DEFAULT_CHART_CANDLES', 240),
    'binance' => [
        'spot_base_url' => env('BINANCE_SPOT_BASE_URL', 'https://api.binance.com/api/v3'),
        'futures_base_url' => env('BINANCE_FUTURES_BASE_URL', 'https://fapi.binance.com/fapi/v1'),
        'default_retry_after_seconds' => (int) env('BINANCE_DEFAULT_RETRY_AFTER_SECONDS', 60),
    ],
];
