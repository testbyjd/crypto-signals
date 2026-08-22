<?php

use App\Http\Controllers\Api\V1\BootstrapController;
use App\Http\Controllers\Api\V1\ContentController;
use App\Http\Controllers\Api\V1\HomeController;
use App\Http\Controllers\Api\V1\MarketTickerController;
use App\Http\Controllers\Api\V1\PerformanceController;
use App\Http\Controllers\Api\V1\SignalFeedController;
use Illuminate\Support\Facades\Route;

Route::get('/health', function () {
    return response()->json([
        'status' => 'ok',
        'serverTime' => now()->utc()->toIso8601String(),
    ]);
});

Route::get('/bootstrap', BootstrapController::class);
Route::get('/home', HomeController::class);
Route::get('/signals', [SignalFeedController::class, 'index']);
Route::get('/signals/{publicSlug}', [SignalFeedController::class, 'show']);
Route::get('/performance', PerformanceController::class);
Route::get('/markets/tickers', MarketTickerController::class);
Route::get('/content/daily-brief', [ContentController::class, 'dailyBrief']);
Route::get('/content/legal', [ContentController::class, 'legal']);
