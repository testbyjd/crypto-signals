<?php

namespace Tests\Feature;

use App\Domain\Shared\Enums\AdminRole;
use App\Domain\Shared\Enums\MarketType;
use App\Domain\Shared\Enums\RiskLevel;
use App\Domain\Shared\Enums\SignalDirection;
use App\Domain\Shared\Enums\SignalStatus;
use App\Domain\Signals\SignalPublishService;
use App\Models\Exchange;
use App\Models\Instrument;
use App\Models\Signal;
use App\Models\SignalEvent;
use App\Models\SignalTarget;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class SignalPublishWorkflowTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_publish_a_complete_fixture_signal(): void
    {
        $admin = User::factory()->create(['role' => AdminRole::SuperAdmin]);
        $instrument = $this->createInstrument();

        $signal = Signal::query()->create([
            'instrument_id' => $instrument->id,
            'direction' => SignalDirection::Long,
            'timeframe' => '4H',
            'risk_level' => RiskLevel::High,
            'entry_min' => '61200.00',
            'entry_max' => '61800.00',
            'stop_loss' => '59800.00',
            'expires_at' => now()->addDays(2),
            'rationale' => 'Breakout retest with rising volume; invalid below the stated stop.',
            'status' => SignalStatus::Draft,
            'created_by' => $admin->id,
        ]);

        SignalTarget::query()->create(['signal_id' => $signal->id, 'sequence' => 1, 'price' => '63200.00']);
        SignalTarget::query()->create(['signal_id' => $signal->id, 'sequence' => 2, 'price' => '64800.00']);

        $published = app(SignalPublishService::class)->publish($signal->fresh('targets'), $admin, '60950.00');

        $this->assertSame(SignalStatus::Published, $published->status);
        $this->assertNotNull($published->public_slug);
        $this->assertNotNull($published->published_at);
        $this->assertDatabaseHas('signal_events', [
            'signal_id' => $published->id,
            'type' => 'PUBLISHED',
        ]);
        $this->assertSame(1, SignalEvent::query()->where('signal_id', $published->id)->count());
    }

    private function createInstrument(): Instrument
    {
        $exchange = Exchange::query()->create([
            'code' => 'BINANCE',
            'name' => 'Binance',
            'enabled' => true,
            'market_data_provider' => 'mock',
        ]);

        return Instrument::query()->create([
            'exchange_id' => $exchange->id,
            'symbol' => 'BTCUSDT',
            'base_asset' => 'BTC',
            'quote_asset' => 'USDT',
            'market_type' => MarketType::Futures,
            'price_scale' => 2,
            'quantity_scale' => 4,
            'enabled' => true,
        ]);
    }
}
