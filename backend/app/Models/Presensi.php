<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Presensi extends Model
{
    protected $fillable = [
        'user_id',
        'tanggal',
        'jam_masuk',
        'foto_masuk',
        'jam_pulang',
        'foto_pulang',
        'status',
        'jam_mulai_istirahat',
        'jam_selesai_istirahat',
        'total_istirahat_detik',
        'similarity_masuk',
        'similarity_pulang',
        'device_info',
    ];

    public function user()
    {
        return $this->belongsTo(User::class);
    }
}