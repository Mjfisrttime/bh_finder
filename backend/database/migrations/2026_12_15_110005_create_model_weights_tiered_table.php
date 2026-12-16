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
        Schema::create('model_weights_tiered', function (Blueprint $table) {
            $table->string('city', 100);
            $table->enum('tier', ['LOW', 'MID', 'HIGH']);
            $table->decimal('w_budget', 12, 6)->default(0);
            $table->decimal('w_wifi', 12, 6)->default(0);
            $table->decimal('w_ac', 12, 6)->default(0);
            $table->decimal('w_bathroom', 12, 6)->default(0);
            $table->decimal('w_kitchen', 12, 6)->default(0);
            $table->decimal('w_parking', 12, 6)->default(0);
            $table->decimal('bias', 12, 6)->default(0);
            $table->integer('training_samples')->default(0);
            $table->decimal('final_error', 10, 6)->default(0);
            $table->dateTime('last_trained')->nullable();
            $table->string('model_version', 20)->default('v1');

            $table->primary(['city', 'tier']);
            $table->index('city', 'idx_mwt_city');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('model_weights_tiered');
    }
};
