<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class SearchLog extends Model
{
    protected $table = 'search_logs';

    public $timestamps = false;

    /**
     * @var list<string>
     */
    protected $fillable = [
        'user_id',
        'city',
        'budget',
        'wants_wifi',
        'wants_ac',
        'wants_bathroom',
        'wants_kitchen',
        'wants_parking',
        'results_count',
        'searched_at',
    ];

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'user_id' => 'integer',
            'budget' => 'integer',
            'wants_wifi' => 'boolean',
            'wants_ac' => 'boolean',
            'wants_bathroom' => 'boolean',
            'wants_kitchen' => 'boolean',
            'wants_parking' => 'boolean',
            'results_count' => 'integer',
            'searched_at' => 'datetime',
        ];
    }

    /**
     * @return BelongsTo<User, $this>
     */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'user_id');
    }
}
