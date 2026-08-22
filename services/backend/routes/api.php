<?php

use Illuminate\Support\Facades\Route;

Route::get('/health', function () {
    return response()->json([
        'status' => 'ok',
        'serverTime' => now()->utc()->toIso8601String(),
    ]);
});

Route::get('/bootstrap', function () {
    return response()->json([
        'data' => [
            'appName' => 'Crypto Signals - Impax24',
            'minimumSupportedVersion' => '1.0.0',
            'legalUrls' => [
                'privacyPolicy' => 'https://example.com/privacy',
                'riskDisclosure' => 'https://example.com/risk',
            ],
        ],
        'meta' => [
            'serverTime' => now()->utc()->toIso8601String(),
        ],
    ]);
});
