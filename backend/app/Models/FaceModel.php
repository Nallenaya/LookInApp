<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;

class FaceModel extends Model
{
    public $timestamps = false;

    protected $fillable = [
        'model_version',
        'arch',
        'num_classes',
        'label_map',
        'val_acc',
        'test_acc',
        'threshold',
    ];

    protected function casts(): array
    {
        return [
            'num_classes' => 'integer',
            'val_acc' => 'float',
            'test_acc' => 'float',
            'threshold' => 'float',
            'created_at' => 'datetime',
        ];
    }

    public function users(): BelongsToMany
    {
        return $this->belongsToMany(User::class, 'face_model_user')
            ->withPivot(['label_index', 'photo_count'])
            ->withTimestamps();
    }

    public function photos(): BelongsToMany
    {
        return $this->belongsToMany(FacePhoto::class, 'face_model_photo')
            ->withPivot(['split'])
            ->withTimestamps();
    }
}
