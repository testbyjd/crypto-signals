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
                'wins' => 11,
                'losses' => 8,
                'expired_count' => 3,
                'cancelled_count' => 1,
                'not_triggered_count' => 1,
                'ambiguous_count' => 0,
                'win_rate' => '0.5789',
                'methodology_version' => '1.0',
                'calculated_at' => now(),
            ],
        );
    }
}
