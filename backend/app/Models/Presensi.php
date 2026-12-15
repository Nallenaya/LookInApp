<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class Presensi extends Model
{
    protected $fillable = [
        'user_id',
        'attendance_session_id',
        'tanggal',
        'jam_masuk',
        'foto_masuk',
        'jam_pulang',
        'foto_pulang',
        'status',
        'is_late',
        'late_minutes',
        'is_overtime',
        'overtime_minutes',
        'check_in_status',
        'check_out_status',
        'jam_mulai_istirahat',
        'jam_selesai_istirahat',
        'total_istirahat_detik',
        'similarity_masuk',
        'similarity_pulang',
        'device_info',
    ];

    protected function casts(): array
    {
        return [
            'is_late' => 'boolean',
            'late_minutes' => 'integer',
            'is_overtime' => 'boolean',
            'overtime_minutes' => 'integer',
        ];
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function attendanceSession(): BelongsTo
    {
        return $this->belongsTo(AttendanceSession::class);
    }
}