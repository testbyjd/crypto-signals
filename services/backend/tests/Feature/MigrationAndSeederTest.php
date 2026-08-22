<?php

namespace Tests\Feature;

use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Artisan;
use Tests\TestCase;

class MigrationAndSeederTest extends TestCase
{
    use RefreshDatabase;

    public function test_migrations_and_seeders_work_on_clean_database(): void
    {
        Artisan::call('db:seed');

        $this->assertDatabaseHas('users', ['email' => 'admin@crypto-signals.local']);
        $this->assertDatabaseHas('exchanges', ['code' => 'BINANCE']);
        $this->assertDatabaseHas('signals', ['status' => 'PUBLISHED']);
        $this->assertDatabaseHas('daily_briefs', ['title' => 'Mixed majors, selective setups']);
    }
}
