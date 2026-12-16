<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ModelWeight extends Model
{
    protected $table = 'model_weights';

    protected $primaryKey = 'city';

    protected $keyType = 'string';

    public $incrementing = false;

    public $timestamps = false;

    /**
     * @var list<string>
     */
    protected $fillable = [
        'city',
        'w_budget',
        'w_wifi',
        'w_ac',
        'w_bathroom',
        'w_kitchen',
        'w_parking',
        'bias',
        'training_samples',
        'final_error',
        'last_trained',
    ];

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'w_budget' => 'float',
            'w_wifi' => 'float',
            'w_ac' => 'float',
            'w_bathroom' => 'float',
            'w_kitchen' => 'float',
            'w_parking' => 'float',
            'bias' => 'float',
            'training_samples' => 'integer',
            'final_error' => 'float',
            'last_trained' => 'datetime',
        ];
    }
}
