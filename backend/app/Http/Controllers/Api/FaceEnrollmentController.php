<?php

namespace App\Http\Controllers\Api;

use App\Contracts\FaceRecognition\FaceRecognitionProvider;
use App\Models\FaceRecognitionLog;
use App\Models\User;
use App\Services\FaceRecognition\DeepFaceRecognitionProvider;
use App\Services\FaceRecognition\FaceRecognitionException;
use Illuminate\Http\Request;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;

class FaceEnrollmentController
{
    public function status(Request $request)
    {
        /** @var User $user */
        $user = $request->user();

        return response()->json([
            'data' => [
                'is_face_registered' => (bool) $user->is_face_registered,
                'face_enrolled_at' => $user->face_enrolled_at,
                'face_recognition_enabled' => (bool) config('services.face_recognition.enabled'),
            ],
        ]);
    }

    public function enroll(Request $request, FaceRecognitionProvider $provider)
    {
        $request->validate([
            'file' => ['required_without_all:front,left,right,down,up', 'nullable', 'image', 'mimes:jpeg,png,jpg,webp', 'max:4096'],
            'pose' => ['nullable', 'string', 'in:front,left,right,down,up,depan,kiri,kanan,menunduk,mengadah'],
            'front' => ['nullable', 'image', 'mimes:jpeg,png,jpg,webp', 'max:4096'],
            'left' => ['nullable', 'image', 'mimes:jpeg,png,jpg,webp', 'max:4096'],
            'right' => ['nullable', 'image', 'mimes:jpeg,png,jpg,webp', 'max:4096'],
            'down' => ['nullable', 'image', 'mimes:jpeg,png,jpg,webp', 'max:4096'],
            'up' => ['nullable', 'image', 'mimes:jpeg,png,jpg,webp', 'max:4096'],
        ]);

        /** @var User $user */
        $user = $request->user();

        $poseFiles = [];
        foreach (['front', 'left', 'right', 'down', 'up'] as $poseKey) {
            $uploaded = $request->file($poseKey);
            if ($uploaded instanceof UploadedFile) {
                $poseFiles[$poseKey] = $uploaded;
            }
        }

        try {
            if ($poseFiles !== [] && $provider instanceof DeepFaceRecognitionProvider) {
                $provider->enrollBatch($user, $poseFiles);
            } else {
                $image = $request->file('file') ?? reset($poseFiles);
                if (! $image instanceof UploadedFile) {
                    return response()->json(['message' => 'Minimal 1 foto wajah harus diunggah.'], 422);
                }

                if ($provider instanceof DeepFaceRecognitionProvider) {
                    $pose = (string) $request->input('pose', 'front');
                    $provider->enroll($user, $image, $pose);

                    $poseColumn = match (strtolower(trim($pose))) {
                        'left', 'kiri', 'samping_kiri' => 'face_samping_kiri',
                        'right', 'kanan', 'samping_kanan' => 'face_samping_kanan',
                        'down', 'menunduk' => 'face_menunduk',
                        'up', 'menengadah', 'mengadah' => 'face_menengadah',
                        default => 'face_depan',
                    };
                    $storedFacePath = $image->store('faces', 'public');
                    $oldPath = $user->{$poseColumn};
                    if (is_string($oldPath) && $oldPath !== '' && ! str_starts_with($oldPath, 'assets/') && Storage::disk('public')->exists($oldPath)) {
                        Storage::disk('public')->delete($oldPath);
                    }
                    $user->forceFill([$poseColumn => $storedFacePath])->save();
                } else {
                    $provider->enroll($user, $image);
                    $user->forceFill([
                        'is_face_registered' => true,
                        'face_enrolled_at' => now(),
                    ])->save();
                }
            }
        } catch (FaceRecognitionException $exception) {
            $isUnavailable = str_contains(strtolower($exception->getMessage()), 'tidak dapat dihubungi');

            return response()->json([
                'message' => $exception->getMessage(),
            ], $isUnavailable ? 503 : 422);
        }

        FaceRecognitionLog::create([
            'user_id' => $user->id,
            'action_type' => 'enrollment',
            'is_matched' => true,
            'device_info' => $request->userAgent(),
            'ip_address' => $request->ip(),
        ]);

        return response()->json([
            'message' => 'Wajah berhasil didaftarkan dan siap digunakan untuk presensi.',
            'data' => [
                'is_face_registered' => true,
                'face_enrolled_at' => $user->fresh()->face_enrolled_at,
            ],
        ]);
    }

    public function destroy(Request $request, FaceRecognitionProvider $provider)
    {
        /** @var User $user */
        $user = $request->user();

        try {
            $provider->removeEnrollment($user);
        } catch (FaceRecognitionException $exception) {
            return response()->json([
                'message' => $exception->getMessage(),
            ], 503);
        }

        $user->forceFill([
            'is_face_registered' => false,
            'face_enrolled_at' => null,
        ])->save();

        return response()->json([
            'message' => 'Data pendaftaran wajah berhasil dihapus.',
            'data' => [
                'is_face_registered' => false,
                'face_enrolled_at' => null,
            ],
        ]);
    }
}
