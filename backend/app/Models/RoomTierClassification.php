<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class RoomTierClassification extends Model
{
    protected $table = 'room_tier_classifications';

    protected $primaryKey = 'room_id';

    public $incrementing = false;

    public $timestamps = false;

    /**
     * @var list<string>
     */
    protected $fillable = [
        'room_id',
        'city',
        'amenity_count',
        'quality_score',
        'assigned_tier',
        'classified_at',
    ];

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'room_id' => 'integer',
            'amenity_count' => 'integer',
            'quality_score' => 'float',
            'classified_at' => 'datetime',
        ];
    }

    public static function labelForTier(?string $tier): string
    {
        return match (strtoupper((string) $tier)) {
            'LOW' => 'BASIC',
            'MID' => 'STANDARD',
            'HIGH' => 'PREMIUM',
            default => 'STANDARD',
        };
    }

    public function tierLabel(): string
    {
        return self::labelForTier($this->assigned_tier);
    }

    /**
     * @return BelongsTo<Room, $this>
     */
    public function room(): BelongsTo
    {
        return $this->belongsTo(Room::class, 'room_id');
    }
}
