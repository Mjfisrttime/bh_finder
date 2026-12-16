<?php

declare(strict_types=1);

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Http\Requests\Public\MapBoardingHousesRequest;
use App\Models\BoardingHouse;
use App\Models\Room;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Support\Facades\DB;

class MapController extends Controller
{
    private const DEFAULT_LAT = 9.0658;

    private const DEFAULT_LNG = 126.1979;

    /** @var list<string> */
    private const FALLBACK_CITIES = ['San Miguel', 'Tandag City', 'Other'];

    /** @var array<string, string> */
    private const AMENITY_COLUMNS = [
        'wifi' => 'has_wifi',
        'ac' => 'has_ac',
        'bathroom' => 'has_bathroom',
        'kitchen' => 'has_kitchen',
        'parking' => 'has_parking',
    ];

    public function boardingHouses(MapBoardingHousesRequest $request): JsonResponse
    {
        $validated = $request->validated();

        $city = isset($validated['city']) && trim((string) $validated['city']) !== ''
            ? trim((string) $validated['city'])
            : null;
        $maxPrice = isset($validated['max_price']) && $validated['max_price'] !== null
            ? (float) $validated['max_price']
            : null;
        $status = strtolower((string) ($validated['status'] ?? 'all'));
        $onlyAvailable = $status === 'available';

        $minPriceExpr = $onlyAvailable
            ? "COALESCE(MIN(CASE WHEN rooms.status = 'available' THEN rooms.price END), 0) as min_price"
            : 'COALESCE(MIN(rooms.price), 0) as min_price';
        $maxPriceExpr = $onlyAvailable
            ? "COALESCE(MAX(CASE WHEN rooms.status = 'available' THEN rooms.price END), 0) as max_price"
            : 'COALESCE(MAX(rooms.price), 0) as max_price';
        $amenityExpr = static fn (string $column): string => $onlyAvailable
            ? "MAX(CASE WHEN rooms.status = 'available' AND rooms.{$column} = 1 THEN 1 ELSE 0 END) as {$column}"
            : "MAX(CASE WHEN rooms.{$column} = 1 THEN 1 ELSE 0 END) as {$column}";

        $query = DB::table('boarding_houses')
            ->leftJoin('rooms', 'rooms.bh_id', '=', 'boarding_houses.id')
            ->select([
                'boarding_houses.id',
                'boarding_houses.name',
                'boarding_houses.address',
                'boarding_houses.city',
                'boarding_houses.barangay',
                'boarding_houses.contact_number',
                'boarding_houses.latitude',
                'boarding_houses.longitude',
            ])
            ->selectRaw('COUNT(rooms.id) as total_rooms')
            ->selectRaw("SUM(CASE WHEN rooms.status = 'available' THEN 1 ELSE 0 END) as available_rooms")
            ->selectRaw($minPriceExpr)
            ->selectRaw($maxPriceExpr)
            ->selectRaw($amenityExpr('has_wifi'))
            ->selectRaw($amenityExpr('has_ac'))
            ->selectRaw($amenityExpr('has_bathroom'))
            ->selectRaw($amenityExpr('has_kitchen'))
            ->selectRaw($amenityExpr('has_parking'))
            ->whereNotNull('boarding_houses.latitude')
            ->whereNotNull('boarding_houses.longitude')
            ->where(static function ($coordQuery): void {
                $coordQuery->where('boarding_houses.latitude', '!=', 0)
                    ->orWhere('boarding_houses.longitude', '!=', 0);
            })
            ->groupBy([
                'boarding_houses.id',
                'boarding_houses.name',
                'boarding_houses.address',
                'boarding_houses.city',
                'boarding_houses.barangay',
                'boarding_houses.contact_number',
                'boarding_houses.latitude',
                'boarding_houses.longitude',
            ])
            ->orderBy('boarding_houses.name');

        if ($city !== null) {
            $query->whereRaw('LOWER(boarding_houses.city) = ?', [strtolower($city)]);
        }

        $roomConditions = ['rooms.id IS NOT NULL'];
        $roomBindings = [];

        if ($status === 'available') {
            $roomConditions[] = "rooms.status = 'available'";
        }

        if ($maxPrice !== null) {
            $roomConditions[] = 'rooms.price <= ?';
            $roomBindings[] = $maxPrice;
        }

        foreach (self::AMENITY_COLUMNS as $param => $column) {
            if (filter_var($validated[$param] ?? false, FILTER_VALIDATE_BOOLEAN)) {
                $roomConditions[] = "rooms.{$column} = 1";
            }
        }

        if (count($roomConditions) > 1) {
            $conditionSql = implode(' AND ', $roomConditions);
            $query->havingRaw("SUM(CASE WHEN {$conditionSql} THEN 1 ELSE 0 END) > 0", $roomBindings);
        }

        $rows = $query->get();

        $boardingHouses = $rows->map(static fn (object $row): array => [
            'id' => (int) $row->id,
            'name' => (string) $row->name,
            'address' => (string) $row->address,
            'city' => (string) $row->city,
            'barangay' => $row->barangay !== null ? (string) $row->barangay : null,
            'contact_number' => $row->contact_number !== null ? (string) $row->contact_number : null,
            'latitude' => (float) $row->latitude,
            'longitude' => (float) $row->longitude,
            'total_rooms' => (int) $row->total_rooms,
            'available_rooms' => (int) $row->available_rooms,
            'min_price' => (float) $row->min_price,
            'max_price' => (float) $row->max_price,
            'has_wifi' => (bool) ((int) $row->has_wifi),
            'has_ac' => (bool) ((int) $row->has_ac),
            'has_bathroom' => (bool) ((int) $row->has_bathroom),
            'has_kitchen' => (bool) ((int) $row->has_kitchen),
            'has_parking' => (bool) ((int) $row->has_parking),
        ])->values()->all();

        $cities = BoardingHouse::query()
            ->select('city')
            ->whereNotNull('city')
            ->where('city', '!=', '')
            ->distinct()
            ->orderBy('city')
            ->pluck('city')
            ->map(static fn ($c): string => trim((string) $c))
            ->filter(static fn (string $c): bool => $c !== '')
            ->unique(static fn (string $c): string => mb_strtolower($c))
            ->sort(static fn (string $a, string $b): int => strcasecmp($a, $b))
            ->values()
            ->all();

        if ($cities === []) {
            $cities = self::FALLBACK_CITIES;
        }

        $boundsRow = Room::query()
            ->selectRaw('MIN(price) as min_price, MAX(price) as max_price')
            ->first();

        $priceBounds = [
            'min' => $boundsRow?->min_price !== null ? (float) $boundsRow->min_price : 0.0,
            'max' => $boundsRow?->max_price !== null ? (float) $boundsRow->max_price : 10000.0,
        ];

        $defaultCenter = [
            'lat' => self::DEFAULT_LAT,
            'lng' => self::DEFAULT_LNG,
        ];

        if ($boardingHouses !== []) {
            $latSum = 0.0;
            $lngSum = 0.0;
            foreach ($boardingHouses as $bh) {
                $latSum += $bh['latitude'];
                $lngSum += $bh['longitude'];
            }
            $count = count($boardingHouses);
            $defaultCenter = [
                'lat' => round($latSum / $count, 6),
                'lng' => round($lngSum / $count, 6),
            ];
        }

        return ApiResponse::success([
            'boarding_houses' => $boardingHouses,
            'cities' => $cities,
            'price_bounds' => $priceBounds,
            'default_center' => $defaultCenter,
        ], 'Map boarding houses retrieved successfully.');
    }
}
