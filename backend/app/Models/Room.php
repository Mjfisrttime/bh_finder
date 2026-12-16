<?php

namespace App\Models;

use Database\Factories\RoomFactory;
use Illuminate\Database\Eloquent\Casts\Attribute;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;

class Room extends Model
{
    /** @use HasFactory<RoomFactory> */
    use HasFactory;

    protected $table = 'rooms';

    /**
     * @var list<string>
     */
    protected $fillable = [
        'bh_id',
        'room_number',
        'price',
        'capacity',
        'status',
        'has_wifi',
        'has_ac',
        'has_bathroom',
        'has_kitchen',
        'has_parking',
        'description',
        'photo_filename',
    ];

    /**
     * @var list<string>
     */
    protected $appends = [
        'photo_url',
    ];

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'bh_id' => 'integer',
            'price' => 'decimal:2',
            'capacity' => 'integer',
            'has_wifi' => 'boolean',
            'has_ac' => 'boolean',
            'has_bathroom' => 'boolean',
            'has_kitchen' => 'boolean',
            'has_parking' => 'boolean',
            'created_at' => 'datetime',
            'updated_at' => 'datetime',
        ];
    }

    /**
     * @return Attribute<?string, never>
     */
    protected function photoUrl(): Attribute
    {
        return Attribute::make(
            get: function (): ?string {
                if (empty($this->photo_filename)) {
                    return null;
                }

                return url('/api/rooms/photos/'.rawurlencode(basename($this->photo_filename)));
            },
        );
    }

    public function amenityCount(): int
    {
        return (int) $this->has_wifi
            + (int) $this->has_ac
            + (int) $this->has_bathroom
            + (int) $this->has_kitchen
            + (int) $this->has_parking;
    }

    /**
     * @return BelongsTo<BoardingHouse, $this>
     */
    public function boardingHouse(): BelongsTo
    {
        return $this->belongsTo(BoardingHouse::class, 'bh_id');
    }

    /**
     * @return HasOne<RoomTierClassification, $this>
     */
    public function tierClassification(): HasOne
    {
        return $this->hasOne(RoomTierClassification::class, 'room_id');
    }

    /**
     * @return HasMany<TrainingData, $this>
     */
    public function trainingData(): HasMany
    {
        return $this->hasMany(TrainingData::class, 'room_id');
    }
}
