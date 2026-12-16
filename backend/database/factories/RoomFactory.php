<?php

namespace Database\Factories;

use App\Models\BoardingHouse;
use App\Models\Room;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<Room>
 */
class RoomFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        return [
            'bh_id' => BoardingHouse::factory(),
            'room_number' => 'Room '.fake()->numberBetween(100, 499),
            'price' => fake()->randomElement([1500, 2000, 2500, 3000, 3500, 4000, 4500, 5000]),
            'capacity' => fake()->numberBetween(1, 4),
            'status' => 'available',
            'has_wifi' => fake()->boolean(80),
            'has_ac' => fake()->boolean(50),
            'has_bathroom' => fake()->boolean(70),
            'has_kitchen' => fake()->boolean(60),
            'has_parking' => fake()->boolean(40),
            'description' => fake()->sentence(8),
            'photo_filename' => null,
        ];
    }

    public function occupied(): static
    {
        return $this->state(fn (array $attributes) => [
            'status' => 'occupied',
        ]);
    }
}
