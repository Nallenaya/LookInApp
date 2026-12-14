<?php

namespace App\Models;

// use Illuminate\Contracts\Auth\MustVerifyEmail;
use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Support\Str;
use Laravel\Sanctum\HasApiTokens;

#[Fillable([
    'name',
    'username',
    'email',
    'password',
    'role',
    'is_active',
    'employee_id',
    'phone',
    'division',
    'position',
    'address',
    'gender',
    'birth_date',
    'joined_date',
    'shift_time',
    'branch',
    'avatar',
    'face_depan',
    'face_samping_kiri',
    'face_samping_kanan',
    'face_menunduk',
    'face_menengadah',
    'face_embedding',
    'face_enrolled_at',
    'is_face_registered',
])]
#[Hidden(['password', 'remember_token'])]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    protected $appends = [
        'avatar_url',
    ];

    protected static function booted(): void
    {
        static::creating(function (User $user): void {
            if (! empty($user->username)) {
                return;
            }

            $seed = explode('@', (string) ($user->email ?? ''))[0] ?: (string) ($user->name ?? 'user');
            $base = Str::slug($seed, '_') ?: 'user';
            $candidate = $base;
            $suffix = 1;

            while (static::query()->where('username', $candidate)->exists()) {
                $candidate = "{$base}_{$suffix}";
                $suffix++;
            }

            $user->username = $candidate;
        });
    }

    public function getAvatarUrlAttribute(): ?string
    {
        if (! $this->avatar) {
            return null;
        }

        if (str_starts_with($this->avatar, 'http://') || str_starts_with($this->avatar, 'https://')) {
            return $this->avatar;
        }

        return url('storage/' . $this->avatar);
    }

    /**
     * Resolve URL foto wajah karyawan untuk tampilan web admin tanpa mengubah nilai kolom database.
     */
    public function facePhotoUrl(string $column, string $fallbackAsset): string
    {
        $path = trim((string) ($this->{$column} ?? ''));
        if ($path === '') {
            return asset($fallbackAsset);
        }

        if (str_starts_with($path, 'http://') || str_starts_with($path, 'https://')) {
            return $path;
        }

        $normalized = ltrim($path, '/');

        if (str_starts_with($normalized, 'assets/')) {
            return asset(file_exists(public_path($normalized)) ? $normalized : $fallbackAsset);
        }

        if (str_starts_with($normalized, 'storage/')) {
            return asset($normalized);
        }

        return asset('storage/' . $normalized);
    }

    /**
     * Get the attributes that should be cast.
     *
     * @return array<string, string>
     */
    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'is_active' => 'boolean',
        ];
    }

    public function presensis(): HasMany
    {
        return $this->hasMany(Presensi::class);
    }

    public function employeeRequests(): HasMany
    {
        return $this->hasMany(EmployeeRequest::class);
    }

    public function facePhotos(): HasMany
    {
        return $this->hasMany(FacePhoto::class);
    }

    public function faceRecognitionLogs(): HasMany
    {
        return $this->hasMany(FaceRecognitionLog::class);
    }

    public function faceVerificationLogs(): HasMany
    {
        return $this->hasMany(FaceVerificationLog::class);
    }

    public function faceModels(): BelongsToMany
    {
        return $this->belongsToMany(FaceModel::class, 'face_model_user')
            ->withPivot(['label_index', 'photo_count'])
            ->withTimestamps();
    }
}
