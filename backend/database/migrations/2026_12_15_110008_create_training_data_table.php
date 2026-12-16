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
        Schema::create('training_data', function (Blueprint $table) {
            $table->id();
            $table->integer('budget');
            $table->boolean('wifi')->default(false);
            $table->boolean('ac')->default(false);
            $table->boolean('bathroom')->default(false);
            $table->boolean('kitchen')->default(false);
            $table->boolean('parking')->default(false);
            $table->integer('final_price');
            $table->string('city', 100);
            $table->dateTime('logged_at')->useCurrent();
            $table->unsignedBigInteger('room_id')->nullable();
            $table->enum('tier', ['LOW', 'MID', 'HIGH'])->nullable();

            $table->index('city', 'idx_td_city');
            $table->index('logged_at', 'idx_td_logged_at');
            $table->index(['city', 'tier'], 'idx_td_city_tier');
            $table->index(['city', 'room_id'], 'idx_td_city_room');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('training_data');
    }
};
