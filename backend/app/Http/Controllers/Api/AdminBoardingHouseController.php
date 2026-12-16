<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\BoardingHouseRequest;
use App\Models\BoardingHouse;
use App\Services\AI\RoomTierClassifierService;
use App\Services\RoomPhotoService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class AdminBoardingHouseController extends Controller
{
    public function __construct(
        private readonly RoomPhotoService $photoService,
        private readonly RoomTierClassifierService $classifier,
    ) {}

    public function index(Request $request): JsonResponse
    {
        $query = BoardingHouse::query()
            ->with('owner:id,email,full_name,phone')
            ->withCount(['rooms', 'availableRooms'])
            ->orderByDesc('id');

        $search = trim((string) $request->query('search', ''));
        if ($search !== '') {
            $like = '%'.strtolower($search).'%';
            $query->where(static function ($q) use ($like): void {
                $q->whereRaw('LOWER(name) LIKE ?', [$like])
                    ->orWhereRaw('LOWER(address) LIKE ?', [$like])
                    ->orWhereRaw('LOWER(city) LIKE ?', [$like])
                    ->orWhereRaw('LOWER(COALESCE(barangay, \'\')) LIKE ?', [$like])
                    ->orWhereHas('owner', static function ($ownerQuery) use ($like): void {
                        $ownerQuery->whereRaw('LOWER(full_name) LIKE ?', [$like])
                            ->orWhereRaw('LOWER(email) LIKE ?', [$like]);
                    });
            });
        }

        $city = trim((string) $request->query('city', ''));
        if ($city !== '' && strtolower($city) !== 'all') {
            $query->whereRaw('LOWER(city) = ?', [strtolower($city)]);
        }

        $ownerId = $request->query('owner_id');
        if (is_numeric($ownerId) && (int) $ownerId > 0) {
            $query->where('owner_id', (int) $ownerId);
        }

        $boardingHouses = $query->get()
            ->map(static fn (BoardingHouse $bh): array => ApiResponse::boardingHouse($bh))
            ->values()
            ->all();

        return ApiResponse::success([
            'boarding_houses' => $boardingHouses,
        ], 'Boarding houses retrieved successfully.');
    }

    public function store(BoardingHouseRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $boardingHouse = BoardingHouse::query()->create([
            'owner_id' => (int) $validated['owner_id'],
            'name' => $validated['name'],
            'address' => $validated['address'],
            'city' => $validated['city'],
            'barangay' => $validated['barangay'] ?? null,
            'contact_number' => $validated['contact_number'],
            'description' => $validated['description'] ?? null,
            'latitude' => (float) $validated['latitude'],
            'longitude' => (float) $validated['longitude'],
        ]);

        $boardingHouse->load('owner:id,email,full_name,phone')
            ->loadCount(['rooms', 'availableRooms']);

        return ApiResponse::created([
            'boarding_house' => ApiResponse::boardingHouse($boardingHouse),
        ], 'Boarding house created successfully.');
    }

    public function show(BoardingHouse $boardingHouse): JsonResponse
    {
        $boardingHouse->load([
            'owner:id,email,full_name,phone',
            'rooms' => static fn ($q) => $q->with('tierClassification')->orderBy('room_number'),
        ])->loadCount(['rooms', 'availableRooms']);

        return ApiResponse::success([
            'boarding_house' => ApiResponse::boardingHouse($boardingHouse, includeRooms: true),
        ], 'Boarding house retrieved successfully.');
    }

    public function update(BoardingHouseRequest $request, BoardingHouse $boardingHouse): JsonResponse
    {
        $validated = $request->validated();
        $previousCity = (string) $boardingHouse->city;

        DB::transaction(function () use ($boardingHouse, $validated, $previousCity): void {
            $boardingHouse->update([
                'owner_id' => (int) $validated['owner_id'],
                'name' => $validated['name'],
                'address' => $validated['address'],
                'city' => $validated['city'],
                'barangay' => $validated['barangay'] ?? null,
                'contact_number' => $validated['contact_number'],
                'description' => $validated['description'] ?? null,
                'latitude' => (float) $validated['latitude'],
                'longitude' => (float) $validated['longitude'],
            ]);

            if (strcasecmp($previousCity, (string) $boardingHouse->city) !== 0) {
                $boardingHouse->load('rooms');
                foreach ($boardingHouse->rooms as $room) {
                    $room->setRelation('boardingHouse', $boardingHouse);
                    $this->classifier->classifyAndSave($room);
                }
            }
        });

        $boardingHouse->load('owner:id,email,full_name,phone')
            ->loadCount(['rooms', 'availableRooms']);

        return ApiResponse::success([
            'boarding_house' => ApiResponse::boardingHouse($boardingHouse),
        ], 'Boarding house updated successfully.');
    }

    public function destroy(BoardingHouse $boardingHouse): JsonResponse
    {
        $boardingHouse->load('rooms');

        DB::transaction(static function () use ($boardingHouse): void {
            $boardingHouse->delete();
        });

        $this->photoService->deleteForBoardingHouse($boardingHouse);

        return ApiResponse::success([
            'deleted' => true,
        ], 'Boarding house deleted successfully.');
    }
}
