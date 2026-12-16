<?php

declare(strict_types=1);

namespace Tests\Feature\Api;

use App\Models\BoardingHouse;
use App\Models\Room;
use App\Models\SearchLog;
use App\Models\TrainingData;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\Client\ConnectionException;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Route;
use Illuminate\Support\Facades\Storage;
use Tests\TestCase;

class PublicApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_cities_returns_fallback_when_empty_and_real_stats_when_populated(): void
    {
        $this->getJson('/api/cities')
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.cities', ['San Miguel', 'Tandag City', 'Other'])
            ->assertJsonCount(3, 'data.city_stats');

        $bhSanMiguel = BoardingHouse::factory()->create(['city' => 'San Miguel']);
        $bhTandag = BoardingHouse::factory()->create(['city' => 'Tandag City']);

        Room::factory()->count(2)->create(['bh_id' => $bhSanMiguel->id, 'status' => 'available']);
        Room::factory()->occupied()->create(['bh_id' => $bhSanMiguel->id]);
        Room::factory()->create(['bh_id' => $bhTandag->id, 'status' => 'available']);

        $response = $this->getJson('/api/cities');

        $response->assertOk()
            ->assertJsonPath('data.cities', ['San Miguel', 'Tandag City'])
            ->assertJsonPath('data.city_stats.0', [
                'city' => 'San Miguel',
                'boarding_house_count' => 1,
                'available_room_count' => 2,
            ])
            ->assertJsonPath('data.city_stats.1', [
                'city' => 'Tandag City',
                'boarding_house_count' => 1,
                'available_room_count' => 1,
            ]);
    }

    public function test_search_parses_strict_booleans_scores_zero_amenities_100_and_logs_page_one_only(): void
    {
        $bh = BoardingHouse::factory()->create([
            'city' => 'Tandag City',
            'latitude' => 9.075,
            'longitude' => 126.198,
        ]);

        // Create 3 available rooms without WiFi under budget
        Room::factory()->count(3)->create([
            'bh_id' => $bh->id,
            'price' => 2500,
            'status' => 'available',
            'has_wifi' => false,
            'has_ac' => false,
            'has_bathroom' => false,
            'has_kitchen' => false,
            'has_parking' => false,
        ]);

        // Different city room to test city_only
        $otherBh = BoardingHouse::factory()->create(['city' => 'San Miguel']);
        Room::factory()->create(['bh_id' => $otherBh->id, 'price' => 2000, 'status' => 'available']);

        // wifi=0 MUST NOT turn wifi ON! And 0 requested amenities must give 100% amenity_score & 100% match_score!
        $page1 = $this->getJson('/api/rooms/search?city=Tandag+City&max_budget=3000&wifi=0&ac=0&bathroom=0&kitchen=0&parking=0&city_only=1&page=1&per_page=2');

        $page1->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.applied_filters.wifi', false)
            ->assertJsonPath('data.applied_filters.ac', false)
            ->assertJsonPath('data.applied_filters.city_only', true)
            ->assertJsonPath('data.meta.current_page', 1)
            ->assertJsonPath('data.meta.per_page', 2)
            ->assertJsonPath('data.meta.total', 3)
            ->assertJsonPath('data.meta.last_page', 2)
            ->assertJsonCount(2, 'data.rooms')
            ->assertJsonCount(3, 'data.map_markers')
            ->assertJsonPath('data.rooms.0.score_breakdown.amenity_score', 100)
            ->assertJsonPath('data.rooms.0.match_score', 100)
            ->assertJsonPath('data.rooms.0.badge_level', 'perfect');

        $this->assertSame(1, SearchLog::query()->count());
        $log = SearchLog::query()->firstOrFail();
        $this->assertFalse($log->wants_wifi);
        $this->assertSame(3, $log->results_count);
        $this->assertNull($log->user_id);

        // Page 2 MUST NOT log a duplicate search_logs entry
        $page2 = $this->getJson('/api/rooms/search?city=Tandag+City&max_budget=3000&wifi=0&city_only=1&page=2&per_page=2');

        $page2->assertOk()
            ->assertJsonPath('data.meta.current_page', 2)
            ->assertJsonCount(1, 'data.rooms');

        $this->assertSame(1, SearchLog::query()->count());

        // Authenticated optional Sanctum user is recorded on page 1 search
        $owner = User::factory()->owner()->create();
        $token = $owner->createToken('test')->plainTextToken;

        $this->withToken($token)
            ->postJson('/api/rooms/search', [
                'city' => 'Tandag City',
                'max_budget' => 3000,
                'wifi' => true,
            ])
            ->assertOk()
            ->assertJsonPath('data.applied_filters.wifi', true);

        $this->assertSame(2, SearchLog::query()->count());
        $latestLog = SearchLog::query()->latest('id')->firstOrFail();
        $this->assertSame($owner->id, $latestLog->user_id);
        $this->assertTrue($latestLog->wants_wifi);

        // Invalid boolean string rejected with 422
        $this->getJson('/api/rooms/search?city=Tandag+City&wifi=not-a-bool')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['wifi']);
    }

    public function test_log_click_uses_rooms_true_city_and_inserts_training_data(): void
    {
        $bh = BoardingHouse::factory()->create(['city' => 'San Miguel']);
        $room = Room::factory()->create([
            'bh_id' => $bh->id,
            'price' => 3200,
            'has_wifi' => true,
            'has_ac' => true,
        ]);

        $response = $this->postJson("/api/rooms/{$room->id}/click", [
            'budget' => 4000,
            'wifi' => true,
            'ac' => false,
            'bathroom' => true,
            'kitchen' => false,
            'parking' => false,
        ]);

        $response->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.logged', true)
            ->assertJsonPath('data.city', 'San Miguel')
            ->assertJsonStructure([
                'data' => ['logged', 'training_triggered', 'city', 'tier'],
            ]);

        $this->assertDatabaseHas('training_data', [
            'room_id' => $room->id,
            'city' => 'San Miguel',
            'budget' => 4000,
            'final_price' => 3200,
            'wifi' => 1,
            'ac' => 0,
            'bathroom' => 1,
        ]);

        $this->assertSame(1, TrainingData::query()->count());
    }

    public function test_map_boarding_houses_filters_status_available_amenities_and_price(): void
    {
        $bhAvailableWifi = BoardingHouse::factory()->create([
            'name' => 'Alpha Residence',
            'city' => 'Tandag City',
            'latitude' => 9.071,
            'longitude' => 126.199,
        ]);
        Room::factory()->create([
            'bh_id' => $bhAvailableWifi->id,
            'price' => 2500,
            'status' => 'available',
            'has_wifi' => true,
            'has_ac' => false,
        ]);

        $bhOccupiedOnly = BoardingHouse::factory()->create([
            'name' => 'Beta Fully Occupied',
            'city' => 'Tandag City',
            'latitude' => 9.075,
            'longitude' => 126.201,
        ]);
        Room::factory()->occupied()->create([
            'bh_id' => $bhOccupiedOnly->id,
            'price' => 1800,
            'has_wifi' => true,
            'has_ac' => true,
        ]);

        $bhMixed = BoardingHouse::factory()->create([
            'name' => 'Gamma Mixed',
            'city' => 'San Miguel',
            'latitude' => 8.950,
            'longitude' => 126.050,
        ]);
        // Occupied WiFi room + available non-WiFi room
        Room::factory()->occupied()->create([
            'bh_id' => $bhMixed->id,
            'price' => 2000,
            'has_wifi' => true,
        ]);
        Room::factory()->create([
            'bh_id' => $bhMixed->id,
            'price' => 4500,
            'status' => 'available',
            'has_wifi' => false,
        ]);

        // Unfiltered returns all 3
        $all = $this->getJson('/api/map/boarding-houses');
        $all->assertOk()
            ->assertJsonCount(3, 'data.boarding_houses')
            ->assertJsonStructure([
                'data' => [
                    'boarding_houses',
                    'cities',
                    'price_bounds' => ['min', 'max'],
                    'default_center' => ['lat', 'lng'],
                ],
            ]);

        // status=available excludes Beta Fully Occupied!
        $availableOnly = $this->getJson('/api/map/boarding-houses?status=available');
        $availableOnly->assertOk()
            ->assertJsonCount(2, 'data.boarding_houses');
        $names = collect($availableOnly->json('data.boarding_houses'))->pluck('name')->all();
        $this->assertNotContains('Beta Fully Occupied', $names);

        // status=available & wifi=1 excludes Gamma Mixed because its only WiFi room is occupied!
        $availableWifi = $this->getJson('/api/map/boarding-houses?status=available&wifi=1');
        $availableWifi->assertOk()
            ->assertJsonCount(1, 'data.boarding_houses')
            ->assertJsonPath('data.boarding_houses.0.name', 'Alpha Residence');

        // City + max_price filter
        $filteredCity = $this->getJson('/api/map/boarding-houses?city=Tandag+City&max_price=2000');
        $filteredCity->assertOk()
            ->assertJsonCount(1, 'data.boarding_houses')
            ->assertJsonPath('data.boarding_houses.0.name', 'Beta Fully Occupied');
    }

    public function test_geocode_proxy_fetches_caches_and_validates(): void
    {
        Cache::flush();

        Http::fake([
            'https://nominatim.openstreetmap.org/search*' => Http::response([
                [
                    'display_name' => 'Tandag City, Surigao del Sur, Philippines',
                    'lat' => '9.0784',
                    'lon' => '126.1986',
                    'type' => 'city',
                ],
            ], 200),
        ]);

        $first = $this->getJson('/api/geocode/search?q=Tandag+City&countrycodes=ph&limit=5');
        $first->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonCount(1, 'data.results')
            ->assertJsonPath('data.results.0.display_name', 'Tandag City, Surigao del Sur, Philippines')
            ->assertJsonPath('data.results.0.lat', 9.0784)
            ->assertJsonPath('data.results.0.lon', 126.1986);

        // Second identical query hits Laravel Cache — Nominatim only called once!
        $second = $this->getJson('/api/geocode/search?q=tandag+city&countrycodes=ph&limit=5');
        $second->assertOk()
            ->assertJsonCount(1, 'data.results');

        Http::assertSentCount(1);

        // Validation failures
        $this->getJson('/api/geocode/search?q=ab&countrycodes=123!&limit=99')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['q', 'countrycodes', 'limit']);
    }

    public function test_geocode_proxy_handles_provider_errors_cleanly(): void
    {
        Cache::flush();

        Http::fake([
            'https://nominatim.openstreetmap.org/search*' => Http::response('Internal stack trace leak', 500),
        ]);

        $response = $this->getJson('/api/geocode/search?q=San+Miguel+Surigao');

        $response->assertStatus(502)
            ->assertJsonPath('success', false);
        $this->assertStringNotContainsString('Internal stack trace leak', (string) $response->json('message'));
    }

    public function test_geocode_proxy_handles_connection_exception_cleanly(): void
    {
        Cache::flush();

        Http::fake(static function (): never {
            throw new ConnectionException('cURL error 28: internal socket timeout');
        });

        $response = $this->getJson('/api/geocode/search?q=Surigao+del+Sur');

        $response->assertStatus(503)
            ->assertJsonPath('success', false);
        $this->assertStringNotContainsString('cURL error', (string) $response->json('message'));
    }

    public function test_room_photo_endpoint_serves_with_cors_cache_and_rejects_missing_or_traversal(): void
    {
        Storage::fake('public');

        $fakeImage = UploadedFile::fake()->image('room_sample.png', 200, 150);
        Storage::disk('public')->putFileAs('rooms', $fakeImage, 'room_sample.png');
        Storage::disk('public')->put('secret.txt', 'private-secret');

        $ok = $this->get('/api/rooms/photos/room_sample.png', [
            'Origin' => 'http://localhost:8080',
        ]);

        $ok->assertOk();
        $this->assertSame('http://localhost:8080', $ok->headers->get('Access-Control-Allow-Origin'));
        $this->assertStringContainsString('max-age=86400', (string) $ok->headers->get('Cache-Control'));
        $this->assertStringContainsString('public', (string) $ok->headers->get('Cache-Control'));
        $this->assertStringStartsWith('image/', (string) $ok->headers->get('Content-Type'));

        // Missing file returns 404 JSON
        $this->getJson('/api/rooms/photos/nonexistent_photo.png')
            ->assertStatus(404)
            ->assertJsonPath('success', false);

        // Traversal and dotfiles return 404 JSON
        foreach (['..', '.env', '.hidden.png', 'bad..name.png', '..%2Fsecret.txt', '..%5Csecret.txt'] as $unsafe) {
            $this->getJson('/api/rooms/photos/'.$unsafe)
                ->assertStatus(404)
                ->assertJsonPath('success', false);
        }
    }

    public function test_search_deduplicates_rapid_identical_logs_validates_budget_bounds_and_is_throttled(): void
    {
        Cache::flush();

        $bh = BoardingHouse::factory()->create(['city' => 'Tandag City']);
        Room::factory()->create(['bh_id' => $bh->id, 'price' => 2500, 'status' => 'available']);

        // Two identical page-1 searches within 60s from same IP -> ONLY 1 search_logs row!
        $this->getJson('/api/rooms/search?city=Tandag+City&max_budget=3000&wifi=1')->assertOk();
        $this->getJson('/api/rooms/search?city=tandag+city&max_budget=3000&wifi=1')->assertOk();
        $this->assertSame(1, SearchLog::query()->count());

        // Distinct search (different budget) logs a new row
        $this->getJson('/api/rooms/search?city=Tandag+City&max_budget=4000&wifi=1')->assertOk();
        $this->assertSame(2, SearchLog::query()->count());

        // Widened max_budget bounds: accepts 100 and 999999, rejects 99 and 1000000
        $this->getJson('/api/rooms/search?city=Tandag+City&max_budget=100')->assertOk();
        $this->getJson('/api/rooms/search?city=Tandag+City&max_budget=999999')->assertOk();
        $this->getJson('/api/rooms/search?city=Tandag+City&max_budget=99')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['max_budget']);
        $this->getJson('/api/rooms/search?city=Tandag+City&max_budget=1000000')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['max_budget']);

        // Confirm throttle:rooms-search named limiter middleware is attached to /api/rooms/search
        $route = Route::getRoutes()->match(request()->create('/api/rooms/search', 'GET'));
        $this->assertContains('throttle:rooms-search', $route->gatherMiddleware());
    }

    public function test_log_click_rejects_occupied_rooms_deduplicates_and_enforces_budget_cap(): void
    {
        Cache::flush();

        $bh = BoardingHouse::factory()->create(['city' => 'Tandag City']);
        $occupiedRoom = Room::factory()->occupied()->create([
            'bh_id' => $bh->id,
            'price' => 3000,
        ]);
        $availableRoom = Room::factory()->create([
            'bh_id' => $bh->id,
            'price' => 3000,
            'status' => 'available',
        ]);

        // Occupied room click rejected with 422
        $this->postJson("/api/rooms/{$occupiedRoom->id}/click", ['budget' => 3500])
            ->assertStatus(422)
            ->assertJsonPath('success', false)
            ->assertJsonPath('message', 'Cannot log click for an occupied room.');
        $this->assertSame(0, TrainingData::query()->count());

        // Budget > 100000 rejected with 422
        $this->postJson("/api/rooms/{$availableRoom->id}/click", ['budget' => 100001])
            ->assertStatus(422)
            ->assertJsonValidationErrors(['budget']);

        // First click logs normally
        $this->postJson("/api/rooms/{$availableRoom->id}/click", ['budget' => 3500, 'wifi' => true])
            ->assertOk()
            ->assertJsonPath('data.logged', true)
            ->assertJsonPath('data.city', 'Tandag City');
        $this->assertSame(1, TrainingData::query()->count());

        // Duplicate click from same IP within 300s returns 200 with duplicate=true and NO extra DB row
        $this->postJson("/api/rooms/{$availableRoom->id}/click", ['budget' => 3500, 'wifi' => true])
            ->assertOk()
            ->assertJsonPath('success', true)
            ->assertJsonPath('data.logged', false)
            ->assertJsonPath('data.duplicate', true)
            ->assertJsonPath('data.training_triggered', false)
            ->assertJsonPath('data.city', 'Tandag City');
        $this->assertSame(1, TrainingData::query()->count());
    }

    public function test_map_excludes_zero_coords_and_aggregates_available_only_prices_and_amenities(): void
    {
        // Null Island (0, 0) must be excluded
        $bhZero = BoardingHouse::factory()->create([
            'name' => 'Null Island BH',
            'city' => 'Tandag City',
            'latitude' => 0.0,
            'longitude' => 0.0,
        ]);
        Room::factory()->create(['bh_id' => $bhZero->id, 'price' => 1500, 'status' => 'available']);

        $bhMixed = BoardingHouse::factory()->create([
            'name' => 'Mixed Availability BH',
            'city' => 'Tandag City',
            'latitude' => 9.075,
            'longitude' => 126.198,
        ]);
        // Cheap occupied room WITH WiFi & AC
        Room::factory()->occupied()->create([
            'bh_id' => $bhMixed->id,
            'price' => 1800,
            'has_wifi' => true,
            'has_ac' => true,
            'has_bathroom' => false,
            'has_kitchen' => false,
            'has_parking' => false,
        ]);
        // Pricier available room WITHOUT WiFi/AC (only bathroom)
        Room::factory()->create([
            'bh_id' => $bhMixed->id,
            'price' => 4200,
            'status' => 'available',
            'has_wifi' => false,
            'has_ac' => false,
            'has_bathroom' => true,
            'has_kitchen' => false,
            'has_parking' => false,
        ]);

        // status=all: excludes Null Island, sees full price range 1800..4200 and has_wifi=true
        $all = $this->getJson('/api/map/boarding-houses?status=all');
        $all->assertOk()
            ->assertJsonCount(1, 'data.boarding_houses')
            ->assertJsonPath('data.boarding_houses.0.name', 'Mixed Availability BH')
            ->assertJsonPath('data.boarding_houses.0.min_price', 1800)
            ->assertJsonPath('data.boarding_houses.0.max_price', 4200)
            ->assertJsonPath('data.boarding_houses.0.has_wifi', true)
            ->assertJsonPath('data.boarding_houses.0.has_ac', true)
            ->assertJsonPath('data.boarding_houses.0.has_bathroom', true);

        // status=available: computes min/max price and has_* strictly over available rooms!
        $avail = $this->getJson('/api/map/boarding-houses?status=available');
        $avail->assertOk()
            ->assertJsonCount(1, 'data.boarding_houses')
            ->assertJsonPath('data.boarding_houses.0.total_rooms', 2)
            ->assertJsonPath('data.boarding_houses.0.available_rooms', 1)
            ->assertJsonPath('data.boarding_houses.0.min_price', 4200)
            ->assertJsonPath('data.boarding_houses.0.max_price', 4200)
            ->assertJsonPath('data.boarding_houses.0.has_wifi', false)
            ->assertJsonPath('data.boarding_houses.0.has_ac', false)
            ->assertJsonPath('data.boarding_houses.0.has_bathroom', true);
    }

    public function test_geocode_hardening_rate_limit_whitespace_collapse_countrycodes_and_short_empty_cache(): void
    {
        Cache::flush();

        // Tightened countrycodes validation
        $this->getJson('/api/geocode/search?q=Tandag+City&countrycodes=,,')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['countrycodes']);
        $this->getJson('/api/geocode/search?q=Tandag+City&countrycodes=ph,us,gb,jp,ca,au')
            ->assertStatus(422)
            ->assertJsonValidationErrors(['countrycodes']);

        Http::fake([
            'https://nominatim.openstreetmap.org/search*' => Http::response([], 200),
        ]);

        $now = Carbon::now();
        Carbon::setTestNow($now);

        try {
            // Empty result cached for 300s (not 86400s), and whitespace collapses to same cache key
            $this->getJson('/api/geocode/search?q=Nowhere+Place+XYZ&countrycodes=ph,us')
                ->assertOk()
                ->assertJsonPath('data.results', []);

            // Repeated with extra whitespace hits cache (no 429 and no extra outbound call)
            $this->getJson('/api/geocode/search?q=Nowhere++++Place+++XYZ&countrycodes=ph,us')
                ->assertOk()
                ->assertJsonPath('data.results', []);
            Http::assertSentCount(1);

            // Second distinct uncached query within 1 second hits outbound 1 req/sec global RateLimiter -> 429
            $rateLimited = $this->getJson('/api/geocode/search?q=Another+Distinct+Place');
            $rateLimited->assertStatus(429)
                ->assertJsonPath('success', false);
            $this->assertNotNull($rateLimited->headers->get('Retry-After'));

            // After 301 seconds (> 300s empty cache TTL), empty cache expires and fetches fresh
            Carbon::setTestNow($now->copy()->addSeconds(301));
            $this->getJson('/api/geocode/search?q=Nowhere+Place+XYZ&countrycodes=ph,us')
                ->assertOk();
            Http::assertSentCount(2);
        } finally {
            Carbon::setTestNow();
        }
    }

    public function test_cities_endpoint_merges_mixed_case_city_names(): void
    {
        $bh1 = BoardingHouse::factory()->create(['city' => 'Tandag City']);
        $bh2 = BoardingHouse::factory()->create(['city' => 'tandag city']);
        Room::factory()->create(['bh_id' => $bh1->id, 'status' => 'available']);
        Room::factory()->create(['bh_id' => $bh2->id, 'status' => 'available']);

        $this->getJson('/api/cities')
            ->assertOk()
            ->assertJsonCount(1, 'data.cities')
            ->assertJsonPath('data.city_stats.0.boarding_house_count', 2)
            ->assertJsonPath('data.city_stats.0.available_room_count', 2);
    }
}
