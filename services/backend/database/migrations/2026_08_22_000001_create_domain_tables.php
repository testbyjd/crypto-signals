<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->string('role', 32)->default('EDITOR')->after('password');
            $table->boolean('is_active')->default(true)->after('role');
        });

        Schema::create('exchanges', function (Blueprint $table) {
            $table->id();
            $table->string('code', 32)->unique();
            $table->string('name');
            $table->boolean('enabled')->default(true);
            $table->string('market_data_provider', 64)->default('mock');
            $table->timestamps();
        });

        Schema::create('instruments', function (Blueprint $table) {
            $table->id();
            $table->foreignId('exchange_id')->constrained()->cascadeOnDelete();
            $table->string('symbol', 32);
            $table->string('base_asset', 16);
            $table->string('quote_asset', 16);
            $table->string('market_type', 16);
            $table->unsignedTinyInteger('price_scale')->default(2);
            $table->unsignedTinyInteger('quantity_scale')->default(4);
            $table->boolean('enabled')->default(true);
            $table->timestamps();

            $table->unique(['exchange_id', 'symbol', 'market_type']);
        });

        Schema::create('signals', function (Blueprint $table) {
            $table->ulid('id')->primary();
            $table->string('public_slug')->nullable()->unique();
            $table->foreignId('instrument_id')->constrained();
            $table->string('direction', 8);
            $table->string('timeframe', 16);
            $table->string('risk_level', 16);
            $table->decimal('entry_min', 20, 8);
            $table->decimal('entry_max', 20, 8);
            $table->decimal('stop_loss', 20, 8);
            $table->timestamp('expires_at');
            $table->text('rationale');
            $table->string('status', 32)->default('DRAFT');
            $table->timestamp('published_at')->nullable();
            $table->timestamp('entry_triggered_at')->nullable();
            $table->timestamp('closed_at')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->string('methodology_version', 16)->default('1.0');
            $table->timestamps();

            $table->index(['status', 'published_at']);
            $table->index('expires_at');
        });

        Schema::create('signal_targets', function (Blueprint $table) {
            $table->id();
            $table->foreignUlid('signal_id')->constrained('signals')->cascadeOnDelete();
            $table->unsignedTinyInteger('sequence');
            $table->decimal('price', 20, 8);
            $table->decimal('allocation_percent', 8, 4)->nullable();
            $table->timestamp('hit_at')->nullable();
            $table->timestamps();

            $table->unique(['signal_id', 'sequence']);
        });

        Schema::create('signal_events', function (Blueprint $table) {
            $table->ulid('id')->primary();
            $table->foreignUlid('signal_id')->constrained('signals')->cascadeOnDelete();
            $table->string('type', 64);
            $table->timestamp('occurred_at');
            $table->string('source', 16);
            $table->decimal('market_price', 20, 8)->nullable();
            $table->json('payload_json')->nullable();
            $table->string('idempotency_key')->unique();
            $table->foreignId('actor_admin_id')->nullable()->constrained('users')->nullOnDelete();
            $table->text('reason')->nullable();
            $table->timestamps();

            $table->index(['signal_id', 'occurred_at']);
        });

        Schema::create('signal_revisions', function (Blueprint $table) {
            $table->id();
            $table->foreignUlid('signal_id')->constrained('signals')->cascadeOnDelete();
            $table->unsignedInteger('revision_number');
            $table->json('changed_fields_json');
            $table->text('reason');
            $table->timestamp('published_at');
            $table->foreignId('admin_id')->constrained('users');
            $table->timestamps();

            $table->unique(['signal_id', 'revision_number']);
        });

        Schema::create('market_candles', function (Blueprint $table) {
            $table->id();
            $table->foreignId('instrument_id')->constrained()->cascadeOnDelete();
            $table->string('interval', 8);
            $table->timestamp('open_time');
            $table->decimal('open', 20, 8);
            $table->decimal('high', 20, 8);
            $table->decimal('low', 20, 8);
            $table->decimal('close', 20, 8);
            $table->decimal('volume', 28, 8)->nullable();
            $table->string('provider', 64);
            $table->timestamps();

            $table->unique(['instrument_id', 'interval', 'open_time', 'provider']);
        });

        Schema::create('market_snapshots', function (Blueprint $table) {
            $table->id();
            $table->foreignId('instrument_id')->constrained()->cascadeOnDelete();
            $table->decimal('last_price', 20, 8);
            $table->decimal('change_percent_24h', 12, 4)->nullable();
            $table->decimal('high_24h', 20, 8)->nullable();
            $table->decimal('low_24h', 20, 8)->nullable();
            $table->decimal('volume_24h', 28, 8)->nullable();
            $table->string('provider', 64);
            $table->timestamp('provider_timestamp')->nullable();
            $table->timestamp('cached_at');
            $table->timestamps();

            $table->unique(['instrument_id', 'provider']);
        });

        Schema::create('daily_briefs', function (Blueprint $table) {
            $table->id();
            $table->date('brief_date')->unique();
            $table->string('market_state', 16);
            $table->string('title');
            $table->text('summary');
            $table->timestamp('published_at')->nullable();
            $table->foreignId('created_by')->nullable()->constrained('users')->nullOnDelete();
            $table->timestamps();
        });

        Schema::create('admin_audit_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('admin_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('action', 64);
            $table->string('entity_type', 64)->nullable();
            $table->string('entity_id', 64)->nullable();
            $table->json('metadata_json')->nullable();
            $table->string('ip_address', 45)->nullable();
            $table->timestamps();

            $table->index(['action', 'created_at']);
        });

        Schema::create('performance_snapshots', function (Blueprint $table) {
            $table->id();
            $table->string('range_key', 16);
            $table->string('market_type_filter', 16)->default('ALL');
            $table->unsignedInteger('sample_size')->default(0);
            $table->unsignedInteger('wins')->default(0);
            $table->unsignedInteger('losses')->default(0);
            $table->unsignedInteger('expired_count')->default(0);
            $table->unsignedInteger('cancelled_count')->default(0);
            $table->unsignedInteger('not_triggered_count')->default(0);
            $table->unsignedInteger('ambiguous_count')->default(0);
            $table->decimal('win_rate', 8, 4)->nullable();
            $table->string('methodology_version', 16)->default('1.0');
            $table->timestamp('calculated_at');
            $table->timestamps();

            $table->unique(['range_key', 'market_type_filter']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('performance_snapshots');
        Schema::dropIfExists('admin_audit_logs');
        Schema::dropIfExists('daily_briefs');
        Schema::dropIfExists('market_snapshots');
        Schema::dropIfExists('market_candles');
        Schema::dropIfExists('signal_revisions');
        Schema::dropIfExists('signal_events');
        Schema::dropIfExists('signal_targets');
        Schema::dropIfExists('signals');
        Schema::dropIfExists('instruments');
        Schema::dropIfExists('exchanges');

        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['role', 'is_active']);
        });
    }
};
