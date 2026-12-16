<?php

namespace Tests\Feature;

use App\Models\BoardingHouse;
use App\Models\ModelTrainingLog;
use App\Models\ModelWeight;
use App\Models\ModelWeightTiered;
use App\Models\Room;
use App\Models\RoomTierClassification;
use App\Models\SearchLog;
use App\Models\TrainingData;
use App\Models\User;
use Database\Seeders\LegacyDataSeeder;
use Illuminate\Auth\Access\AuthorizationException;
use Illuminate\Database\QueryException;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Exceptions\ThrottleRequestsException;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Route;
use Illuminate\Validation\ValidationException;
use Tests\TestCase;

class SchemaAndModelsTest extends TestCase
{
    use RefreshDatabase;

    public function test_eloquent_models_relationships_casts_and_helpers_work(): void
    {
        $admin = User::factory()->admin()->create();
        $owner = User::factory()->owner()->create();

        $this->assertTrue($admin->isAdmin());
        $this->assertFalse($admin->isOwner());
        $this->assertTrue($owner->isOwner());
        $this->assertFalse($owner->isAdmin());
        $this->assertNull($owner->getUpdatedAtColumn());

        $bh = BoardingHouse::factory()->for($owner, 'owner')->create([
            'city' => 'San Miguel',
            'latitude' => 9.0658,
            'longitude' => 126.1979,
        ]);

        $availableRoom = Room::factory()->for($bh, 'boardingHouse')->create([
            'price' => 3000.50,
            'capacity' => 2,
            'status' => 'available',
            'has_wifi' => true,
            'has_ac' => true,
            'has_bathroom' => true,
            'has_kitchen' => false,
            'has_parking' => false,
            'photo_filename' => 'sample_room.png',
        ]);

        Room::factory()->for($bh, 'boardingHouse')->occupied()->create([
            'photo_filename' => null,
        ]);

        $this->assertSame(1, $owner->boardingHouses()->count());
        $this->assertSame(2, $bh->rooms()->count());
        $this->assertSame(1, $bh->availableRooms()->count());
        $this->assertSame($owner->id, $bh->owner->id);
        $this->assertSame($bh->id, $availableRoom->boardingHouse->id);

        $this->assertIsFloat($bh->latitude);
        $this->assertIsFloat($bh->longitude);
        $this->assertSame('3000.50', $availableRoom->price);
        $this->assertSame(2, $availableRoom->capacity);
        $this->assertTrue($availableRoom->has_wifi);
        $this->assertFalse($availableRoom->has_kitchen);
        $this->assertSame(3, $availableRoom->amenityCount());
        $this->assertStringEndsWith('/api/rooms/photos/sample_room.png', (string) $availableRoom->photo_url);

        $tier = RoomTierClassification::query()->create([
            'room_id' => $availableRoom->id,
            'city' => 'San Miguel',
            'amenity_count' => 3,
            'quality_score' => 0.78,
            'assigned_tier' => 'HIGH',
            'classified_at' => now(),
        ]);

        $this->assertSame('PREMIUM', $tier->tierLabel());
        $this->assertSame('BASIC', RoomTierClassification::labelForTier('LOW'));
        $this->assertSame('STANDARD', RoomTierClassification::labelForTier('MID'));
        $this->assertSame($availableRoom->id, $tier->room->id);
        $this->assertSame('HIGH', $availableRoom->tierClassification->assigned_tier);

        $weight = ModelWeight::query()->create([
            'city' => 'San Miguel',
            'w_budget' => 0.123456,
            'w_wifi' => 0.05,
            'bias' => 0.1,
            'training_samples' => 25,
            'final_error' => 0.001234,
            'last_trained' => now(),
        ]);
        $this->assertSame('San Miguel', $weight->getKey());
        $this->assertEqualsWithDelta(0.001234, $weight->final_error, 0.000001);

        ModelWeightTiered::query()->upsert(
            [
                [
                    'city' => 'San Miguel',
                    'tier' => 'MID',
                    'w_budget' => 0.25,
                    'w_wifi' => 0.1,
                    'w_ac' => 0.2,
                    'w_bathroom' => 0.05,
                    'w_kitchen' => 0.05,
                    'w_parking' => 0.05,
                    'bias' => 0.15,
                    'training_samples' => 20,
                    'final_error' => 0.002345,
                    'last_trained' => now(),
                    'model_version' => 'v1',
                ],
            ],
            ['city', 'tier'],
            ['w_budget', 'final_error', 'training_samples', 'last_trained'],
        );

        $tiered = ModelWeightTiered::query()
            ->where('city', 'San Miguel')
            ->where('tier', 'MID')
            ->firstOrFail();
        $tiered->training_samples = 30;
        $tiered->save();
        $this->assertSame(30, ModelWeightTiered::query()->where('city', 'San Miguel')->where('tier', 'MID')->value('training_samples'));

        $log = ModelTrainingLog::query()->create([
            'city' => 'San Miguel',
            'samples_used' => 30,
            'final_error' => 0.002345,
            'iterations' => 200,
            'trained_at' => now(),
            'tier' => 'MID',
            'model_type' => 'TIERED',
        ]);
        $this->assertSame(200, $log->iterations);

        $searchLog = SearchLog::query()->create([
            'user_id' => $owner->id,
            'city' => 'San Miguel',
            'budget' => 3500,
            'wants_wifi' => true,
            'results_count' => 5,
            'searched_at' => now(),
        ]);
        $this->assertSame($owner->id, $searchLog->user->id);

        $td = TrainingData::query()->create([
            'budget' => 3500,
            'wifi' => true,
            'ac' => true,
            'bathroom' => true,
            'kitchen' => false,
            'parking' => false,
            'final_price' => 3000,
            'city' => 'San Miguel',
            'logged_at' => now(),
            'room_id' => $availableRoom->id,
            'tier' => 'MID',
        ]);
        $this->assertSame($availableRoom->id, $td->room->id);
    }

    public function test_legacy_seeder_is_idempotent_and_preserves_bcrypt_hashes(): void
    {
        $this->seed(LegacyDataSeeder::class);
        $this->seed(LegacyDataSeeder::class);

        $this->assertSame(14, User::query()->count());
        $this->assertSame(17, BoardingHouse::query()->count());
        $this->assertSame(32, Room::query()->count());
        $this->assertSame(28, RoomTierClassification::query()->count());
        $this->assertSame(2, ModelWeightTiered::query()->count());
        $this->assertSame(60, ModelTrainingLog::query()->count());
        $this->assertSame(288, SearchLog::query()->count());
        $this->assertSame(70, TrainingData::query()->count());

        $juan = User::query()->where('email', 'juan.delacruz@email.com')->firstOrFail();
        $this->assertTrue(Hash::check('password', $juan->password));

        $devAdmin = User::query()->where('email', 'admin@bhfinder.test')->firstOrFail();
        $this->assertTrue($devAdmin->isAdmin());
        $this->assertTrue(Hash::check('password123', $devAdmin->password));

        $devOwner = User::query()->where('email', 'owner@bhfinder.test')->firstOrFail();
        $this->assertTrue($devOwner->isOwner());
        $this->assertTrue(Hash::check('password123', $devOwner->password));
    }

    public function test_api_exception_envelopes_are_consistent_and_hide_sql_errors(): void
    {
        // 401 without Accept: application/json header should still return JSON envelope
        $this->get('/api/user')
            ->assertStatus(401)
            ->assertExactJson([
                'success' => false,
                'message' => 'Unauthenticated.',
            ]);

        // 404 on unknown API route
        $this->get('/api/does-not-exist-xyz')
            ->assertStatus(404)
            ->assertExactJson([
                'success' => false,
                'message' => 'Resource not found.',
            ]);

        // Register temporary test routes for 422, 403, 429, and SQL 500
        Route::get('/api/_test/validation', function (): void {
            throw ValidationException::withMessages(['email' => ['The email field is required.']]);
        });

        Route::get('/api/_test/forbidden', function (): void {
            throw new AuthorizationException('You do not own this resource.');
        });

        Route::get('/api/_test/throttle', function (): void {
            throw new ThrottleRequestsException('Too Many Attempts.');
        });

        Route::get('/api/_test/sql-error', function (): void {
            throw new QueryException(
                'mysql',
                'SELECT * FROM secret_table',
                [],
                new \PDOException('SQLSTATE[42S02]: Base table or view not found: secret_table'),
            );
        });

        $this->get('/api/_test/validation')
            ->assertStatus(422)
            ->assertExactJson([
                'success' => false,
                'message' => 'Validation failed',
                'errors' => ['email' => ['The email field is required.']],
            ]);

        $this->get('/api/_test/forbidden')
            ->assertStatus(403)
            ->assertExactJson([
                'success' => false,
                'message' => 'You do not own this resource.',
            ]);

        $this->get('/api/_test/throttle')
            ->assertStatus(429)
            ->assertExactJson([
                'success' => false,
                'message' => 'Too many requests. Please try again later.',
            ]);

        $sqlResponse = $this->get('/api/_test/sql-error');
        $sqlResponse->assertStatus(500)
            ->assertExactJson([
                'success' => false,
                'message' => 'A database error occurred.',
            ]);
        $this->assertStringNotContainsString('SQLSTATE', $sqlResponse->getContent());
        $this->assertStringNotContainsString('secret_table', $sqlResponse->getContent());
    }

    public function test_user_role_is_not_mass_assignable_and_sanctum_expiration_is_configured(): void
    {
        $user = User::query()->create([
            'email' => 'massassign@example.com',
            'password' => Hash::make('secret123'),
            'full_name' => 'Mass Assign Attempt',
            'role' => 'admin',
        ]);

        $user->refresh();
        $this->assertSame('owner', $user->role);
        $this->assertSame(10080, config('sanctum.expiration'));
    }

    public function test_legacy_seeder_skips_demo_accounts_in_production_environment(): void
    {
        $originalEnv = $this->app->environment();
        $this->app->detectEnvironment(static fn (): string => 'production');

        try {
            app(LegacyDataSeeder::class)->run();
        } finally {
            $this->app->detectEnvironment(static fn (): string => $originalEnv);
        }

        $this->assertDatabaseMissing('users', ['email' => 'admin@bhfinder.test']);
        $this->assertDatabaseMissing('users', ['email' => 'owner@bhfinder.test']);
    }
}
