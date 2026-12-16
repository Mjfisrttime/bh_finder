<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class TrainingData extends Model
{
    protected $table = 'training_data';

    public $timestamps = false;

    /**
     * @var list<string>
     */
    protected $fillable = [
        'budget',
        'wifi',
        'ac',
        'bathroom',
        'kitchen',
        'parking',
        'final_price',
        'city',
        'logged_at',
        'room_id',
        'tier',
    ];

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'budget' => 'integer',
            'wifi' => 'boolean',
            'ac' => 'boolean',
            'bathroom' => 'boolean',
            'kitchen' => 'boolean',
            'parking' => 'boolean',
            'final_price' => 'integer',
            'logged_at' => 'datetime',
            'room_id' => 'integer',
        ];
    }

    /**
     * @return BelongsTo<Room, $this>
     */
    public function room(): BelongsTo
    {
        return $this->belongsTo(Room::class, 'room_id');
    }
}
