<?php

use App\Http\Controllers\Web\LegalPageController;
use App\Http\Controllers\Web\PublicPerformanceController;
use App\Http\Controllers\Web\PublicSignalController;
use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return redirect('/performance');
});

Route::get('/signals/{publicSlug}', [PublicSignalController::class, 'show'])->name('public.signals.show');
Route::get('/performance', PublicPerformanceController::class)->name('public.performance');
Route::get('/legal/{type}', [LegalPageController::class, 'show'])->name('public.legal');
