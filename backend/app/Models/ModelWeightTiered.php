<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;

class ModelWeightTiered extends Model
{
    protected $table = 'model_weights_tiered';

    protected $primaryKey = 'city';

    protected $keyType = 'string';

    public $incrementing = false;

    public $timestamps = false;

    /**
     * @var list<string>
     */
    protected $fillable = [
        'city',
        'tier',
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
        'model_version',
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

    /**
     * Scope save queries by the composite primary key (city, tier).
     *
     * @param  Builder<static>  $query
     * @return Builder<static>
     */
    protected function setKeysForSaveQuery($query)
    {
        return $query
            ->where('city', $this->getAttribute('city'))
            ->where('tier', $this->getAttribute('tier'));
    }
}
