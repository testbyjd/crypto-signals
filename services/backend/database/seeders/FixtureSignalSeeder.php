<?php

namespace Database\Seeders;

use App\Domain\Shared\Enums\MarketType;
use App\Domain\Shared\Enums\RiskLevel;
use App\Domain\Shared\Enums\SignalDirection;
use App\Domain\Shared\Enums\SignalStatus;
use App\Domain\Signals\SignalPublishService;
use App\Models\Instrument;
use App\Models\Signal;
use App\Models\SignalTarget;
use App\Models\User;
use Illuminate\Database\Seeder;

class FixtureSignalSeeder extends Seeder
{
    public function run(): void
    {
        $admin = User::query()->where('email', 'admin@crypto-signals.local')->firstOrFail();
        $publishService = app(SignalPublishService::class);

        $btcFutures = Instrument::query()
            ->where('symbol', 'BTCUSDT')
            ->where('market_type', MarketType::Futures)
            ->firstOrFail();

        $ethSpot = Instrument::query()
            ->where('symbol', 'ETHUSDT')
            ->where('market_type', MarketType::Spot)
            ->firstOrFail();

        $this->seedPublishedSignal($publishService, $admin, $btcFutures, [
            'direction' => SignalDirection::Long,
            'timeframe' => '4H',
            'risk_level' => RiskLevel::High,
            'entry_min' => '61200.00',
            'entry_max' => '61800.00',
            'stop_loss' => '59800.00',
            'expires_at' => now()->addDays(2),
            'rationale' => 'Breakout retest with rising volume on the 4H chart. Invalid below the stated stop.',
            'targets' => [
                ['sequence' => 1, 'price' => '63200.00'],
                ['sequence' => 2, 'price' => '64800.00'],
            ],
            'market_price' => '60950.00',
            'after_publish' => fn (Signal $signal) => $signal->update([
                'status' => SignalStatus::EntryTriggered,
                'entry_triggered_at' => now()->subHours(2),
            ]),
        ]);

        $this->seedPublishedSignal($publishService, $admin, $ethSpot, [
            'direction' => SignalDirection::Short,
            'timeframe' => '1H',
            'risk_level' => RiskLevel::Medium,
            'entry_min' => '3420.00',
            'entry_max' => '3460.00',
            'stop_loss' => '3525.00',
            'expires_at' => now()->addDay(),
            'rationale' => 'Lower-high rejection under prior support; invalid above stop.',
            'targets' => [
                ['sequence' => 1, 'price' => '3280.00'],
            ],
            'market_price' => '3445.00',
        ]);
    }

    /**
     * @param  array<string, mixed>  $payload
     */
    private function seedPublishedSignal(
        SignalPublishService $publishService,
        User $admin,
        Instrument $instrument,
        array $payload,
    ): void {
        $signal = Signal::query()->create([
            'instrument_id' => $instrument->id,
            'direction' => $payload['direction'],
            'timeframe' => $payload['timeframe'],
            'risk_level' => $payload['risk_level'],
            'entry_min' => $payload['entry_min'],
            'entry_max' => $payload['entry_max'],
            'stop_loss' => $payload['stop_loss'],
            'expires_at' => $payload['expires_at'],
            'rationale' => $payload['rationale'],
            'status' => SignalStatus::Draft,
            'created_by' => $admin->id,
        ]);

        foreach ($payload['targets'] as $target) {
            SignalTarget::query()->create([
                'signal_id' => $signal->id,
                'sequence' => $target['sequence'],
                'price' => $target['price'],
            ]);
        }

        $published = $publishService->publish($signal->fresh('targets'), $admin, $payload['market_price'] ?? null);

        if (isset($payload['after_publish']) && is_callable($payload['after_publish'])) {
            ($payload['after_publish'])($published);
        }
    }
}
