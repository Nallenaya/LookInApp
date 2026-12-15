<?php

namespace App\Models;

use Carbon\Carbon;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Support\Facades\Schema;

class AttendanceSession extends Model
{
    protected $fillable = [
        'name',
        'check_in_start',
        'check_in_end',
        'check_out_start',
        'check_out_end',
        'is_active',
        'updated_by',
    ];

    protected function casts(): array
    {
        return [
            'is_active' => 'boolean',
        ];
    }

    public static function current(): self
    {
        if (Schema::hasTable('attendance_sessions')) {
            $session = static::query()
                ->where('is_active', true)
                ->latest('id')
                ->first();

            if ($session) {
                return $session;
            }
        }

        return new self([
            'name' => 'Sesi Reguler',
            'check_in_start' => '07:00:00',
            'check_in_end' => '08:00:00',
            'check_out_start' => '16:00:00',
            'check_out_end' => '17:00:00',
            'is_active' => true,
        ]);
    }

    /**
     * Evaluate check-in time against check_in_start..check_in_end.
     * Passing check_in_end is marked as late ('telat').
     *
     * @return array{is_late: bool, late_minutes: int, check_in_status: string}
     */
    public function evaluateCheckIn(Carbon $timestamp): array
    {
        $date = $timestamp->toDateString();
        $deadline = Carbon::parse($date.' '.self::normalizeTime((string) $this->check_in_end));

        if ($timestamp->greaterThan($deadline)) {
            $minutes = max(1, (int) $deadline->diffInMinutes($timestamp));

            return [
                'is_late' => true,
                'late_minutes' => $minutes,
                'check_in_status' => 'telat',
            ];
        }

        return [
            'is_late' => false,
            'late_minutes' => 0,
            'check_in_status' => 'tepat_waktu',
        ];
    }

    /**
     * Evaluate check-out time against check_out_start..check_out_end.
     * Checking out outside the normal window after check_out_end (or before check_out_start? -> early; after check_out_end -> lembur).
     *
     * @return array{is_overtime: bool, overtime_minutes: int, check_out_status: string}
     */
    public function evaluateCheckOut(Carbon $timestamp): array
    {
        $date = $timestamp->toDateString();
        $windowStart = Carbon::parse($date.' '.self::normalizeTime((string) $this->check_out_start));
        $windowEnd = Carbon::parse($date.' '.self::normalizeTime((string) $this->check_out_end));

        if ($timestamp->greaterThan($windowEnd)) {
            $minutes = max(1, (int) $windowEnd->diffInMinutes($timestamp));

            return [
                'is_overtime' => true,
                'overtime_minutes' => $minutes,
                'check_out_status' => 'lembur',
            ];
        }

        if ($timestamp->lessThan($windowStart)) {
            return [
                'is_overtime' => false,
                'overtime_minutes' => 0,
                'check_out_status' => 'pulang_cepat',
            ];
        }

        return [
            'is_overtime' => false,
            'overtime_minutes' => 0,
            'check_out_status' => 'normal',
        ];
    }

    public static function normalizeTime(string $time): string
    {
        $trimmed = trim($time);
        if (strlen($trimmed) === 5) {
            return $trimmed.':00';
        }

        return $trimmed !== '' ? $trimmed : '08:00:00';
    }

    public function shortTime(string $column): string
    {
        return substr((string) $this->{$column}, 0, 5);
    }

    /**
     * @return array<string, mixed>
     */
    public function toApiArray(): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'check_in_start' => $this->shortTime('check_in_start'),
            'check_in_end' => $this->shortTime('check_in_end'),
            'check_out_start' => $this->shortTime('check_out_start'),
            'check_out_end' => $this->shortTime('check_out_end'),
        ];
    }

    public function presensis(): HasMany
    {
        return $this->hasMany(Presensi::class);
    }

    public function updatedBy(): BelongsTo
    {
        return $this->belongsTo(User::class, 'updated_by');
    }
}
