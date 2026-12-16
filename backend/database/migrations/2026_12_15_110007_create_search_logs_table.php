<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('search_logs', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->nullable()->constrained('users')->nullOnDelete();
            $table->string('city', 100);
            $table->integer('budget')->nullable();
            $table->boolean('wants_wifi')->default(false);
            $table->boolean('wants_ac')->default(false);
            $table->boolean('wants_bathroom')->default(false);
            $table->boolean('wants_kitchen')->default(false);
            $table->boolean('wants_parking')->default(false);
            $table->integer('results_count')->default(0);
            $table->timestamp('searched_at')->useCurrent();

            $table->index('user_id', 'idx_sl_user');
            $table->index('city', 'idx_sl_city');
            $table->index('budget', 'idx_sl_budget');
            $table->index('searched_at', 'idx_sl_searched_at');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('search_logs');
    }
};
