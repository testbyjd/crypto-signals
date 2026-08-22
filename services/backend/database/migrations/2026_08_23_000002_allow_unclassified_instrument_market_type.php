<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('instruments', function (Blueprint $table) {
            // Existing values already identify their market through the
            // instrument. Nullable represents genuinely unclassified legacy
            // data without inventing a value or rewriting published signals.
            $table->string('market_type', 16)->nullable()->change();
        });
    }

    public function down(): void
    {
        Schema::table('instruments', function (Blueprint $table) {
            $table->string('market_type', 16)->nullable(false)->change();
        });
    }
};
