<?php

namespace App\Services\FaceRecognition;

use App\Contracts\FaceRecognition\FaceRecognitionProvider;
use App\Models\User;
use Illuminate\Http\Client\PendingRequest;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Throwable;

class DeepFaceRecognitionProvider implements FaceRecognitionProvider
{
    private ?array $lastVerificationResult = null;

    public function enroll(User $user, UploadedFile $image, string $pose = 'front'): void
    {
        $timeout = max(60, (int) config('services.face_recognition.timeout', 15));

        $response = $this->request($timeout)
            ->attach('file', $image->get(), $image->getClientOriginalName() ?: 'face.jpg')
            ->post('/register', [
                'user_id' => (string) $user->id,
                'person_name' => $user->name,
                'pose' => $pose,
            ]);

        if (! $response->successful()) {
            $message = $response->json('detail')
                ?? $response->json('message')
                ?? 'Gagal mendaftarkan wajah ke layanan DeepFace.';

            throw new FaceRecognitionException((string) $message);
        }

        $data = $response->json();
        if (! is_array($data) || ! ($data['success'] ?? false)) {
            $reason = is_array($data) ? ($data['reason'] ?? null) : null;
            $message = is_array($data) ? ($data['message'] ?? null) : null;

            throw new FaceRecognitionException(
                $this->formatRejectionMessage($reason, $message ?: 'Foto wajah ditolak, silakan ulangi dengan pencahayaan yang jelas.')
            );
        }

        $user->forceFill([
            'is_face_registered' => true,
            'face_enrolled_at' => now(),
        ])->save();
    }

    /**
     * Enroll up to 5 poses at once (matching Admin Web 5-pose form & /register-batch).
     *
     * @param  array<string, UploadedFile>  $poseFiles  Keys may be front/left/right/down/up or face_* column names.
     * @return array<string, mixed>
     */
    public function enrollBatch(User $user, array $poseFiles, bool $replace = true): array
    {
        $poseMap = [
            'face_depan' => 'front',
            'face_samping_kiri' => 'left',
            'face_samping_kanan' => 'right',
            'face_menunduk' => 'down',
            'face_menengadah' => 'up',
            'front' => 'front',
            'left' => 'left',
            'right' => 'right',
            'down' => 'down',
            'up' => 'up',
        ];

        $timeout = max(120, (int) config('services.face_recognition.timeout', 15) * 3);
        $pending = $this->request($timeout);
        $attachedCount = 0;

        foreach ($poseFiles as $key => $file) {
            if (! ($file instanceof UploadedFile || (is_array($file) && isset($file['contents'], $file['filename'])))) {
                continue;
            }
            $mappedPose = $poseMap[$key] ?? null;
            if (! $mappedPose) {
                continue;
            }

            if ($file instanceof UploadedFile) {
                $pending->attach(
                    $mappedPose,
                    $file->get(),
                    $file->getClientOriginalName() ?: "{$mappedPose}.jpg"
                );
            } else {
                $pending->attach(
                    $mappedPose,
                    (string) $file['contents'],
                    (string) $file['filename']
                );
            }
            $attachedCount++;
        }

        if ($attachedCount === 0) {
            throw new FaceRecognitionException('Minimal 1 foto wajah harus diunggah.');
        }

        $response = $pending->post('/register-batch', [
            'user_id' => (string) $user->id,
            'person_name' => $user->name,
            'replace' => $replace ? 'true' : 'false',
        ]);

        if (! $response->successful()) {
            $message = $response->json('detail')
                ?? $response->json('message')
                ?? 'Gagal menyimpan data wajah ke layanan DeepFace.';

            throw new FaceRecognitionException((string) $message);
        }

        $data = $response->json();
        if (! is_array($data)) {
            throw new FaceRecognitionException('Respons layanan pengenalan wajah tidak valid.');
        }

        if (($data['saved'] ?? 0) > 0) {
            $user->forceFill([
                'is_face_registered' => true,
                'face_enrolled_at' => now(),
            ])->save();
        } else {
            throw new FaceRecognitionException(
                (string) ($data['message'] ?? 'Semua foto wajah ditolak oleh detektor. Pastikan wajah terlihat jelas.')
            );
        }

        return $data;
    }

    /**
     * @return array{aligned: bool, reason: string, message: string}
     */
    public function detectFace(UploadedFile $image): array
    {
        try {
            $response = $this->request(timeoutSeconds: 6)
                ->attach('file', $image->get(), $image->getClientOriginalName() ?: 'frame.jpg')
                ->post('/detect-face');
        } catch (Throwable $exception) {
            throw new FaceRecognitionException(
                'Layanan pengenalan wajah tidak dapat dihubungi. Pastikan server face_service aktif.',
                previous: $exception
            );
        }

        if ($response->status() === 404) {
            return [
                'aligned' => true,
                'reason' => 'FALLBACK',
                'message' => 'Memproses presensi...',
            ];
        }

        if ($response->serverError()) {
            throw new FaceRecognitionException(
                $response->json('message') ?? 'Layanan pengenalan wajah sedang mengalami gangguan.'
            );
        }

        if (! $response->successful()) {
            throw new FaceRecognitionException(
                $response->json('detail') ?? $response->json('message') ?? 'Gagal mendeteksi wajah.'
            );
        }

        $data = $response->json();
        if (! is_array($data)) {
            throw new FaceRecognitionException('Respons deteksi wajah tidak valid.');
        }

        return [
            'aligned' => (bool) ($data['aligned'] ?? false),
            'reason' => (string) ($data['reason'] ?? ''),
            'message' => (string) ($data['message'] ?? 'Posisikan wajah di dalam bingkai.'),
        ];
    }

    public function verify(User $user, UploadedFile $image): bool
    {
        $this->lastVerificationResult = null;

        $data = $this->sendVerifyRequest($user, $image);
        $reason = (string) ($data['reason'] ?? '');

        if (in_array($reason, ['WAJAH_BELUM_TERDAFTAR', 'AKUN_BELUM_DI_MODEL'], true)) {
            $synced = $this->syncStoredUserFaces($user);
            if (! $synced && $reason === 'AKUN_BELUM_DI_MODEL') {
                $synced = $this->reloadTemplates();
            }

            if ($synced) {
                $data = $this->sendVerifyRequest($user, $image);
                $reason = (string) ($data['reason'] ?? '');
            }
        }

        $this->lastVerificationResult = [
            'success' => (bool) ($data['success'] ?? false),
            'matched' => (bool) ($data['matched'] ?? false),
            'score' => isset($data['score']) && is_numeric($data['score']) ? (float) $data['score'] : null,
            'threshold' => isset($data['threshold']) && is_numeric($data['threshold']) ? (float) $data['threshold'] : null,
            'reason' => $reason,
            'message' => $this->formatRejectionMessage($reason, $data['message'] ?? null),
        ];

        return (bool) ($data['success'] ?? false) && (bool) ($data['matched'] ?? false);
    }

    public function syncStoredUserFaces(User $user): bool
    {
        $poseMap = [
            'face_depan' => 'front',
            'face_samping_kiri' => 'left',
            'face_samping_kanan' => 'right',
            'face_menunduk' => 'down',
            'face_menengadah' => 'up',
        ];

        $disk = \Illuminate\Support\Facades\Storage::disk('public');
        $attachments = [];

        foreach ($poseMap as $column => $pose) {
            $path = $user->{$column};
            if (! is_string($path) || $path === '' || str_starts_with($path, 'assets/')) {
                continue;
            }
            if (! $disk->exists($path)) {
                continue;
            }

            $contents = $disk->get($path);
            if (! is_string($contents) || $contents === '') {
                continue;
            }

            $attachments[] = [
                'pose' => $pose,
                'filename' => basename($path) ?: "{$pose}.jpg",
                'contents' => $contents,
            ];
        }

        if ($attachments === []) {
            return false;
        }

        $timeout = max(120, (int) config('services.face_recognition.timeout', 15) * 3);

        try {
            $pending = $this->request($timeout);
            foreach ($attachments as $item) {
                $pending = $pending->attach($item['pose'], $item['contents'], $item['filename']);
            }

            $response = $pending->post('/register-batch', [
                'user_id' => (string) $user->id,
                'person_name' => $user->name,
                'replace' => 'true',
            ]);
        } catch (Throwable $exception) {
            \Illuminate\Support\Facades\Log::warning('Automatic face sync failed during verification', [
                'user_id' => $user->id,
                'error' => $exception->getMessage(),
            ]);

            return false;
        }

        if (! $response->successful()) {
            return false;
        }

        $data = $response->json();
        $saved = is_array($data) ? (int) ($data['saved'] ?? 0) : 0;
        if ($saved <= 0 && ! (bool) ($data['success'] ?? false)) {
            return false;
        }

        $user->forceFill([
            'is_face_registered' => true,
            'face_enrolled_at' => now(),
        ])->save();

        return true;
    }

    /**
     * @return array<string, mixed>
     */
    private function sendVerifyRequest(User $user, UploadedFile $image): array
    {
        try {
            $response = $this->request()
                ->attach('file', $image->get(), $image->getClientOriginalName() ?: 'capture.jpg')
                ->post('/verify', [
                    'user_id' => (string) $user->id,
                ]);
        } catch (Throwable $exception) {
            throw new FaceRecognitionException(
                'Layanan pengenalan wajah tidak dapat dihubungi. Pastikan server face_service aktif.',
                previous: $exception
            );
        }

        if ($response->serverError()) {
            throw new FaceRecognitionException(
                $response->json('message') ?? 'Layanan pengenalan wajah sedang mengalami gangguan.'
            );
        }

        if (! $response->successful()) {
            throw new FaceRecognitionException(
                $response->json('detail') ?? $response->json('message') ?? 'Gagal memverifikasi wajah.'
            );
        }

        $data = $response->json();
        if (! is_array($data)) {
            throw new FaceRecognitionException('Respons verifikasi wajah tidak valid.');
        }

        $reason = (string) ($data['reason'] ?? '');
        if ($reason === 'MODEL_BELUM_ADA' || $reason === 'DATABASE_ERROR') {
            throw new FaceRecognitionException(
                (string) ($data['message'] ?? 'Model atau database layanan pengenalan wajah belum siap.')
            );
        }

        return $data;
    }

    private function reloadTemplates(): bool
    {
        try {
            return $this->request(15)->post('/reload')->successful();
        } catch (Throwable) {
            return false;
        }
    }

    public function removeEnrollment(User $user): void
    {
        try {
            $response = $this->request()->delete("/register/{$user->id}", [
                'include_dataset' => 'true',
            ]);
        } catch (Throwable $exception) {
            throw new FaceRecognitionException(
                'Layanan pengenalan wajah tidak dapat dihubungi saat menghapus data wajah.',
                previous: $exception
            );
        }

        if (! $response->successful()) {
            throw new FaceRecognitionException(
                $response->json('detail') ?? $response->json('message') ?? 'Gagal menghapus data wajah.'
            );
        }

        $user->forceFill([
            'is_face_registered' => false,
            'face_enrolled_at' => null,
        ])->save();
    }

    /**
     * @return array<string, mixed>|null
     */
    public function lastVerificationResult(): ?array
    {
        return $this->lastVerificationResult;
    }

    public function health(): array
    {
        try {
            $response = $this->request()->get('/health');
            return $response->successful() && is_array($response->json())
                ? $response->json()
                : ['status' => 'unreachable'];
        } catch (Throwable) {
            return ['status' => 'unreachable'];
        }
    }

    private function request(?int $timeoutSeconds = null): PendingRequest
    {
        $url = (string) config('services.face_recognition.url', 'http://127.0.0.1:8001');
        $timeout = $timeoutSeconds ?? (int) config('services.face_recognition.timeout', 20);
        $apiKey = (string) config('services.face_recognition.api_key', '');

        $client = Http::baseUrl($url)
            ->acceptJson()
            ->timeout($timeout);

        if ($apiKey !== '') {
            $client->withHeaders(['X-Api-Key' => $apiKey]);
        }

        return $client;
    }

    private function formatRejectionMessage(?string $reason, ?string $rawMessage): string
    {
        if ($rawMessage !== null && trim($rawMessage) !== '') {
            return $rawMessage;
        }

        return match ($reason) {
            'NO_FACE', 'WAJAH_TIDAK_TERDETEKSI' => 'Wajah tidak terdeteksi pada foto. Pastikan wajah berada di dalam bingkai kamera.',
            'MULTIPLE_FACES', 'LEBIH_DARI_SATU_WAJAH' => 'Terdeteksi lebih dari satu wajah. Pastikan hanya wajah Anda sendiri yang terlihat.',
            'FACE_TOO_SMALL', 'WAJAH_TERLALU_KECIL' => 'Wajah terlalu jauh dari kamera. Posisikan wajah lebih dekat.',
            'BLURRY', 'FOTO_BURAM' => 'Foto terlalu buram. Tahan kamera dengan stabil lalu coba lagi.',
            'TOO_DARK', 'TERLALU_GELAP' => 'Pencahayaan terlalu gelap. Pindah ke tempat yang lebih terang.',
            'TOO_BRIGHT', 'TERLALU_TERANG' => 'Pencahayaan terlalu silau. Hindari cahaya langsung di belakang Anda.',
            'WAJAH_TIDAK_KONSISTEN' => 'Wajah tidak cocok dengan pemilik akun yang terdaftar. Pastikan semua foto berasal dari orang yang sama.',
            'POSE_TIDAK_LENGKAP' => 'Semua foto pose harus valid dan menampilkan wajah yang jelas.',
            'WAJAH_BELUM_TERDAFTAR', 'AKUN_BELUM_DI_MODEL' => 'Wajah Anda belum terdaftar. Silakan lakukan registrasi wajah terlebih dahulu.',
            default => 'Verifikasi wajah tidak cocok dengan akun yang sedang login.',
        };
    }
}
