<?php

namespace Database\Seeders;

use App\Domain\Shared\Enums\AdminRole;
use App\Models\User;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;

class AdminUserSeeder extends Seeder
{
    public function run(): void
    {
        User::query()->updateOrCreate(
            ['email' => 'admin@crypto-signals.local'],
            [
                'name' => 'Local Admin',
                'password' => Hash::make('change_me_local_only'),
                'role' => AdminRole::SuperAdmin,
                'is_active' => true,
            ],
        );

        User::query()->updateOrCreate(
            ['email' => 'editor@crypto-signals.local'],
            [
                'name' => 'Local Editor',
                'password' => Hash::make('change_me_local_only'),
                'role' => AdminRole::Editor,
                'is_active' => true,
            ],
        );
    }
}
