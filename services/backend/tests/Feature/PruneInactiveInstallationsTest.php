<?php

namespace Tests\Feature;

use App\Models\Installation;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Tests\TestCase;

class PruneInactiveInstallationsTest extends TestCase
{
    use RefreshDatabase;

    public function test_prunes_installations_past_inactivity_window(): void
    {
        $active = Installation::query()->create([
            'id' => '11111111-1111-1111-1111-111111111111',
            'secret_hash' => 'hash-active',
            'platform' => 'android',
            'last_seen_at' => now(),
        ]);

        $stale = Installation::query()->create([
            'id' => '22222222-2222-2222-2222-222222222222',
            'secret_hash' => 'hash-stale',
            'platform' => 'android',
            'last_seen_at' => now()->subDays(120),
        ]);

        Artisan::call('installations:prune-inactive', ['--days' => 90]);

        $this->assertDatabaseHas('installations', ['id' => $active->id]);
        $this->assertDatabaseMissing('installations', ['id' => $stale->id]);
    }
}
