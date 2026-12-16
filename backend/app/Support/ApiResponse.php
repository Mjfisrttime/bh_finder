<?php

declare(strict_types=1);

namespace App\Support;

use App\Models\BoardingHouse;
use App\Models\Room;
use App\Models\RoomTierClassification;
use App\Models\User;
use Illuminate\Http\JsonResponse;

final class ApiResponse
{
    /**
     * Build a standardized success JSON envelope.
     *
     * @param  array<string, mixed>|null  $meta
     */
    public static function success(
        mixed $data = null,
        string $message = 'OK',
        int $status = 200,
        ?array $meta = null,
    ): JsonResponse {
        $payload = [
            'success' => true,
            'message' => $message,
            'data' => $data,
        ];

        if ($meta !== null) {
            $payload['meta'] = $meta;
        }

        return response()->json($payload, $status);
    }

    /**
     * Build a standardized 201 Created JSON envelope.
     */
    public static function created(mixed $data = null, string $message = 'Created.'): JsonResponse
    {
        return self::success($data, $message, 201);
    }

    /**
     * Build a standardized error JSON envelope.
     *
     * @param  array<string, list<string>>|null  $errors
     */
    public static function error(
        string $message,
        int $status = 400,
        ?array $errors = null,
    ): JsonResponse {
        $payload = [
            'success' => false,
            'message' => $message,
        ];

        if ($errors !== null) {
            $payload['errors'] = $errors;
        }

        return response()->json($payload, $status);
    }

    /**
     * Serialize a User model to the standard User DTO.
     *
     * @return array<string, mixed>
     */
    public static function user(User $user): array
    {
        return [
            'id' => (int) $user->id,
            'email' => (string) $user->email,
            'full_name' => (string) $user->full_name,
            'phone' => $user->phone,
            'role' => (string) $user->role,
            'created_at' => $user->created_at?->toIso8601String(),
        ];
    }

    /**
     * Serialize a BoardingHouse model for Owner & Admin portals.
     *
     * @return array<string, mixed>
     */
    public static function boardingHouse(BoardingHouse $bh, bool $includeRooms = false): array
    {
        $payload = [
            'id' => (int) $bh->id,
            'owner_id' => (int) $bh->owner_id,
            'name' => (string) $bh->name,
            'address' => (string) $bh->address,
            'city' => (string) $bh->city,
            'barangay' => $bh->barangay,
            'description' => $bh->description,
            'contact_number' => $bh->contact_number,
            'latitude' => $bh->latitude !== null ? (float) $bh->latitude : null,
            'longitude' => $bh->longitude !== null ? (float) $bh->longitude : null,
            'created_at' => $bh->created_at?->toIso8601String(),
            'updated_at' => $bh->updated_at?->toIso8601String(),
        ];

        if ($bh->relationLoaded('owner') && $bh->owner !== null) {
            $payload['owner'] = [
                'id' => (int) $bh->owner->id,
                'email' => (string) $bh->owner->email,
                'full_name' => (string) $bh->owner->full_name,
                'phone' => $bh->owner->phone,
            ];
            $payload['owner_name'] = (string) $bh->owner->full_name;
            $payload['owner_email'] = (string) $bh->owner->email;
        }

        if ($bh->getAttribute('rooms_count') !== null) {
            $payload['rooms_count'] = (int) $bh->getAttribute('rooms_count');
        } elseif ($bh->relationLoaded('rooms')) {
            $payload['rooms_count'] = $bh->rooms->count();
        }

        if ($bh->getAttribute('available_rooms_count') !== null) {
            $payload['available_rooms_count'] = (int) $bh->getAttribute('available_rooms_count');
        } elseif ($bh->relationLoaded('rooms')) {
            $payload['available_rooms_count'] = $bh->rooms->where('status', 'available')->count();
        }

        if ($includeRooms && $bh->relationLoaded('rooms')) {
            $payload['rooms'] = $bh->rooms
                ->map(static fn (Room $room): array => self::room($room, $bh))
                ->values()
                ->all();
        }

        return $payload;
    }

    /**
     * Serialize a Room model for Owner & Admin portals.
     *
     * @return array<string, mixed>
     */
    public static function room(Room $room, ?BoardingHouse $bhOverride = null): array
    {
        $bh = $bhOverride ?? ($room->relationLoaded('boardingHouse') ? $room->boardingHouse : null);
        $tierRow = $room->relationLoaded('tierClassification') ? $room->tierClassification : null;
        $tier = $tierRow?->assigned_tier;
        $tierLabel = $tier !== null ? RoomTierClassification::labelForTier($tier) : null;

        return [
            'id' => (int) $room->id,
            'bh_id' => (int) $room->bh_id,
            'bh_name' => $bh?->name,
            'bh_city' => $bh?->city,
            'room_number' => (string) $room->room_number,
            'price' => (float) $room->price,
            'capacity' => (int) $room->capacity,
            'status' => (string) $room->status,
            'has_wifi' => (bool) $room->has_wifi,
            'has_ac' => (bool) $room->has_ac,
            'has_bathroom' => (bool) $room->has_bathroom,
            'has_kitchen' => (bool) $room->has_kitchen,
            'has_parking' => (bool) $room->has_parking,
            'description' => $room->description,
            'photo_filename' => $room->photo_filename,
            'photo_url' => $room->photo_url,
            'tier' => $tier,
            'tier_label' => $tierLabel,
            'quality_score' => $tierRow !== null ? round((float) $tierRow->quality_score, 2) : null,
            'amenity_count' => $tierRow !== null ? (int) $tierRow->amenity_count : $room->amenityCount(),
            'tier_classification' => $tierRow !== null ? [
                'room_id' => (int) $tierRow->room_id,
                'city' => (string) $tierRow->city,
                'amenity_count' => (int) $tierRow->amenity_count,
                'quality_score' => round((float) $tierRow->quality_score, 2),
                'assigned_tier' => (string) $tierRow->assigned_tier,
                'tier_label' => $tierLabel,
                'classified_at' => $tierRow->classified_at?->toIso8601String(),
            ] : null,
            'created_at' => $room->created_at?->toIso8601String(),
            'updated_at' => $room->updated_at?->toIso8601String(),
        ];
    }

    /**
     * Serialize an AI-scored Room model into RoomSearchDTO.
     *
     * @return array<string, mixed>
     */
    public static function roomSearch(Room $room): array
    {
        $bh = $room->boardingHouse;

        return [
            'id' => (int) $room->id,
            'bh_id' => (int) $room->bh_id,
            'bh_name' => (string) ($bh?->name ?? ''),
            'address' => (string) ($bh?->address ?? ''),
            'city' => (string) ($bh?->city ?? ''),
            'barangay' => $bh?->barangay,
            'bh_contact' => $bh?->contact_number,
            'latitude' => $bh?->latitude !== null ? (float) $bh->latitude : null,
            'longitude' => $bh?->longitude !== null ? (float) $bh->longitude : null,
            'room_number' => (string) $room->room_number,
            'price' => (float) $room->price,
            'capacity' => (int) $room->capacity,
            'status' => (string) $room->status,
            'has_wifi' => (bool) $room->has_wifi,
            'has_ac' => (bool) $room->has_ac,
            'has_bathroom' => (bool) $room->has_bathroom,
            'has_kitchen' => (bool) $room->has_kitchen,
            'has_parking' => (bool) $room->has_parking,
            'description' => $room->description,
            'photo_filename' => $room->photo_filename,
            'photo_url' => $room->photo_url,
            'tier' => (string) $room->getAttribute('tier'),
            'tier_label' => (string) $room->getAttribute('tier_label'),
            'quality_score' => (float) $room->getAttribute('quality_score'),
            'amenity_count' => (int) $room->getAttribute('amenity_count'),
            'match_score' => (int) $room->getAttribute('match_score'),
            'badge_level' => (string) $room->getAttribute('badge_level'),
            'score_breakdown' => $room->getAttribute('score_breakdown'),
        ];
    }

    /**
     * Format a loaded LinearRegressionModelService array with both flat w_* keys
     * (expected by Flutter's TierModelWeights) and nested weights map.
     *
     * @param  array<string, mixed>  $model
     * @return array<string, mixed>
     */
    public static function modelWeights(array $model): array
    {
        $weights = is_array($model['weights'] ?? null) ? $model['weights'] : [];
        $tier = $model['tier'] ?? null;
        $canPredict = (bool) ($model['can_predict'] ?? false);

        return [
            'city' => (string) ($model['city'] ?? ''),
            'tier' => $tier,
            'tier_label' => $tier === null ? 'LEGACY' : RoomTierClassification::labelForTier((string) $tier),
            'w_budget' => (float) ($weights['budget'] ?? 0.0),
            'w_wifi' => (float) ($weights['wifi'] ?? 0.0),
            'w_ac' => (float) ($weights['ac'] ?? 0.0),
            'w_bathroom' => (float) ($weights['bathroom'] ?? 0.0),
            'w_kitchen' => (float) ($weights['kitchen'] ?? 0.0),
            'w_parking' => (float) ($weights['parking'] ?? 0.0),
            'weights' => [
                'budget' => (float) ($weights['budget'] ?? 0.0),
                'wifi' => (float) ($weights['wifi'] ?? 0.0),
                'ac' => (float) ($weights['ac'] ?? 0.0),
                'bathroom' => (float) ($weights['bathroom'] ?? 0.0),
                'kitchen' => (float) ($weights['kitchen'] ?? 0.0),
                'parking' => (float) ($weights['parking'] ?? 0.0),
            ],
            'bias' => (float) ($model['bias'] ?? 0.0),
            'training_samples' => (int) ($model['training_samples'] ?? 0),
            'final_error' => (float) ($model['final_error'] ?? 0.0),
            'last_trained' => $model['last_trained'] ?? null,
            'model_version' => $model['model_version'] ?? null,
            'can_predict' => $canPredict,
            'is_trained' => $canPredict,
            'min_samples' => (int) ($model['min_samples'] ?? 0),
        ];
    }
}
