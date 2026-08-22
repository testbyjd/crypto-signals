<?php

namespace App\Providers;

use App\Domain\Market\Contracts\MarketDataProvider;
use App\Domain\Market\Providers\MockMarketDataProvider;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->bind(MarketDataProvider::class, MockMarketDataProvider::class);
    }

    public function boot(): void
    {
        //
    }
}
