<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('exchanges', function (Blueprint $table): void {
            $table->string('market_data_provider', 64)
                ->default('development-deterministic')
                ->change();
        });

        DB::table('exchanges')
            ->where('market_data_provider', 'mock')
            ->update(['market_data_provider' => 'development-deterministic']);
    }

    public function down(): void
    {
        DB::table('exchanges')
            ->where('market_data_provider', 'development-deterministic')
            ->update(['market_data_provider' => 'mock']);

        Schema::table('exchanges', function (Blueprint $table): void {
            $table->string('market_data_provider', 64)
                ->default('mock')
                ->change();
        });
    }
};
