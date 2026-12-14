<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class FacePhoto extends Model
{
    public $timestamps = false;

    protected $fillable = [
        'user_id',
        'person_name',
        'pose',
        'image_path',
        'quality_score',
        'source',
    ];

    protected function casts(): array
    {
        return [
            'quality_score' => 'float',
            'created_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function models(): BelongsToMany
    {
        return $this->belongsToMany(FaceModel::class, 'face_model_photo')
            ->withPivot(['split'])
            ->withTimestamps();
    }
}
