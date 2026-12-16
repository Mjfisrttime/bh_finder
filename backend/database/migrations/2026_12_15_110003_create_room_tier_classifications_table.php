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
        Schema::create('room_tier_classifications', function (Blueprint $table) {
            $table->unsignedBigInteger('room_id')->primary();
            $table->string('city', 100);
            $table->integer('amenity_count');
            $table->decimal('quality_score', 4, 2);
            $table->enum('assigned_tier', ['LOW', 'MID', 'HIGH']);
            $table->dateTime('classified_at')->useCurrent();

            $table->foreign('room_id')
                ->references('id')
                ->on('rooms')
                ->cascadeOnDelete();

            $table->index(['city', 'assigned_tier'], 'idx_rtc_city_tier');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('room_tier_classifications');
    }
};
