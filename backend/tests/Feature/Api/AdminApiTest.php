<?php

declare(strict_types=1);

namespace Tests\Feature\Api;

use App\Models\BoardingHouse;
use App\Models\ModelWeightTiered;
use App\Models\Room;
use App\Models\SearchLog;
use App\Models\TrainingData;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class AdminApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_role_guard_enforces_strict_separation_between_owner_and_admin(): void
    {
        $owner = User::factory()->owner()->create();
        $admin = User::factory()->admin()->create();

        // Unauthenticated requests return 401
        $this->getJson('/api/admin/dashboard')->assertStatus(401);
        $this->getJson('/api/owner/dashboard')->assertStatus(401);

        // Owner cannot access /api/admin/*
        Sanctum::actingAs($owner);
        $this->getJson('/api/admin/dashboard')
            ->assertStatus(403)
            ->assertJsonPath('success', false)
            ->assertJsonPath('message', 'Forbidden: insufficient permissions.');
        $this->getJson('/api/admin/owners')->assertStatus(403);
        $this->getJson('/api/admin/boarding-houses')->assertStatus(403);
        $this->getJson('/api/admin/rooms')->assertStatus(403);
        $this->getJson('/api/admin/ai/status')->assertStatus(403);
        $this->postJson('/api/admin/ai/train')->assertStatus(403);

        // Admin cannot access /api/owner/*
        Sanctum::actingAs($admin);
        $this->getJson('/api/owner/dashboard')
            ->assertStatus(403)
            ->assertJsonPath('message', 'Forbidden: insufficient permissions.');
        $this->getJson('/api/owner/boarding-houses')->assertStatus(403);
        $this->getJson('/api/owner/pricing-insights')->assertStatus(403);
    }

    public function test_admin_dashboard_and_owners_list(): void
    {
        $admin = User::factory()->admin()->create();
        $owner1 = User::factory()->owner()->create(['full_name' => 'Alice Owner']);
        $owner2 = User::factory()->owner()->create(['full_name' => 'Bob Owner']);

        $bh1 = BoardingHouse::factory()->create(['owner_id' => $owner1->id, 'city' => 'Tandag City']);
        Room::factory()->count(2)->create(['bh_id' => $bh1->id, 'status' => 'available']);
        Room::factory()->occupied()->create(['bh_id' => $bh1->id]);

        SearchLog::query()->create([
            'city' => 'Tandag City',
            'budget' => 3000,
            'results_count' => 2,
            'searched_at' => Carbon::now(),
        ]);

        TrainingData::query()->create([
            'budget' => 3000,
            'wifi' => true,
            'ac' => false,
            'bathroom' => true,
            'kitchen' => false,
            'parking' => false,
            'final_price' => 2800,
            'city' => 'Tandag City',
            'logged_at' => Carbon::now(),
            'tier' => 'MID',
        ]);

        Sanctum::actingAs($admin);

        $this->getJson('/api/admin/dashboard')
            ->assertOk()
            ->assertJsonPath('data.stats.total_bh', 1)
            ->assertJsonPath('data.stats.total_rooms', 3)
            ->assertJsonPath('data.stats.available_rooms', 2)
            ->assertJsonPath('data.stats.occupied_rooms', 1)
            ->assertJsonPath('data.stats.total_owners', 2)
            ->assertJsonPath('data.stats.occupancy_rate', 33.3)
            ->assertJsonPath('data.stats.total_searches', 1)
            ->assertJsonPath('data.stats.total_training_samples', 1)
            ->assertJsonPath('data.stats.trained_cities', 0);

        $owners = $this->getJson('/api/admin/owners');
        $owners->assertOk()
            ->assertJsonCount(2, 'data.owners')
            ->assertJsonPath('data.owners.0.full_name', 'Alice Owner')
            ->assertJsonPath('data.owners.0.boarding_houses_count', 1)
            ->assertJsonPath('data.owners.0.rooms_count', 3)
            ->assertJsonPath('data.owners.0.available_rooms_count', 2)
            ->assertJsonPath('data.owners.1.full_name', 'Bob Owner')
            ->assertJsonPath('data.owners.1.boarding_houses_count', 0);
    }

    public function test_admin_boarding_house_crud_owner_reassignment_and_photo_cleanup(): void
    {
        Storage::fake('public');

        $admin = User::factory()->admin()->create();
        $owner1 = User::factory()->owner()->create();
        $owner2 = User::factory()->owner()->create();

        Sanctum::actingAs($admin);

        // Rejects admin user as owner_id
        $this->postJson('/api/admin/boarding-houses', [
            'owner_id' => $admin->id,
            'name' => 'Bad Assignment',
            'address' => 'Street 1',
            'city' => 'Tandag City',
            'contact_number' => '09171234567',
            'latitude' => 9.07,
            'longitude' => 126.19,
        ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['owner_id']);

        // Create BH assigned to owner1
        $created = $this->postJson('/api/admin/boarding-houses', [
            'owner_id' => $owner1->id,
            'name' => 'Admin Managed BH',
            'address' => 'Poblacion Main St',
            'city' => 'San Miguel',
            'barangay' => 'Poblacion',
            'contact_number' => '09171234567',
            'latitude' => 8.95,
            'longitude' => 126.05,
        ]);

        $created->assertCreated()
            ->assertJsonPath('data.boarding_house.owner_id', $owner1->id)
            ->assertJsonPath('data.boarding_house.owner.id', $owner1->id);

        $bhId = (int) $created->json('data.boarding_house.id');

        // Reassign BH to owner2
        $this->putJson("/api/admin/boarding-houses/{$bhId}", [
            'owner_id' => $owner2->id,
            'name' => 'Admin Managed BH Reassigned',
            'address' => 'Poblacion Main St',
            'city' => 'San Miguel',
            'barangay' => 'Poblacion',
            'contact_number' => '09171234567',
            'latitude' => 8.95,
            'longitude' => 126.05,
        ])
            ->assertOk()
            ->assertJsonPath('data.boarding_house.owner_id', $owner2->id)
            ->assertJsonPath('data.boarding_house.owner.id', $owner2->id);

        // Filter by owner_id & city
        $this->getJson("/api/admin/boarding-houses?owner_id={$owner2->id}&city=San+Miguel")
            ->assertOk()
            ->assertJsonCount(1, 'data.boarding_houses');

        // Create a room with photo under BH via AdminRoomController
        $photo = UploadedFile::fake()->image('admin-room.jpg', 500, 400);
        $roomRes = $this->post("/api/admin/boarding-houses/{$bhId}/rooms", [
            'room_number' => 'A-201',
            'price' => 3500,
            'capacity' => 2,
            'status' => 'available',
            'has_wifi' => '1',
            'has_ac' => '1',
            'photo' => $photo,
        ], ['Accept' => 'application/json'])->assertCreated();

        $roomId = (int) $roomRes->json('data.room.id');
        $roomPhoto = (string) $roomRes->json('data.room.photo_filename');
        Storage::disk('public')->assertExists('rooms/'.$roomPhoto);

        // Global /api/admin/rooms & per-BH rooms
        $this->getJson("/api/admin/rooms?bh_id={$bhId}&status=available&search=A-201")
            ->assertOk()
            ->assertJsonCount(1, 'data.rooms');

        $this->getJson("/api/admin/boarding-houses/{$bhId}/rooms")
            ->assertOk()
            ->assertJsonPath('data.boarding_house.id', $bhId)
            ->assertJsonCount(1, 'data.rooms');

        // Show single BH & single room via admin
        $this->getJson("/api/admin/boarding-houses/{$bhId}")
            ->assertOk()
            ->assertJsonPath('data.boarding_house.id', $bhId)
            ->assertJsonCount(1, 'data.boarding_house.rooms');

        $this->getJson("/api/admin/rooms/{$roomId}")
            ->assertOk()
            ->assertJsonPath('data.room.id', $roomId)
            ->assertJsonPath('data.room.photo_filename', $roomPhoto);

        // Update room via admin
        $this->post("/api/admin/rooms/{$roomId}", [
            '_method' => 'PUT',
            'room_number' => 'A-201',
            'price' => 4200,
            'capacity' => 3,
            'status' => 'occupied',
            'has_wifi' => '1',
            'has_ac' => '1',
            'has_bathroom' => '1',
        ], ['Accept' => 'application/json'])
            ->assertOk()
            ->assertJsonPath('data.room.status', 'occupied')
            ->assertJsonPath('data.room.capacity', 3);

        // Create second room with photo, delete it via DELETE /api/admin/rooms/{room}, verify photo cleanup
        $photo2 = UploadedFile::fake()->image('admin-room-2.png', 400, 300);
        $room2Res = $this->post("/api/admin/boarding-houses/{$bhId}/rooms", [
            'room_number' => 'A-202',
            'price' => 2800,
            'capacity' => 1,
            'status' => 'available',
            'photo' => $photo2,
        ], ['Accept' => 'application/json'])->assertCreated();

        $room2Id = (int) $room2Res->json('data.room.id');
        $room2Photo = (string) $room2Res->json('data.room.photo_filename');
        Storage::disk('public')->assertExists('rooms/'.$room2Photo);

        $this->deleteJson("/api/admin/rooms/{$room2Id}")
            ->assertOk()
            ->assertJsonPath('data.deleted', true);
        Storage::disk('public')->assertMissing('rooms/'.$room2Photo);

        // Delete BH cleans up remaining room photo!
        $this->deleteJson("/api/admin/boarding-houses/{$bhId}")
            ->assertOk()
            ->assertJsonPath('data.deleted', true);

        Storage::disk('public')->assertMissing('rooms/'.$roomPhoto);
    }

    public function test_admin_ai_status_and_train_endpoints(): void
    {
        $admin = User::factory()->admin()->create();
        $bh = BoardingHouse::factory()->create(['city' => 'Tandag City']);
        Room::factory()->count(4)->create([
            'bh_id' => $bh->id,
            'price' => 3000,
            'status' => 'available',
            'has_wifi' => true,
        ]);

        // Seed 25 training samples across tiers so legacy (>=20) and MID (>=10) train cleanly
        for ($i = 0; $i < 25; $i++) {
            TrainingData::query()->create([
                'budget' => 3000 + (($i % 5) * 500),
                'wifi' => true,
                'ac' => $i % 2 === 0,
                'bathroom' => true,
                'kitchen' => false,
                'parking' => false,
                'final_price' => 2500 + (($i % 5) * 400),
                'city' => 'Tandag City',
                'logged_at' => Carbon::now()->subMinutes($i),
                'tier' => $i < 15 ? 'MID' : 'HIGH',
            ]);
        }

        Sanctum::actingAs($admin);

        // Trigger city-specific training
        $trainRes = $this->postJson('/api/admin/ai/train', [
            'city' => 'Tandag City',
            'reclassify_rooms' => true,
        ]);

        $trainRes->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.cities_trained', ['Tandag City'])
            ->assertJsonPath('data.models_trained', 3)
            ->assertJsonPath('data.models_skipped', 1)
            ->assertJsonPath('data.rooms_reclassified', 4)
            ->assertJsonPath('data.results.Tandag City.legacy.success', true)
            ->assertJsonPath('data.results.Tandag City.tiers.MID.success', true)
            ->assertJsonPath('data.results.Tandag City.tiers.HIGH.success', true);

        // Check AI status endpoint matches Flutter AiAdminStatusResponse & CityAiAdminSummary contract
        $statusRes = $this->getJson('/api/admin/ai/status');
        $statusRes->assertOk()
            ->assertJsonPath('data.total_training_samples', 25)
            ->assertJsonPath('data.trained_cities_count', 1)
            ->assertJsonPath('data.cities.0.city', 'Tandag City')
            ->assertJsonPath('data.cities.0.training_samples', 25)
            ->assertJsonPath('data.cities.0.is_trained', true)
            ->assertJsonPath('data.cities.0.legacy_model.is_trained', true)
            ->assertJsonStructure([
                'data' => [
                    'cities' => [
                        '*' => [
                            'city',
                            'training_samples',
                            'total_rooms',
                            'tier_counts' => ['LOW', 'MID', 'HIGH'],
                            'tier_sample_counts' => ['LOW', 'MID', 'HIGH'],
                            'legacy_model' => ['w_budget', 'w_wifi', 'w_ac', 'w_bathroom', 'w_kitchen', 'w_parking', 'bias', 'is_trained'],
                            'tiered_models' => ['LOW', 'MID', 'HIGH'],
                            'is_trained',
                            'last_trained',
                        ],
                    ],
                    'training_logs',
                    'recent_logs',
                    'total_training_samples',
                    'trained_cities_count',
                    'summary',
                ],
            ]);

        $this->assertNotEmpty($statusRes->json('data.training_logs'));

        // Trigger all-cities training without specifying city
        $this->postJson('/api/admin/ai/train', ['reclassify_rooms' => false])
            ->assertOk()
            ->assertJsonPath('data.cities_processed', 1)
            ->assertJsonPath('data.models_trained', 3)
            ->assertJsonPath('data.models_skipped', 1)
            ->assertJsonPath('data.rooms_reclassified', 0);
    }

    public function test_admin_ai_train_reports_skipped_models_honestly_and_status_exposes_model_version(): void
    {
        $admin = User::factory()->admin()->create();
        BoardingHouse::factory()->create(['city' => 'TinyTown']);

        // Only 3 samples -> 0 models can train (all 4 skipped: legacy + LOW/MID/HIGH)
        for ($i = 0; $i < 3; $i++) {
            TrainingData::query()->create([
                'budget' => 3000,
                'wifi' => true,
                'ac' => false,
                'bathroom' => true,
                'kitchen' => false,
                'parking' => false,
                'final_price' => 2800,
                'city' => 'TinyTown',
                'logged_at' => Carbon::now(),
                'tier' => 'MID',
            ]);
        }

        // Seed a broken legacy v1 tiered model row to verify status + dashboard ignore it
        ModelWeightTiered::query()->create([
            'city' => 'TinyTown',
            'tier' => 'MID',
            'w_budget' => 0.001,
            'w_wifi' => 0.001,
            'w_ac' => 0.001,
            'w_bathroom' => 0.001,
            'w_kitchen' => 0.001,
            'w_parking' => 0.001,
            'bias' => 0.01,
            'training_samples' => 25,
            'final_error' => 0.005,
            'last_trained' => Carbon::now(),
            'model_version' => 'v1',
        ]);

        Sanctum::actingAs($admin);

        $trainRes = $this->postJson('/api/admin/ai/train', ['city' => 'TinyTown']);
        $trainRes->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.cities_trained', [])
            ->assertJsonPath('data.cities_processed', 1)
            ->assertJsonPath('data.models_trained', 0)
            ->assertJsonPath('data.models_skipped', 4);
        $this->assertStringContainsString('No models met minimum sample thresholds', (string) $trainRes->json('message'));

        // Status endpoint exposes model_version='v1' and reports can_predict=false / is_trained=false
        $statusRes = $this->getJson('/api/admin/ai/status');
        $statusRes->assertOk()
            ->assertJsonPath('data.trained_cities_count', 0)
            ->assertJsonPath('data.cities.0.is_trained', false)
            ->assertJsonPath('data.cities.0.tiered_models.MID.model_version', 'v1')
            ->assertJsonPath('data.cities.0.tiered_models.MID.can_predict', false)
            ->assertJsonPath('data.cities.0.tiered_models.MID.is_trained', false);

        // Admin dashboard trained_cities also ignores v1 tiered weights
        $this->getJson('/api/admin/dashboard')
            ->assertOk()
            ->assertJsonPath('data.stats.trained_cities', 0);
    }
}
