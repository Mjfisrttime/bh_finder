<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\BoardingHouseRequest;
use App\Models\BoardingHouse;
use App\Models\User;
use App\Services\AI\RoomTierClassifierService;
use App\Services\RoomPhotoService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class OwnerBoardingHouseController extends Controller
{
    public function __construct(
        private readonly RoomPhotoService $photoService,
        private readonly RoomTierClassifierService $classifier,
    ) {}

    public function index(Request $request): JsonResponse
    {
        /** @var User $user */
        $user = $request->user();

        $query = $user->boardingHouses()
            ->withCount(['rooms', 'availableRooms'])
            ->orderByDesc('id');

        $search = trim((string) $request->query('search', ''));
        if ($search !== '') {
            $like = '%'.strtolower($search).'%';
            $query->where(static function ($q) use ($like): void {
                $q->whereRaw('LOWER(name) LIKE ?', [$like])
                    ->orWhereRaw('LOWER(address) LIKE ?', [$like])
                    ->orWhereRaw('LOWER(city) LIKE ?', [$like])
                    ->orWhereRaw('LOWER(COALESCE(barangay, \'\')) LIKE ?', [$like]);
            });
        }

        $city = trim((string) $request->query('city', ''));
        if ($city !== '' && strtolower($city) !== 'all') {
            $query->whereRaw('LOWER(city) = ?', [strtolower($city)]);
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
        /** @var User $user */
        $user = $request->user();
        $validated = $request->validated();

        $boardingHouse = BoardingHouse::query()->create([
            'owner_id' => $user->id,
            'name' => $validated['name'],
            'address' => $validated['address'],
            'city' => $validated['city'],
            'barangay' => $validated['barangay'] ?? null,
            'contact_number' => $validated['contact_number'],
            'description' => $validated['description'] ?? null,
            'latitude' => (float) $validated['latitude'],
            'longitude' => (float) $validated['longitude'],
        ]);

        $boardingHouse->loadCount(['rooms', 'availableRooms']);

        return ApiResponse::created([
            'boarding_house' => ApiResponse::boardingHouse($boardingHouse),
        ], 'Boarding house created successfully.');
    }

    public function show(BoardingHouse $boardingHouse): JsonResponse
    {
        $this->authorize('view', $boardingHouse);

        $boardingHouse->load([
            'rooms' => static fn ($q) => $q->with('tierClassification')->orderBy('room_number'),
        ])->loadCount(['rooms', 'availableRooms']);

        return ApiResponse::success([
            'boarding_house' => ApiResponse::boardingHouse($boardingHouse, includeRooms: true),
        ], 'Boarding house retrieved successfully.');
    }

    public function update(BoardingHouseRequest $request, BoardingHouse $boardingHouse): JsonResponse
    {
        $this->authorize('update', $boardingHouse);

        $validated = $request->validated();
        $previousCity = (string) $boardingHouse->city;

        DB::transaction(function () use ($boardingHouse, $validated, $previousCity): void {
            $boardingHouse->update([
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

        $boardingHouse->loadCount(['rooms', 'availableRooms']);

        return ApiResponse::success([
            'boarding_house' => ApiResponse::boardingHouse($boardingHouse),
        ], 'Boarding house updated successfully.');
    }

    public function destroy(BoardingHouse $boardingHouse): JsonResponse
    {
        $this->authorize('delete', $boardingHouse);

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
