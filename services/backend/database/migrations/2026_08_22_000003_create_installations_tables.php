<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('installations', function (Blueprint $table) {
            $table->uuid('id')->primary();
            $table->string('secret_hash', 255);
            $table->text('fcm_token_encrypted')->nullable();
            $table->string('platform', 16);
            $table->string('app_version', 32)->nullable();
            $table->string('locale', 16)->nullable();
            $table->string('timezone', 64)->nullable();
            $table->boolean('notifications_enabled')->default(false);
            $table->timestamp('last_seen_at')->nullable();
            $table->timestamps();

            $table->index('last_seen_at');
        });

        Schema::create('installation_preferences', function (Blueprint $table) {
            $table->foreignUuid('installation_id')->primary()->constrained('installations')->cascadeOnDelete();
            $table->json('categories_enabled')->nullable();
            $table->time('quiet_hours_start')->nullable();
            $table->time('quiet_hours_end')->nullable();
            $table->json('subscribed_instruments')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('installation_preferences');
        Schema::dropIfExists('installations');
    }
};
