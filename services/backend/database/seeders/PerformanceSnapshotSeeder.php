<?php

namespace Database\Seeders;

use App\Models\PerformanceSnapshot;
use Illuminate\Database\Seeder;

class PerformanceSnapshotSeeder extends Seeder
{
    public function run(): void
    {
        PerformanceSnapshot::query()->updateOrCreate(
            ['range_key' => '30d', 'market_type_filter' => 'ALL'],
            [
                'sample_size' => 24,
                'published_count' => 24,
                'triggered_count' => 20,
                'wins' => 11,
                'losses' => 8,
                'expired_count' => 3,
                'cancelled_count' => 1,
                'not_triggered_count' => 1,
                'ambiguous_count' => 0,
                'tp1_hits' => 11,
                'tp2_hits' => 6,
                'tp3_hits' => 2,
                'win_rate' => '0.5789',
                'average_return' => '2.1500',
                'median_return' => '1.8000',
                'max_losing_streak' => 3,
                'methodology_version' => '1.0',
                'calculated_at' => now(),
            ],
        );
    }
}
