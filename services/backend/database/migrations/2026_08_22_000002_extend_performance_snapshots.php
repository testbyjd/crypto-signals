<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('performance_snapshots', function (Blueprint $table) {
            $table->unsignedInteger('published_count')->default(0)->after('sample_size');
            $table->unsignedInteger('triggered_count')->default(0)->after('published_count');
            $table->unsignedInteger('tp1_hits')->default(0)->after('ambiguous_count');
            $table->unsignedInteger('tp2_hits')->default(0)->after('tp1_hits');
            $table->unsignedInteger('tp3_hits')->default(0)->after('tp2_hits');
            $table->decimal('average_return', 12, 4)->nullable()->after('win_rate');
            $table->decimal('median_return', 12, 4)->nullable()->after('average_return');
            $table->unsignedInteger('max_losing_streak')->default(0)->after('median_return');
        });
    }

    public function down(): void
    {
        Schema::table('performance_snapshots', function (Blueprint $table) {
            $table->dropColumn([
                'published_count',
                'triggered_count',
                'tp1_hits',
                'tp2_hits',
                'tp3_hits',
                'average_return',
                'median_return',
                'max_losing_streak',
            ]);
        });
    }
};
