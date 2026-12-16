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
        Schema::create('rooms', function (Blueprint $table) {
            $table->id();
            $table->foreignId('bh_id')->constrained('boarding_houses')->cascadeOnDelete();
            $table->string('room_number', 20);
            $table->decimal('price', 10, 2);
            $table->integer('capacity')->default(1);
            $table->enum('status', ['available', 'occupied'])->default('available');
            $table->boolean('has_wifi')->default(false);
            $table->boolean('has_ac')->default(false);
            $table->boolean('has_bathroom')->default(false);
            $table->boolean('has_kitchen')->default(false);
            $table->boolean('has_parking')->default(false);
            $table->text('description')->nullable();
            $table->string('photo_filename', 255)->nullable();
            $table->timestamps();

            $table->index('bh_id', 'idx_rooms_bh');
            $table->index('status', 'idx_rooms_status');
            $table->index('price', 'idx_rooms_price');
            $table->index(['status', 'price'], 'idx_rooms_status_price');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('rooms');
    }
};
