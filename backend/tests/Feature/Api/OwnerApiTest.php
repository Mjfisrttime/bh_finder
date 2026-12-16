<?php

declare(strict_types=1);

namespace Tests\Feature\Api;

use App\Models\BoardingHouse;
use App\Models\Room;
use App\Models\RoomTierClassification;
use App\Models\SearchLog;
use App\Models\User;
use App\Services\AI\RoomTierClassifierService;
use App\Services\RoomPhotoService;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Storage;
use InvalidArgumentException;
use Laravel\Sanctum\Sanctum;
use RuntimeException;
use Tests\TestCase;

class OwnerApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_owner_dashboard_returns_accurate_kpis_and_recent_boarding_houses(): void
    {
        $owner = User::factory()->owner()->create();
        $otherOwner = User::factory()->owner()->create();

        $bh = BoardingHouse::factory()->create(['owner_id' => $owner->id, 'city' => 'Tandag City']);
        Room::factory()->create(['bh_id' => $bh->id, 'price' => 2000, 'status' => 'available']);
        Room::factory()->occupied()->create(['bh_id' => $bh->id, 'price' => 4000]);

        // Unrelated owner's BH must NOT affect stats
        $otherBh = BoardingHouse::factory()->create(['owner_id' => $otherOwner->id]);
        Room::factory()->count(5)->create(['bh_id' => $otherBh->id, 'price' => 9000]);

        Sanctum::actingAs($owner);

        $this->getJson('/api/owner/dashboard')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.stats.total_bh', 1)
            ->assertJsonPath('data.stats.total_rooms', 2)
            ->assertJsonPath('data.stats.available_rooms', 1)
            ->assertJsonPath('data.stats.occupied_rooms', 1)
            ->assertJsonPath('data.stats.avg_price', 3000)
            ->assertJsonPath('data.stats.occupancy_rate', 50)
            ->assertJsonPath('data.user.id', $owner->id)
            ->assertJsonCount(1, 'data.recent_boarding_houses');
    }

    public function test_owner_boarding_house_crud_and_cross_owner_idor_denial(): void
    {
        $owner = User::factory()->owner()->create();
        $otherOwner = User::factory()->owner()->create();

        $otherBh = BoardingHouse::factory()->create(['owner_id' => $otherOwner->id]);
        $otherRoom = Room::factory()->create(['bh_id' => $otherBh->id]);

        Sanctum::actingAs($owner);

        // Create valid BH
        $create = $this->postJson('/api/owner/boarding-houses', [
            'name' => 'Sunrise Haven BH',
            'address' => 'Purok 2, Mabua',
            'city' => 'Tandag City',
            'barangay' => 'Mabua',
            'contact_number' => '09171234567',
            'description' => 'Clean and quiet boarding house.',
            'latitude' => 9.0785,
            'longitude' => 126.1981,
        ]);

        $create->assertCreated()
            ->assertJsonPath('data.boarding_house.owner_id', $owner->id)
            ->assertJsonPath('data.boarding_house.name', 'Sunrise Haven BH');

        $bhId = (int) $create->json('data.boarding_house.id');

        // List with filter only returns own BHs
        $this->getJson('/api/owner/boarding-houses?search=Sunrise&city=Tandag+City')
            ->assertOk()
            ->assertJsonCount(1, 'data.boarding_houses');

        // Show & update own BH
        $this->getJson("/api/owner/boarding-houses/{$bhId}")
            ->assertOk()
            ->assertJsonPath('data.boarding_house.id', $bhId);

        $this->putJson("/api/owner/boarding-houses/{$bhId}", [
            'name' => 'Sunrise Haven Updated',
            'address' => 'Purok 3, Mabua',
            'city' => 'Tandag City',
            'barangay' => 'Mabua',
            'contact_number' => '+639171234567',
            'description' => 'Updated description',
            'latitude' => 9.0790,
            'longitude' => 126.1985,
        ])
            ->assertOk()
            ->assertJsonPath('data.boarding_house.name', 'Sunrise Haven Updated');

        // Validation failure for invalid PH contact & coordinates
        $this->postJson('/api/owner/boarding-houses', [
            'name' => 'Invalid BH',
            'address' => 'Somewhere',
            'city' => 'Tandag City',
            'contact_number' => '12345',
            'latitude' => 45.0,
            'longitude' => 10.0,
        ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['contact_number', 'latitude', 'longitude']);

        // Cross-owner IDOR denial (403) across EVERY single-resource & nested endpoint!
        $this->getJson("/api/owner/boarding-houses/{$otherBh->id}")->assertStatus(403);
        $this->putJson("/api/owner/boarding-houses/{$otherBh->id}", [
            'name' => 'Hijack Attempt',
            'address' => 'Addr',
            'city' => 'Tandag City',
            'contact_number' => '09171234567',
            'latitude' => 9.07,
            'longitude' => 126.19,
        ])->assertStatus(403);
        $this->deleteJson("/api/owner/boarding-houses/{$otherBh->id}")->assertStatus(403);

        $this->getJson("/api/owner/boarding-houses/{$otherBh->id}/rooms")->assertStatus(403);
        $this->postJson("/api/owner/boarding-houses/{$otherBh->id}/rooms", [
            'room_number' => 'Room 999',
            'price' => 2500,
            'capacity' => 2,
            'status' => 'available',
        ])->assertStatus(403);

        $this->getJson("/api/owner/rooms/{$otherRoom->id}")->assertStatus(403);
        $this->putJson("/api/owner/rooms/{$otherRoom->id}", [
            'room_number' => 'Hacked',
            'price' => 1000,
            'capacity' => 1,
            'status' => 'occupied',
        ])->assertStatus(403);
        $this->postJson("/api/owner/rooms/{$otherRoom->id}", [
            'room_number' => 'Hacked',
            'price' => 1000,
            'capacity' => 1,
            'status' => 'occupied',
        ])->assertStatus(403);
        $this->deleteJson("/api/owner/rooms/{$otherRoom->id}")->assertStatus(403);

        $this->postJson('/api/owner/price-preview', [
            'bh_id' => $otherBh->id,
            'has_wifi' => true,
        ])->assertStatus(403);
    }

    public function test_room_photo_upload_atomic_swap_reclassification_remove_and_cascade_cleanup(): void
    {
        Storage::fake('public');

        $owner = User::factory()->owner()->create();
        $bh = BoardingHouse::factory()->create(['owner_id' => $owner->id, 'city' => 'Tandag City']);

        // Peer rooms for price percentile contrast
        Room::factory()->create(['bh_id' => $bh->id, 'price' => 1200, 'status' => 'available']);
        Room::factory()->create(['bh_id' => $bh->id, 'price' => 6000, 'status' => 'available']);

        Sanctum::actingAs($owner);

        // 1. Create room with multipart photo upload (0 amenities, cheap -> LOW tier)
        $photo1 = UploadedFile::fake()->image('room1.jpg', 640, 480);

        $createResponse = $this->post("/api/owner/boarding-houses/{$bh->id}/rooms", [
            'room_number' => 'Room 101',
            'price' => 1000,
            'capacity' => 1,
            'status' => 'available',
            'has_wifi' => '0',
            'has_ac' => '0',
            'has_bathroom' => '0',
            'has_kitchen' => '0',
            'has_parking' => '0',
            'photo' => $photo1,
        ], ['Accept' => 'application/json']);

        $createResponse->assertCreated()
            ->assertJsonPath('data.room.room_number', 'Room 101')
            ->assertJsonPath('data.room.tier', 'LOW');

        $roomId = (int) $createResponse->json('data.room.id');
        $firstPhotoFilename = (string) $createResponse->json('data.room.photo_filename');
        $this->assertNotEmpty($firstPhotoFilename);
        Storage::disk('public')->assertExists('rooms/'.$firstPhotoFilename);

        // Verify owner room list & single-room show endpoints
        $this->getJson("/api/owner/boarding-houses/{$bh->id}/rooms")
            ->assertOk()
            ->assertJsonPath('data.boarding_house.id', $bh->id)
            ->assertJsonCount(3, 'data.rooms');

        $this->getJson("/api/owner/rooms/{$roomId}")
            ->assertOk()
            ->assertJsonPath('data.room.id', $roomId)
            ->assertJsonPath('data.room.photo_filename', $firstPhotoFilename);

        $this->assertDatabaseHas('room_tier_classifications', [
            'room_id' => $roomId,
            'assigned_tier' => 'LOW',
            'amenity_count' => 0,
        ]);

        // 2. Edit room via multipart POST with _method=PUT: swap photo & upgrade amenities/price -> HIGH tier!
        $photo2 = UploadedFile::fake()->image('room1-new.png', 800, 600);

        $updateResponse = $this->post("/api/owner/rooms/{$roomId}", [
            '_method' => 'PUT',
            'room_number' => 'Room 101',
            'price' => 7500,
            'capacity' => 2,
            'status' => 'available',
            'has_wifi' => '1',
            'has_ac' => '1',
            'has_bathroom' => '1',
            'has_kitchen' => '1',
            'has_parking' => '1',
            'photo' => $photo2,
        ], ['Accept' => 'application/json']);

        $updateResponse->assertOk()
            ->assertJsonPath('data.room.tier', 'HIGH')
            ->assertJsonPath('data.room.tier_label', 'PREMIUM')
            ->assertJsonPath('data.room.amenity_count', 5);

        $secondPhotoFilename = (string) $updateResponse->json('data.room.photo_filename');
        $this->assertNotSame($firstPhotoFilename, $secondPhotoFilename);
        Storage::disk('public')->assertMissing('rooms/'.$firstPhotoFilename);
        Storage::disk('public')->assertExists('rooms/'.$secondPhotoFilename);

        $tierRow = RoomTierClassification::query()->findOrFail($roomId);
        $this->assertSame('HIGH', $tierRow->assigned_tier);
        $this->assertSame(5, $tierRow->amenity_count);

        // 3. Remove photo flag clears photo_filename & deletes file
        $this->post("/api/owner/rooms/{$roomId}", [
            'room_number' => 'Room 101',
            'price' => 7500,
            'capacity' => 2,
            'status' => 'available',
            'has_wifi' => '1',
            'has_ac' => '1',
            'has_bathroom' => '1',
            'has_kitchen' => '1',
            'has_parking' => '1',
            'remove_photo' => '1',
        ], ['Accept' => 'application/json'])
            ->assertOk()
            ->assertJsonPath('data.room.photo_filename', null)
            ->assertJsonPath('data.room.photo_url', null);

        Storage::disk('public')->assertMissing('rooms/'.$secondPhotoFilename);

        // 4. Create second room with photo, then delete room -> deletes its photo
        $photo3 = UploadedFile::fake()->image('room2.webp', 400, 300);
        $room2Res = $this->post("/api/owner/boarding-houses/{$bh->id}/rooms", [
            'room_number' => 'Room 102',
            'price' => 3000,
            'capacity' => 2,
            'status' => 'available',
            'photo' => $photo3,
        ], ['Accept' => 'application/json'])->assertCreated();

        $room2Id = (int) $room2Res->json('data.room.id');
        $room2Photo = (string) $room2Res->json('data.room.photo_filename');
        Storage::disk('public')->assertExists('rooms/'.$room2Photo);

        $this->deleteJson("/api/owner/rooms/{$room2Id}")
            ->assertOk()
            ->assertJsonPath('data.deleted', true);

        Storage::disk('public')->assertMissing('rooms/'.$room2Photo);
        $this->assertDatabaseMissing('rooms', ['id' => $room2Id]);

        // 5. Create room with photo, then delete BH -> cleans up ALL room photos!
        $photo4 = UploadedFile::fake()->image('room3.jpg', 400, 300);
        $room3Res = $this->post("/api/owner/boarding-houses/{$bh->id}/rooms", [
            'room_number' => 'Room 103',
            'price' => 3500,
            'capacity' => 2,
            'status' => 'available',
            'photo' => $photo4,
        ], ['Accept' => 'application/json'])->assertCreated();

        $room3Photo = (string) $room3Res->json('data.room.photo_filename');
        Storage::disk('public')->assertExists('rooms/'.$room3Photo);

        $this->deleteJson("/api/owner/boarding-houses/{$bh->id}")
            ->assertOk()
            ->assertJsonPath('data.deleted', true);

        Storage::disk('public')->assertMissing('rooms/'.$room3Photo);
        $this->assertDatabaseMissing('boarding_houses', ['id' => $bh->id]);
    }

    public function test_photo_service_rejects_path_traversal(): void
    {
        Storage::fake('public');
        Storage::disk('public')->put('secret.txt', 'do-not-delete');

        $service = app(RoomPhotoService::class);
        $service->delete('../secret.txt');
        $service->delete('rooms/../secret.txt');
        $service->delete('..\\secret.txt');

        Storage::disk('public')->assertExists('secret.txt');
    }

    public function test_price_preview_and_pricing_insights_return_flutter_contract(): void
    {
        $owner = User::factory()->owner()->create();
        $bh = BoardingHouse::factory()->create(['owner_id' => $owner->id, 'city' => 'Tandag City']);

        Room::factory()->create([
            'bh_id' => $bh->id,
            'room_number' => 'R-101',
            'price' => 3000,
            'has_wifi' => true,
            'has_ac' => true,
            'has_bathroom' => true,
        ]);

        SearchLog::query()->create([
            'city' => 'Tandag City',
            'budget' => 3500,
            'wants_wifi' => true,
            'wants_ac' => true,
            'wants_bathroom' => false,
            'wants_kitchen' => false,
            'wants_parking' => false,
            'results_count' => 1,
            'searched_at' => Carbon::now(),
        ]);

        Sanctum::actingAs($owner);

        $this->postJson('/api/owner/price-preview', [
            'bh_id' => $bh->id,
            'capacity' => 2,
            'has_wifi' => true,
            'has_ac' => true,
            'has_bathroom' => true,
            'has_kitchen' => false,
            'has_parking' => false,
        ])
            ->assertOk()
            ->assertJsonStructure([
                'success',
                'data' => [
                    'tier',
                    'tier_label',
                    'price',
                    'min_price',
                    'max_price',
                    'confidence',
                    'mode',
                    'quality_score',
                    'amenity_count',
                    'samples',
                    'method',
                ],
            ]);

        $insights = $this->getJson('/api/owner/pricing-insights');
        $insights->assertOk()
            ->assertJsonStructure([
                'success',
                'data' => [
                    'boarding_houses' => [
                        '*' => [
                            'id',
                            'name',
                            'city',
                            'address',
                            'rooms' => [
                                '*' => [
                                    'id',
                                    'room_number',
                                    'current_price',
                                    'recommended_price',
                                    'min_price',
                                    'max_price',
                                    'price_diff',
                                    'price_diff_percent',
                                    'price_status',
                                    'tier',
                                    'tier_label',
                                    'quality_score',
                                    'amenity_count',
                                    'confidence',
                                    'mode',
                                    'method',
                                    'samples',
                                ],
                            ],
                        ],
                    ],
                    'cities_analysis' => [
                        'Tandag City' => [
                            'city',
                            'total_searches',
                            'avg_budget',
                            'min_budget',
                            'max_budget',
                            'avg_room_price',
                            'total_rooms',
                            'available_rooms',
                            'amenity_demand',
                            'budget_ranges',
                        ],
                    ],
                    'model_status' => [
                        'Tandag City' => [
                            'city',
                            'total_samples',
                            'is_trained',
                            'mode',
                            'legacy_model' => ['w_budget', 'w_wifi', 'w_ac', 'bias', 'is_trained'],
                            'tiered_models' => ['LOW', 'MID', 'HIGH'],
                            'tier_sample_counts',
                        ],
                    ],
                ],
            ]);
        // Empty owner with 0 boarding houses still returns clean structure with zero errors
        $emptyOwner = User::factory()->owner()->create();
        Sanctum::actingAs($emptyOwner);

        $this->getJson('/api/owner/pricing-insights')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.boarding_houses', []);
    }

    public function test_widened_philippines_bounds_strict_photo_mime_and_transaction_rollback(): void
    {
        Storage::fake('public');

        $owner = User::factory()->owner()->create();
        Sanctum::actingAs($owner);

        // Accepts Palawan / Batanes bounds (4.5..21.5, 116.0..127.5)
        $bhRes = $this->postJson('/api/owner/boarding-houses', [
            'name' => 'Palawan Cove BH',
            'address' => 'Puerto Princesa',
            'city' => 'Puerto Princesa',
            'contact_number' => '09171234567',
            'latitude' => 4.6,
            'longitude' => 117.0,
        ]);
        $bhRes->assertCreated();
        $bhId = (int) $bhRes->json('data.boarding_house.id');

        // Rejects just outside bounds
        $this->postJson('/api/owner/boarding-houses', [
            'name' => 'Outside PH',
            'address' => 'Nowhere',
            'city' => 'Nowhere',
            'contact_number' => '09171234567',
            'latitude' => 4.4,
            'longitude' => 127.6,
        ])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['latitude', 'longitude']);

        // RoomRequest rejects oversized image dimensions (> 4096px)
        $oversizedPhoto = UploadedFile::fake()->image('too_wide.png', 4097, 10);
        $this->post("/api/owner/boarding-houses/{$bhId}/rooms", [
            'room_number' => 'Room Huge',
            'price' => 2500,
            'capacity' => 1,
            'status' => 'available',
            'photo' => $oversizedPhoto,
        ], ['Accept' => 'application/json'])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['photo']);

        // RoomPhotoService::store rejects spoofed non-image MIME type instead of silently falling back to jpg
        $photoService = app(RoomPhotoService::class);
        $textFile = UploadedFile::fake()->createWithContent('spoofed.jpg', '<?php echo "not an image";');

        $threw = false;
        try {
            $photoService->store($textFile);
        } catch (InvalidArgumentException) {
            $threw = true;
        }
        $this->assertTrue($threw, 'Expected RoomPhotoService::store() to reject non-image MIME types.');
    }

    public function test_room_store_and_update_roll_back_db_and_preserve_old_photo_on_failure(): void
    {
        Storage::fake('public');

        $owner = User::factory()->owner()->create();
        $bh = BoardingHouse::factory()->create(['owner_id' => $owner->id, 'city' => 'Tandag City']);

        $existingPhotoFile = UploadedFile::fake()->image('existing.jpg', 300, 200);
        Storage::disk('public')->putFileAs('rooms', $existingPhotoFile, 'existing.jpg');
        $existingRoom = Room::factory()->create([
            'bh_id' => $bh->id,
            'room_number' => 'Room Keep',
            'price' => 2500,
            'photo_filename' => 'existing.jpg',
        ]);

        Sanctum::actingAs($owner);

        $failingClassifier = $this->mock(RoomTierClassifierService::class);
        $failingClassifier->shouldReceive('classifyAndSave')
            ->twice()
            ->andThrow(new RuntimeException('Simulated classification failure'));

        // 1. Store rolls back DB row and cleans up newly uploaded photo
        $storePhoto = UploadedFile::fake()->image('rollback_store.jpg', 300, 200);
        $this->post("/api/owner/boarding-houses/{$bh->id}/rooms", [
            'room_number' => 'Room Rollback',
            'price' => 2800,
            'capacity' => 1,
            'status' => 'available',
            'photo' => $storePhoto,
        ], ['Accept' => 'application/json'])
            ->assertStatus(500);

        $this->assertSame(1, Room::query()->where('bh_id', $bh->id)->count());
        $this->assertSame(['rooms/existing.jpg'], Storage::disk('public')->files('rooms'));

        // 2. Update rolls back DB changes, cleans up new photo, and preserves old photo
        $updatePhoto = UploadedFile::fake()->image('rollback_update.png', 300, 200);
        $this->post("/api/owner/rooms/{$existingRoom->id}", [
            '_method' => 'PUT',
            'room_number' => 'Room Mutated',
            'price' => 9999,
            'capacity' => 4,
            'status' => 'occupied',
            'photo' => $updatePhoto,
        ], ['Accept' => 'application/json'])
            ->assertStatus(500);

        $existingRoom->refresh();
        $this->assertSame('Room Keep', $existingRoom->room_number);
        $this->assertSame('existing.jpg', $existingRoom->photo_filename);
        Storage::disk('public')->assertExists('rooms/existing.jpg');
        $this->assertSame(['rooms/existing.jpg'], Storage::disk('public')->files('rooms'));
    }

    public function test_owner_pricing_insights_returns_exact_amenity_counts(): void
    {
        $owner = User::factory()->owner()->create();
        $bh = BoardingHouse::factory()->create(['owner_id' => $owner->id, 'city' => 'ExactCity']);
        Room::factory()->create(['bh_id' => $bh->id, 'price' => 3000]);

        // 1 of 200 searches wants wifi -> 1% (0.5% rounds to 1%).
        // Old formula round((1/100)*200) = 2 (WRONG!); exact count MUST be 1!
        $rows = [];
        $now = Carbon::now()->format('Y-m-d H:i:s');
        for ($i = 0; $i < 200; $i++) {
            $rows[] = [
                'user_id' => null,
                'city' => 'ExactCity',
                'budget' => 3000,
                'wants_wifi' => $i === 0 ? 1 : 0,
                'wants_ac' => 0,
                'wants_bathroom' => 0,
                'wants_kitchen' => 0,
                'wants_parking' => 0,
                'results_count' => 1,
                'searched_at' => $now,
            ];
        }
        SearchLog::query()->insert($rows);

        Sanctum::actingAs($owner);
        $res = $this->getJson('/api/owner/pricing-insights');
        $res->assertOk();

        $demand = collect($res->json('data.cities_analysis.ExactCity.amenity_demand'))->keyBy('key');
        $this->assertSame(1, $demand['wifi']['count']);
        $this->assertSame(1, $demand['wifi']['percentage']);
    }
}
