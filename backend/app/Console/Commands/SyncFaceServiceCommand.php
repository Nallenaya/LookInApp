<?php

namespace App\Console\Commands;

use App\Models\User;
use App\Services\FaceRecognition\DeepFaceRecognitionProvider;
use Illuminate\Console\Command;
use Illuminate\Support\Facades\Storage;

class SyncFaceServiceCommand extends Command
{
    protected $signature = 'face:sync
                            {--user= : Sync only a specific user ID}
                            {--only-unregistered : Skip users already marked is_face_registered}';

    protected $description = 'Sync stored employee face photos from Laravel storage to face_service';

    public function handle(DeepFaceRecognitionProvider $provider): int
    {
        $query = User::query()->where(function ($builder) {
            foreach (['face_depan', 'face_samping_kiri', 'face_samping_kanan', 'face_menunduk', 'face_menengadah'] as $column) {
                $builder->orWhere(function ($inner) use ($column) {
                    $inner->whereNotNull($column)
                        ->where($column, '!=', '')
                        ->where($column, 'not like', 'assets/%');
                });
            }
        });

        if ($userId = $this->option('user')) {
            $query->whereKey((int) $userId);
        }

        if ($this->option('only-unregistered')) {
            $query->where('is_face_registered', false);
        }

        $users = $query->orderBy('id')->get();
        if ($users->isEmpty()) {
            $this->info('Tidak ada user dengan foto wajah tersimpan yang perlu disinkronkan.');

            return self::SUCCESS;
        }

        $disk = Storage::disk('public');
        $synced = 0;
        $skipped = 0;
        $failed = 0;

        foreach ($users as $user) {
            $hasStoredFile = false;
            foreach (['face_depan', 'face_samping_kiri', 'face_samping_kanan', 'face_menunduk', 'face_menengadah'] as $column) {
                $path = $user->{$column};
                if (is_string($path) && $path !== '' && ! str_starts_with($path, 'assets/') && $disk->exists($path)) {
                    $hasStoredFile = true;
                    break;
                }
            }

            if (! $hasStoredFile) {
                $this->line("Lewati user #{$user->id} ({$user->name}): file foto tidak ditemukan di storage/public.");
                $skipped++;
                continue;
            }

            if ($provider->syncStoredUserFaces($user)) {
                $this->info("Berhasil sinkron user #{$user->id} ({$user->name}).");
                $synced++;
            } else {
                $this->error("Gagal sinkron user #{$user->id} ({$user->name}). Pastikan face_service aktif dan foto valid.");
                $failed++;
            }
        }

        $this->newLine();
        $this->info("Ringkasan: {$synced} berhasil, {$skipped} dilewati, {$failed} gagal.");

        return $failed > 0 ? self::FAILURE : self::SUCCESS;
    }
}
