<?php

namespace Tests\Feature;

use App\Domain\Shared\Enums\AdminRole;
use App\Domain\Shared\Enums\MarketType;
use App\Domain\Shared\Enums\RiskLevel;
use App\Domain\Shared\Enums\SignalDirection;
use App\Domain\Shared\Enums\SignalStatus;
use App\Domain\Signals\Exceptions\ImmutablePublishedSignalException;
use App\Domain\Signals\SignalPublishService;
use App\Models\Exchange;
use App\Models\Instrument;
use App\Models\Signal;
use App\Models\SignalTarget;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class ImmutablePublishedSignalTest extends TestCase
{
    use RefreshDatabase;

    public function test_published_signal_entry_prices_cannot_be_silently_changed(): void
    {
        $admin = User::factory()->create(['role' => AdminRole::SuperAdmin]);
        $signal = $this->createDraftSignal();

        app(SignalPublishService::class)->publish($signal->fresh('targets'), $admin, '61000.00');

        $published = Signal::query()->findOrFail($signal->id);

        $this->expectException(ImmutablePublishedSignalException::class);
        $published->update(['entry_min' => '50000.00']);
    }

    public function test_published_signal_target_prices_cannot_be_silently_changed(): void
    {
        $admin = User::factory()->create(['role' => AdminRole::SuperAdmin]);
        $signal = $this->createDraftSignal();

        app(SignalPublishService::class)->publish($signal->fresh('targets'), $admin);

        $target = SignalTarget::query()->where('signal_id', $signal->id)->firstOrFail();

        $this->expectException(ImmutablePublishedSignalException::class);
        $target->update(['price' => '99999.00']);
    }

    public function test_published_signal_timestamp_cannot_be_back_dated(): void
    {
        $admin = User::factory()->create(['role' => AdminRole::SuperAdmin]);
        $signal = $this->createDraftSignal();

        app(SignalPublishService::class)->publish($signal->fresh('targets'), $admin);

        $published = Signal::query()->findOrFail($signal->id);

        $this->expectException(ImmutablePublishedSignalException::class);
        $published->update(['published_at' => now()->subDays(30)]);
    }

    public function test_published_target_cannot_be_deleted(): void
    {
        $admin = User::factory()->create(['role' => AdminRole::SuperAdmin]);
        $signal = $this->createDraftSignal();

        app(SignalPublishService::class)->publish($signal->fresh('targets'), $admin);

        $target = SignalTarget::query()->where('signal_id', $signal->id)->firstOrFail();

        $this->expectException(ImmutablePublishedSignalException::class);
        $target->delete();
    }

    public function test_target_cannot_be_added_to_a_published_signal(): void
    {
        $admin = User::factory()->create(['role' => AdminRole::SuperAdmin]);
        $signal = $this->createDraftSignal();

        app(SignalPublishService::class)->publish($signal->fresh('targets'), $admin);

        $this->expectException(ImmutablePublishedSignalException::class);
        SignalTarget::query()->create([
            'signal_id' => $signal->id,
            'sequence' => 2,
            'price' => '1.00',
        ]);
    }

    public function test_market_type_on_a_published_signals_instrument_cannot_be_changed(): void
    {
        $admin = User::factory()->create(['role' => AdminRole::SuperAdmin]);
        $signal = $this->createDraftSignal();

        app(SignalPublishService::class)->publish($signal->fresh('targets'), $admin);

        $this->expectException(ImmutablePublishedSignalException::class);
        $signal->instrument()->firstOrFail()->update([
            'market_type' => MarketType::Spot,
        ]);
    }

    private function createDraftSignal(): Signal
    {
        $exchange = Exchange::query()->create([
            'code' => 'TEST',
            'name' => 'Test Exchange',
            'enabled' => true,
            'market_data_provider' => 'mock',
        ]);

        $instrument = Instrument::query()->create([
            'exchange_id' => $exchange->id,
            'symbol' => 'BTCUSDT',
            'base_asset' => 'BTC',
            'quote_asset' => 'USDT',
            'market_type' => MarketType::Futures,
            'price_scale' => 2,
            'quantity_scale' => 4,
            'enabled' => true,
        ]);

        $signal = Signal::query()->create([
            'instrument_id' => $instrument->id,
            'direction' => SignalDirection::Long,
            'timeframe' => '4H',
            'risk_level' => RiskLevel::High,
            'entry_min' => '61200.00',
            'entry_max' => '61800.00',
            'stop_loss' => '59800.00',
            'expires_at' => now()->addDay(),
            'rationale' => 'Test rationale for append-only enforcement.',
            'status' => SignalStatus::Draft,
        ]);

        SignalTarget::query()->create([
            'signal_id' => $signal->id,
            'sequence' => 1,
            'price' => '63200.00',
        ]);

        return $signal;
    }
}
