<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ModelTrainingLog extends Model
{
    protected $table = 'model_training_log';

    public $timestamps = false;

    /**
     * @var list<string>
     */
    protected $fillable = [
        'city',
        'samples_used',
        'final_error',
        'iterations',
        'trained_at',
        'tier',
        'model_type',
    ];

    /**
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'samples_used' => 'integer',
            'final_error' => 'float',
            'iterations' => 'integer',
            'trained_at' => 'datetime',
        ];
    }
}
