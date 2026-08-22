<?php

namespace Database\Seeders;

use App\Domain\Shared\Enums\MarketState;
use App\Models\DailyBrief;
use App\Models\User;
use Illuminate\Database\Seeder;

class DailyBriefSeeder extends Seeder
{
    public function run(): void
    {
        $admin = User::query()->where('email', 'admin@crypto-signals.local')->first();

        DailyBrief::query()->updateOrCreate(
            ['brief_date' => now()->toDateString()],
            [
                'market_state' => MarketState::Neutral,
                'title' => 'Mixed majors, selective setups',
                'summary' => 'BTC holds above recent support while alt volatility remains elevated. Size down until structure clears.',
                'published_at' => now(),
                'created_by' => $admin?->id,
            ],
        );
    }
}
