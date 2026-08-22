<?php

namespace App\Domain\Market\Providers;

use App\Domain\Market\Contracts\MarketCandle;
use App\Domain\Market\Contracts\MarketDataProvider;
use App\Domain\Market\Contracts\MarketProviderHealth;
use App\Domain\Market\Contracts\MarketTicker;
use App\Models\Instrument;

/**
 * Deterministic local provider for Stage 2. Stage 3 will add live exchange ingestion.
 */
class MockMarketDataProvider implements MarketDataProvider
{
    /** @var array<string, string> */
    private array $basePrices = [
        'BTCUSDT' => '61500.00',
        'ETHUSDT' => '3440.00',
        'SOLUSDT' => '179.80',
    ];

    public function getTicker(Instrument $instrument): MarketTicker
    {
        $price = $this->basePrices[$instrument->symbol] ?? '100.00';

        return new MarketTicker(
            symbol: $instrument->symbol,
            lastPrice: $price,
            changePercent24h: '1.25',
            high24h: bcadd($price, '500', 2),
            low24h: bcsub($price, '450', 2),
            volume24h: '1234567.89',
            providerTimestamp: now(),
        );
    }

    public function getBatchTickers(array $instruments): array
    {
        $result = [];

        foreach ($instruments as $instrument) {
            $result[$instrument->symbol] = $this->getTicker($instrument);
        }

        return $result;
    }

    public function getCandles(
        Instrument $instrument,
        string $interval,
        \DateTimeInterface $from,
        \DateTimeInterface $to,
    ): array {
        $price = $this->basePrices[$instrument->symbol] ?? '100.00';

        return [
            new MarketCandle(
                openTime: $from,
                open: $price,
                high: bcadd($price, '10', 2),
                low: bcsub($price, '10', 2),
                close: $price,
                volume: '1000',
            ),
        ];
    }

    public function health(): MarketProviderHealth
    {
        return new MarketProviderHealth(
            healthy: true,
            provider: 'mock',
            lastSuccessAt: now(),
            message: 'Mock provider active for local development.',
        );
    }
}
