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
        Schema::create('model_training_log', function (Blueprint $table) {
            $table->id();
            $table->string('city', 100);
            $table->integer('samples_used');
            $table->decimal('final_error', 10, 6)->nullable();
            $table->integer('iterations')->nullable();
            $table->dateTime('trained_at')->useCurrent();
            $table->enum('tier', ['LOW', 'MID', 'HIGH'])->nullable();
            $table->enum('model_type', ['LEGACY', 'TIERED', 'HYBRID'])->default('TIERED');

            $table->index('city', 'idx_mtl_city');
            $table->index(['city', 'tier'], 'idx_mtl_city_tier');
            $table->index('trained_at', 'idx_mtl_trained_at');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('model_training_log');
    }
};
