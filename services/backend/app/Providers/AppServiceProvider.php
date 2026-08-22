<?php

namespace App\Providers;

use App\Domain\Market\Contracts\MarketDataProvider;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    public function register(): void
    {
        $this->app->singleton(MarketDataProvider::class, function ($app): MarketDataProvider {
            $configuredProvider = (string) config('market_data.provider');
            $providerClass = config('market_data.provider_class')
                ?: config("market_data.providers.{$configuredProvider}");
            if (! is_string($providerClass) || ! class_exists($providerClass)) {
                throw new \LogicException(
                    "Unsupported market-data provider [{$configuredProvider}]. Configure a provider adapter class explicitly.",
                );
            }

            $provider = $app->make($providerClass);
            if (! $provider instanceof MarketDataProvider) {
                throw new \LogicException("Market-data provider [{$providerClass}] must implement MarketDataProvider.");
            }
            if ($app->environment('production') && $provider->isDevelopmentOnly()) {
                throw new \LogicException('A development-only market-data provider cannot run in production.');
            }

            return $provider;
        });
    }

    public function boot(): void
    {
        //
    }
}
