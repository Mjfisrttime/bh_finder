<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\RoomRequest;
use App\Models\BoardingHouse;
use App\Models\Room;
use App\Services\AI\RoomTierClassifierService;
use App\Services\RoomPhotoService;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Throwable;

class AdminRoomController extends Controller
{
    public function __construct(
        private readonly RoomPhotoService $photoService,
        private readonly RoomTierClassifierService $classifier,
    ) {}

    public function indexAll(Request $request): JsonResponse
    {
        $query = Room::query()
            ->with(['boardingHouse', 'tierClassification'])
            ->orderByDesc('id');

        $bhId = $request->query('bh_id');
        if (is_numeric($bhId) && (int) $bhId > 0) {
            $query->where('bh_id', (int) $bhId);
        }

        $city = trim((string) $request->query('city', ''));
        if ($city !== '' && strtolower($city) !== 'all') {
            $query->whereHas('boardingHouse', static function ($bhQuery) use ($city): void {
                $bhQuery->whereRaw('LOWER(city) = ?', [strtolower($city)]);
            });
        }

        $status = strtolower(trim((string) $request->query('status', '')));
        if (in_array($status, ['available', 'occupied'], true)) {
            $query->where('status', $status);
        }

        $search = trim((string) $request->query('search', ''));
        if ($search !== '') {
            $like = '%'.strtolower($search).'%';
            $query->where(static function ($q) use ($like): void {
                $q->whereRaw('LOWER(room_number) LIKE ?', [$like])
                    ->orWhereRaw('LOWER(COALESCE(description, \'\')) LIKE ?', [$like])
                    ->orWhereHas('boardingHouse', static function ($bhQuery) use ($like): void {
                        $bhQuery->whereRaw('LOWER(name) LIKE ?', [$like])
                            ->orWhereRaw('LOWER(city) LIKE ?', [$like]);
                    });
            });
        }

        $rooms = $query->get()
            ->map(static fn (Room $room): array => ApiResponse::room($room))
            ->values()
            ->all();

        return ApiResponse::success([
            'rooms' => $rooms,
        ], 'Rooms retrieved successfully.');
    }

    public function indexByBoardingHouse(BoardingHouse $boardingHouse): JsonResponse
    {
        $boardingHouse->load([
            'owner:id,email,full_name,phone',
            'rooms' => static fn ($q) => $q->with('tierClassification')->orderBy('room_number'),
        ])->loadCount(['rooms', 'availableRooms']);

        $rooms = $boardingHouse->rooms
            ->map(static fn (Room $room): array => ApiResponse::room($room, $boardingHouse))
            ->values()
            ->all();

        return ApiResponse::success([
            'boarding_house' => ApiResponse::boardingHouse($boardingHouse),
            'rooms' => $rooms,
        ], 'Boarding house rooms retrieved successfully.');
    }

    public function store(RoomRequest $request, BoardingHouse $boardingHouse): JsonResponse
    {
        $validated = $request->validated();
        $photoFilename = $request->hasFile('photo')
            ? $this->photoService->store($request->file('photo'))
            : null;

        try {
            /** @var Room $room */
            $room = DB::transaction(function () use ($boardingHouse, $validated, $photoFilename): Room {
                $room = $boardingHouse->rooms()->create([
                    'room_number' => $validated['room_number'],
                    'price' => (float) $validated['price'],
                    'capacity' => (int) $validated['capacity'],
                    'status' => $validated['status'],
                    'has_wifi' => filter_var($validated['has_wifi'] ?? false, FILTER_VALIDATE_BOOLEAN),
                    'has_ac' => filter_var($validated['has_ac'] ?? false, FILTER_VALIDATE_BOOLEAN),
                    'has_bathroom' => filter_var($validated['has_bathroom'] ?? false, FILTER_VALIDATE_BOOLEAN),
                    'has_kitchen' => filter_var($validated['has_kitchen'] ?? false, FILTER_VALIDATE_BOOLEAN),
                    'has_parking' => filter_var($validated['has_parking'] ?? false, FILTER_VALIDATE_BOOLEAN),
                    'description' => $validated['description'] ?? null,
                    'photo_filename' => $photoFilename,
                ]);

                $room->setRelation('boardingHouse', $boardingHouse);
                $this->classifier->classifyAndSave($room);

                return $room;
            });

            $room->load('tierClassification');
        } catch (Throwable $e) {
            if ($photoFilename !== null) {
                $this->photoService->delete($photoFilename);
            }

            throw $e;
        }

        return ApiResponse::created([
            'room' => ApiResponse::room($room, $boardingHouse),
        ], 'Room created successfully.');
    }

    public function show(Room $room): JsonResponse
    {
        $room->load(['boardingHouse', 'tierClassification']);

        return ApiResponse::success([
            'room' => ApiResponse::room($room),
        ], 'Room retrieved successfully.');
    }

    public function update(RoomRequest $request, Room $room): JsonResponse
    {
        $validated = $request->validated();
        $oldPhoto = $room->photo_filename;
        $removePhoto = filter_var($validated['remove_photo'] ?? false, FILTER_VALIDATE_BOOLEAN);
        $newPhoto = $request->hasFile('photo')
            ? $this->photoService->store($request->file('photo'))
            : null;

        try {
            $updateData = [
                'room_number' => $validated['room_number'],
                'price' => (float) $validated['price'],
                'capacity' => (int) $validated['capacity'],
                'status' => $validated['status'],
                'has_wifi' => filter_var($validated['has_wifi'] ?? false, FILTER_VALIDATE_BOOLEAN),
                'has_ac' => filter_var($validated['has_ac'] ?? false, FILTER_VALIDATE_BOOLEAN),
                'has_bathroom' => filter_var($validated['has_bathroom'] ?? false, FILTER_VALIDATE_BOOLEAN),
                'has_kitchen' => filter_var($validated['has_kitchen'] ?? false, FILTER_VALIDATE_BOOLEAN),
                'has_parking' => filter_var($validated['has_parking'] ?? false, FILTER_VALIDATE_BOOLEAN),
                'description' => $validated['description'] ?? null,
            ];

            if ($newPhoto !== null) {
                $updateData['photo_filename'] = $newPhoto;
            } elseif ($removePhoto) {
                $updateData['photo_filename'] = null;
            }

            DB::transaction(function () use ($room, $updateData): void {
                $room->update($updateData);

                // Force re-classification whenever room attributes change.
                $room->load('boardingHouse');
                $this->classifier->classifyAndSave($room);
            });

            $room->load('tierClassification');
        } catch (Throwable $e) {
            if ($newPhoto !== null) {
                $this->photoService->delete($newPhoto);
            }

            throw $e;
        }

        if ($newPhoto !== null && $oldPhoto !== null && $oldPhoto !== $newPhoto) {
            $this->photoService->delete($oldPhoto);
        } elseif ($removePhoto && $oldPhoto !== null) {
            $this->photoService->delete($oldPhoto);
        }

        return ApiResponse::success([
            'room' => ApiResponse::room($room),
        ], 'Room updated successfully.');
    }

    public function destroy(Room $room): JsonResponse
    {
        $photoFilename = $room->photo_filename;

        DB::transaction(static function () use ($room): void {
            $room->delete();
        });

        $this->photoService->delete($photoFilename);

        return ApiResponse::success([
            'deleted' => true,
        ], 'Room deleted successfully.');
    }
}
