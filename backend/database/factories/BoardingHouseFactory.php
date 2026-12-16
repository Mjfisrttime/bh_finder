<?php

namespace Database\Factories;

use App\Models\BoardingHouse;
use App\Models\User;
use Illuminate\Database\Eloquent\Factories\Factory;

/**
 * @extends Factory<BoardingHouse>
 */
class BoardingHouseFactory extends Factory
{
    /**
     * Define the model's default state.
     *
     * @return array<string, mixed>
     */
    public function definition(): array
    {
        $city = fake()->randomElement(['San Miguel', 'Tandag City']);

        return [
            'owner_id' => User::factory()->owner(),
            'name' => fake()->company().' Boarding House',
            'address' => fake()->streetAddress(),
            'city' => $city,
            'barangay' => fake()->randomElement(['Poblacion', 'Centro', 'Bolhoon', 'San Roque']),
            'description' => fake()->sentence(10),
            'contact_number' => '09'.fake()->numerify('#########'),
            'latitude' => $city === 'San Miguel'
                ? fake()->randomFloat(6, 8.85, 9.08)
                : fake()->randomFloat(6, 9.06, 9.35),
            'longitude' => $city === 'San Miguel'
                ? fake()->randomFloat(6, 125.96, 126.21)
                : fake()->randomFloat(6, 126.18, 126.25),
        ];
    }
}
