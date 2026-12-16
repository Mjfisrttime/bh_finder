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
use Illuminate\Support\Facades\DB;
use Throwable;

class OwnerRoomController extends Controller
{
    public function __construct(
        private readonly RoomPhotoService $photoService,
        private readonly RoomTierClassifierService $classifier,
    ) {}

    public function index(BoardingHouse $boardingHouse): JsonResponse
    {
        $this->authorize('manageRooms', $boardingHouse);

        $boardingHouse->load([
            'rooms' => static fn ($q) => $q->with('tierClassification')->orderBy('room_number'),
        ])->loadCount(['rooms', 'availableRooms']);

        $rooms = $boardingHouse->rooms
            ->map(static fn (Room $room): array => ApiResponse::room($room, $boardingHouse))
            ->values()
            ->all();

        return ApiResponse::success([
            'boarding_house' => ApiResponse::boardingHouse($boardingHouse),
            'rooms' => $rooms,
        ], 'Rooms retrieved successfully.');
    }

    public function store(RoomRequest $request, BoardingHouse $boardingHouse): JsonResponse
    {
        $this->authorize('create', [Room::class, $boardingHouse]);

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
        $this->authorize('view', $room);

        $room->load(['boardingHouse', 'tierClassification']);

        return ApiResponse::success([
            'room' => ApiResponse::room($room),
        ], 'Room retrieved successfully.');
    }

    public function update(RoomRequest $request, Room $room): JsonResponse
    {
        $this->authorize('update', $room);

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
        $this->authorize('delete', $room);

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
