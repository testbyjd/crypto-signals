<?php

namespace Tests\Support;

use App\Domain\Performance\CandleSequenceAnalyzer;
use App\Domain\Shared\Enums\MarketType;
use App\Domain\Shared\Enums\RiskLevel;
use App\Domain\Shared\Enums\SignalDirection;
use App\Domain\Shared\Enums\SignalStatus;
use App\Domain\Signals\SignalPublishService;
use App\Models\Exchange;
use App\Models\Instrument;
use App\Models\MarketCandle;
use App\Models\Signal;
use App\Models\SignalTarget;
use App\Models\User;
use Carbon\CarbonImmutable;

class PerformanceScenarioBuilder
{
    private static int $sequence = 0;

    private Exchange $exchange;

    private Instrument $instrument;

    private User $admin;

    /** @var array<int, array{open_time: CarbonImmutable, open: string, high: string, low: string, close: string}> */
    private array $candles = [];

    public function __construct(
        private readonly string $symbol = 'BTCUSDT',
        private readonly MarketType $marketType = MarketType::Spot,
        private readonly SignalDirection $direction = SignalDirection::Long,
    ) {
        $this->admin = User::factory()->create();
        self::$sequence++;
        $this->exchange = Exchange::query()->create([
            'code' => 'TEST'.self::$sequence,
            'name' => 'Test Exchange',
            'enabled' => true,
            'market_data_provider' => 'development-deterministic',
        ]);
        $this->instrument = Instrument::query()->create([
            'exchange_id' => $this->exchange->id,
            'symbol' => $this->symbol,
            'base_asset' => 'BTC',
            'quote_asset' => 'USDT',
            'market_type' => $this->marketType,
            'price_scale' => 2,
            'quantity_scale' => 4,
            'enabled' => true,
        ]);
    }

    /**
     * @param  array<int, string>  $targetPrices
     */
    public function publishSignal(
        string $entryMin,
        string $entryMax,
        string $stopLoss,
        array $targetPrices,
        CarbonImmutable $publishedAt,
        CarbonImmutable $expiresAt,
        string $timeframe = '1H',
    ): Signal {
        $signal = Signal::query()->create([
            'instrument_id' => $this->instrument->id,
            'direction' => $this->direction,
            'timeframe' => $timeframe,
            'risk_level' => RiskLevel::Medium,
            'entry_min' => $entryMin,
            'entry_max' => $entryMax,
            'stop_loss' => $stopLoss,
            'expires_at' => $expiresAt,
            'rationale' => 'Performance engine fixture scenario.',
            'status' => SignalStatus::Draft,
        ]);

        foreach ($targetPrices as $index => $price) {
            SignalTarget::query()->create([
                'signal_id' => $signal->id,
                'sequence' => $index + 1,
                'price' => $price,
            ]);
        }

        CarbonImmutable::setTestNow($publishedAt);

        $published = app(SignalPublishService::class)->publish(
            $signal->fresh('targets'),
            $this->admin,
            CandleSequenceAnalyzer::entryMidpoint($entryMin, $entryMax),
        );

        CarbonImmutable::setTestNow();

        return $published;
    }

    public function addCandle(
        CarbonImmutable $openTime,
        string $open,
        string $high,
        string $low,
        string $close,
        string $interval = '1h',
    ): self {
        $this->candles[] = compact('openTime', 'open', 'high', 'low', 'close');

        MarketCandle::query()->create([
            'instrument_id' => $this->instrument->id,
            'interval' => $interval,
            'open_time' => $openTime,
            'open' => $open,
            'high' => $high,
            'low' => $low,
            'close' => $close,
            'volume' => '1000',
            'provider' => 'development-deterministic',
        ]);

        return $this;
    }

    public function instrument(): Instrument
    {
        return $this->instrument;
    }

    public function admin(): User
    {
        return $this->admin;
    }
}
