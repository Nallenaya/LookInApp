<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class FaceVerificationLog extends Model
{
    public $timestamps = false;

    protected $fillable = [
        'user_id',
        'predicted_user_id',
        'score',
        'threshold',
        'matched',
        'reason',
        'source',
    ];

    protected function casts(): array
    {
        return [
            'score' => 'float',
            'threshold' => 'float',
            'matched' => 'boolean',
            'created_at' => 'datetime',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function predictedUser(): BelongsTo
    {
        return $this->belongsTo(User::class, 'predicted_user_id');
    }
}
