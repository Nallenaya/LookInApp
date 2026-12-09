<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class FaceRecognitionLog extends Model
{
    protected $fillable = [
        'user_id',
        'presensi_id',
        'action_type',
        'image_path',
        'similarity_score',
        'is_matched',
        'confidence',
        'face_landmarks',
        'device_info',
        'ip_address',
    ];

    protected $casts = [
        'is_matched' => 'boolean',
        'similarity_score' => 'decimal:2',
        'confidence' => 'decimal:4',
        'face_landmarks' => 'array',
    ];

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function presensi(): BelongsTo
    {
        return $this->belongsTo(Presensi::class);
    }
}
