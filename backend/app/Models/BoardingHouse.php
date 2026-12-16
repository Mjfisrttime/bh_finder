<?php

namespace App\Models;

use Database\Factories\BoardingHouseFactory;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

class BoardingHouse extends Model
{
    /** @use HasFactory<BoardingHouseFactory> */
    use HasFactory;

    protected $table = 'boarding_houses';

    /**
     * @var list<string>
     */
    protected $fillable = [
        'owner_id',
        'name',
        'address',
        'city',
        'barangay',
        'description',
        'contact_number',
        'latitude',
        'longitude',
    ];

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'owner_id' => 'integer',
            'latitude' => 'float',
            'longitude' => 'float',
            'created_at' => 'datetime',
            'updated_at' => 'datetime',
        ];
    }

    /**
     * @return BelongsTo<User, $this>
     */
    public function owner(): BelongsTo
    {
        return $this->belongsTo(User::class, 'owner_id');
    }

    /**
     * @return HasMany<Room, $this>
     */
    public function rooms(): HasMany
    {
        return $this->hasMany(Room::class, 'bh_id');
    }

    /**
     * @return HasMany<Room, $this>
     */
    public function availableRooms(): HasMany
    {
        return $this->hasMany(Room::class, 'bh_id')->where('status', 'available');
    }
}
