<?php

namespace App\Http\Controllers\Api;

use App\Contracts\FaceRecognition\FaceRecognitionProvider;
use App\Models\AttendanceSession;
use App\Models\EmployeeRequest;
use App\Models\FaceRecognitionLog;
use App\Models\Presensi;
use App\Models\User;
use App\Services\FaceRecognition\DeepFaceRecognitionProvider;
use App\Services\FaceRecognition\FaceRecognitionException;
use Carbon\Carbon;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Auth;

class PresensiController
{
    public function __construct(
        private readonly FaceRecognitionProvider $faceProvider,
    ) {}

    public function index(Request $request)
    {
        $validated = $request->validate([
            'month' => ['nullable', 'date_format:Y-m'],
        ]);
        $month = Carbon::createFromFormat('Y-m', $validated['month'] ?? now()->format('Y-m'));
        $monthStart = $month->copy()->startOfMonth();
        $monthEnd = $month->copy()->endOfMonth();

        $attendance = Presensi::query()
            ->where('user_id', Auth::id())
            ->whereBetween('tanggal', [
                $monthStart->toDateString(),
                $monthEnd->toDateString(),
            ])
            ->orderByDesc('tanggal')
            ->get();

        $approvedRequests = EmployeeRequest::query()
            ->where('user_id', Auth::id())
            ->where('status', 'approved')
            ->whereIn('type', ['cuti', 'izin', 'sakit'])
            ->whereDate('start_date', '<=', $monthEnd->toDateString())
            ->where(fn ($query) => $query
                ->whereNull('end_date')
                ->orWhereDate('end_date', '>=', $monthStart->toDateString()))
            ->orderByRaw("CASE type WHEN 'sakit' THEN 1 WHEN 'izin' THEN 2 ELSE 3 END")
            ->get(['id', 'type', 'start_date', 'end_date', 'reason']);

        $leaveDays = [];
        foreach ($approvedRequests as $req) {
            $cursor = Carbon::parse($req->start_date)->startOfDay()->max($monthStart->copy()->startOfDay());
            $last = Carbon::parse($req->end_date ?? $req->start_date)->startOfDay()->min($monthEnd->copy()->startOfDay());
            while ($cursor->lte($last)) {
                $key = $cursor->toDateString();
                if (! isset($leaveDays[$key])) {
                    $leaveDays[$key] = [
                        'request_id' => $req->id,
                        'type' => $req->type,
                        'label' => match ($req->type) {
                            'sakit' => 'Sakit',
                            'cuti' => 'Cuti',
                            default => 'Izin',
                        },
                        'reason' => $req->reason,
                    ];
                }
                $cursor->addDay();
            }
        }

        return response()->json([
            'data' => $attendance,
            'leave_days' => (object) $leaveDays,
            'session' => AttendanceSession::current()->toApiArray(),
        ]);
    }

    public function detectFace(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'foto' => ['required', 'image', 'mimes:jpeg,png,jpg', 'max:4096'],
        ]);

        if (! (bool) config('services.face_recognition.enabled')
            || ! ($this->faceProvider instanceof DeepFaceRecognitionProvider)) {
            return response()->json([
                'aligned' => true,
                'reason' => 'OK',
                'message' => 'Wajah siap diproses.',
            ]);
        }

        try {
            $result = $this->faceProvider->detectFace($validated['foto']);
        } catch (FaceRecognitionException $exception) {
            return response()->json([
                'aligned' => false,
                'reason' => 'SERVICE_UNAVAILABLE',
                'message' => $exception->getMessage(),
            ], 503);
        }

        return response()->json($result);
    }

    public function checkIn(Request $request)
    {
        $faceEnabled = (bool) config('services.face_recognition.enabled');
        $validated = $request->validate([
            'foto' => [
                $faceEnabled ? 'required' : 'nullable',
                'image',
                'mimes:jpeg,png,jpg',
                'max:4096',
            ],
        ]);

        /** @var User $user */
        $user = Auth::user();
        $hariIni = Carbon::today()->toDateString();

        $activeLeave = EmployeeRequest::query()
            ->where('user_id', $user->id)
            ->where('status', 'approved')
            ->whereIn('type', ['cuti', 'izin', 'sakit'])
            ->whereDate('start_date', '<=', $hariIni)
            ->where(fn ($query) => $query
                ->whereNull('end_date')
                ->orWhereDate('end_date', '>=', $hariIni))
            ->first();

        if ($activeLeave) {
            $label = match ($activeLeave->type) {
                'cuti' => 'cuti',
                'sakit' => 'sakit',
                default => 'izin',
            };

            return response()->json([
                'message' => "Anda sedang dalam status {$label} yang disetujui pada hari ini sehingga tidak perlu Clock In.",
            ], 422);
        }

        if (Presensi::where('user_id', $user->id)->where('tanggal', $hariIni)->exists()) {
            return response()->json(['message' => 'Anda sudah melakukan Check In hari ini.'], 409);
        }

        $verification = $this->verifyAttendanceFace($request, $user, $validated['foto'] ?? null, $faceEnabled);
        if ($verification['error'] instanceof JsonResponse) {
            return $verification['error'];
        }

        $fotoPath = ($validated['foto'] ?? null)?->store('presensi', 'public');

        $now = Carbon::now();
        $session = AttendanceSession::current();
        $checkInEval = $session->evaluateCheckIn($now);

        $presensi = Presensi::create([
            'user_id' => $user->id,
            'attendance_session_id' => $session->exists ? $session->id : null,
            'tanggal' => $hariIni,
            'jam_masuk' => $now->toTimeString(),
            'foto_masuk' => $fotoPath,
            'similarity_masuk' => $verification['similarity'],
            'device_info' => $request->userAgent(),
            'status' => 'bekerja',
            'is_late' => $checkInEval['is_late'],
            'late_minutes' => $checkInEval['late_minutes'],
            'check_in_status' => $checkInEval['check_in_status'],
        ]);

        if ($verification['verified'] === true) {
            FaceRecognitionLog::create([
                'user_id' => $user->id,
                'presensi_id' => $presensi->id,
                'action_type' => 'attendance',
                'image_path' => $fotoPath,
                'similarity_score' => $verification['similarity'],
                'confidence' => $verification['confidence'],
                'is_matched' => true,
                'device_info' => $request->userAgent(),
                'ip_address' => $request->ip(),
            ]);
        }

        return response()->json([
            'message' => $checkInEval['is_late']
                ? "Check In berhasil (Terlambat {$checkInEval['late_minutes']} menit)"
                : 'Check In berhasil',
            'data' => $presensi,
            'face_verified' => $verification['verified'] === true,
            'similarity' => $verification['similarity'],
            'is_late' => $checkInEval['is_late'],
            'late_minutes' => $checkInEval['late_minutes'],
            'check_in_status' => $checkInEval['check_in_status'],
            'session' => $session->toApiArray(),
        ], 201);
    }

    public function checkOut(Request $request)
    {
        $faceEnabled = (bool) config('services.face_recognition.enabled');
        $validated = $request->validate([
            'foto' => [
                $faceEnabled ? 'required' : 'nullable',
                'image',
                'mimes:jpeg,png,jpg',
                'max:4096',
            ],
        ]);

        /** @var User $user */
        $user = Auth::user();
        $hariIni = Carbon::today()->toDateString();

        $presensi = Presensi::where('user_id', $user->id)
            ->where('tanggal', $hariIni)
            ->first();

        if (! $presensi) {
            return response()->json(['message' => 'Anda belum Check In hari ini.'], 409);
        }

        if ($presensi->jam_pulang) {
            return response()->json(['message' => 'Anda sudah melakukan Check Out hari ini.'], 409);
        }

        $verification = $this->verifyAttendanceFace($request, $user, $validated['foto'] ?? null, $faceEnabled);
        if ($verification['error'] instanceof JsonResponse) {
            return $verification['error'];
        }

        $fotoPath = ($validated['foto'] ?? null)?->store('presensi', 'public');

        $now = Carbon::now();
        $session = AttendanceSession::current();
        $checkOutEval = $session->evaluateCheckOut($now);

        $presensi->update([
            'attendance_session_id' => $presensi->attendance_session_id ?? ($session->exists ? $session->id : null),
            'jam_pulang' => $now->toTimeString(),
            'foto_pulang' => $fotoPath,
            'similarity_pulang' => $verification['similarity'],
            'device_info' => $request->userAgent() ?: $presensi->device_info,
            'status' => 'selesai',
            'is_overtime' => $checkOutEval['is_overtime'],
            'overtime_minutes' => $checkOutEval['overtime_minutes'],
            'check_out_status' => $checkOutEval['check_out_status'],
        ]);

        if ($verification['verified'] === true) {
            FaceRecognitionLog::create([
                'user_id' => $user->id,
                'presensi_id' => $presensi->id,
                'action_type' => 'attendance',
                'image_path' => $fotoPath,
                'similarity_score' => $verification['similarity'],
                'confidence' => $verification['confidence'],
                'is_matched' => true,
                'device_info' => $request->userAgent(),
                'ip_address' => $request->ip(),
            ]);
        }

        return response()->json([
            'message' => $checkOutEval['is_overtime']
                ? "Check Out berhasil (Lembur {$checkOutEval['overtime_minutes']} menit)"
                : 'Check Out berhasil',
            'data' => $presensi->fresh(),
            'face_verified' => $verification['verified'] === true,
            'similarity' => $verification['similarity'],
            'is_overtime' => $checkOutEval['is_overtime'],
            'overtime_minutes' => $checkOutEval['overtime_minutes'],
            'check_out_status' => $checkOutEval['check_out_status'],
            'session' => $session->toApiArray(),
        ], 200);
    }

    /**
     * @return array{verified: ?bool, similarity: ?float, confidence: ?float, error: ?JsonResponse}
     */
    private function verifyAttendanceFace(
        Request $request,
        User $user,
        ?UploadedFile $photo,
        bool $faceEnabled,
    ): array {
        if (! $faceEnabled) {
            return [
                'verified' => null,
                'similarity' => null,
                'confidence' => null,
                'error' => null,
            ];
        }

        if (! $photo instanceof UploadedFile) {
            return [
                'verified' => false,
                'similarity' => null,
                'confidence' => null,
                'error' => response()->json([
                    'message' => 'Foto wajah wajib diambil untuk verifikasi presensi.',
                ], 422),
            ];
        }

        try {
            $matched = $this->faceProvider->verify($user, $photo);
        } catch (FaceRecognitionException $exception) {
            return [
                'verified' => false,
                'similarity' => null,
                'confidence' => null,
                'error' => response()->json([
                    'message' => $exception->getMessage(),
                ], 503),
            ];
        }

        $result = $this->faceProvider instanceof DeepFaceRecognitionProvider
            ? $this->faceProvider->lastVerificationResult()
            : null;
        $rawScore = isset($result['score']) && is_numeric($result['score']) ? (float) $result['score'] : null;
        $similarityPercent = $rawScore !== null ? round($rawScore * 100, 2) : null;

        if (! $matched) {
            FaceRecognitionLog::create([
                'user_id' => $user->id,
                'presensi_id' => null,
                'action_type' => 'attendance',
                'image_path' => null,
                'similarity_score' => $similarityPercent,
                'confidence' => $rawScore,
                'is_matched' => false,
                'device_info' => $request->userAgent(),
                'ip_address' => $request->ip(),
            ]);

            return [
                'verified' => false,
                'similarity' => $similarityPercent,
                'confidence' => $rawScore,
                'error' => response()->json([
                    'message' => $result['message'] ?? 'Verifikasi wajah tidak cocok dengan akun Anda.',
                    'reason' => $result['reason'] ?? 'MISMATCH',
                    'similarity' => $similarityPercent,
                ], 422),
            ];
        }

        return [
            'verified' => true,
            'similarity' => $similarityPercent,
            'confidence' => $rawScore,
            'error' => null,
        ];
    }

    public function startBreak(Request $request)
    {
        /** @var User $user */
        $user = Auth::user();
        $hariIni = Carbon::today()->toDateString();

        $presensi = Presensi::where('user_id', $user->id)
            ->where('tanggal', $hariIni)
            ->first();

        if (! $presensi) {
            return response()->json(['message' => 'Anda belum Check In hari ini.'], 409);
        }

        if ($presensi->status === 'istirahat') {
            return response()->json(['message' => 'Anda sedang dalam jam istirahat.'], 409);
        }

        if ($presensi->jam_pulang) {
            return response()->json(['message' => 'Anda sudah melakukan Check Out hari ini.'], 409);
        }

        $presensi->update([
            'status' => 'istirahat',
            'jam_mulai_istirahat' => Carbon::now()->toTimeString(),
        ]);

        return response()->json([
            'message' => 'Waktu istirahat dimulai.',
            'data' => $presensi->fresh(),
        ], 200);
    }

    public function stopBreak(Request $request)
    {
        /** @var User $user */
        $user = Auth::user();
        $hariIni = Carbon::today()->toDateString();

        $presensi = Presensi::where('user_id', $user->id)
            ->where('tanggal', $hariIni)
            ->first();

        if (! $presensi || $presensi->status !== 'istirahat' || ! $presensi->jam_mulai_istirahat) {
            return response()->json(['message' => 'Anda tidak sedang dalam jam istirahat.'], 409);
        }

        $start = Carbon::parse($hariIni . ' ' . $presensi->jam_mulai_istirahat);
        $breakDiff = max(0, Carbon::now()->diffInSeconds($start));
        $totalBreak = ($presensi->total_istirahat_detik ?? 0) + $breakDiff;

        $presensi->update([
            'status' => 'bekerja',
            'jam_selesai_istirahat' => Carbon::now()->toTimeString(),
            'total_istirahat_detik' => $totalBreak,
        ]);

        return response()->json([
            'message' => 'Jam istirahat selesai. Selamat kembali bekerja!',
            'data' => $presensi->fresh(),
        ], 200);
    }
}
