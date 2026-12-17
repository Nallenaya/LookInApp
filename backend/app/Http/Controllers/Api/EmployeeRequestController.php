<?php

namespace App\Http\Controllers\Api;

use App\Models\EmployeeRequest;
use Carbon\Carbon;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Storage;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class EmployeeRequestController
{
    public const ANNUAL_CUTI_QUOTA = 12;

    /**
     * Hitung kuota cuti tahunan (12 hari/tahun) berdasarkan cuti yang sudah disetujui (ACC).
     *
     * @return array{annual_quota: int, used_days: int, remaining_days: int, year: int}
     */
    public static function leaveBalanceForUser(int $userId, ?int $year = null): array
    {
        $targetYear = $year ?? now()->year;
        $yearStart = Carbon::create($targetYear, 1, 1)->startOfDay();
        $yearEnd = Carbon::create($targetYear, 12, 31)->startOfDay();
        $usedCutiDays = 0;

        $approvedCuti = EmployeeRequest::query()
            ->where('user_id', $userId)
            ->where('type', 'cuti')
            ->where('status', 'approved')
            ->whereDate('start_date', '<=', $yearEnd->toDateString())
            ->where(fn ($dateQuery) => $dateQuery
                ->whereNull('end_date')
                ->orWhereDate('end_date', '>=', $yearStart->toDateString()))
            ->get(['start_date', 'end_date']);

        foreach ($approvedCuti as $cuti) {
            $start = Carbon::parse($cuti->start_date)->startOfDay()->max($yearStart->copy());
            $end = Carbon::parse($cuti->end_date ?? $cuti->start_date)->startOfDay()->min($yearEnd->copy());
            if ($end->gte($start)) {
                $usedCutiDays += (int) $start->diffInDays($end) + 1;
            }
        }

        return [
            'annual_quota' => self::ANNUAL_CUTI_QUOTA,
            'used_days' => $usedCutiDays,
            'remaining_days' => max(0, self::ANNUAL_CUTI_QUOTA - $usedCutiDays),
            'year' => $targetYear,
        ];
    }

    /**
     * Validasi apakah sisa kuota cuti mencukupi untuk rentang tanggal yang diajukan.
     */
    public static function validateCutiQuota(int $userId, string $startDate, ?string $endDate = null): ?string
    {
        $start = Carbon::parse($startDate)->startOfDay();
        $end = Carbon::parse($endDate ?? $startDate)->startOfDay();
        if ($end->lt($start)) {
            return null;
        }

        for ($year = $start->year; $year <= $end->year; $year++) {
            $yearStart = Carbon::create($year, 1, 1)->startOfDay();
            $yearEnd = Carbon::create($year, 12, 31)->startOfDay();
            $segStart = $start->copy()->max($yearStart);
            $segEnd = $end->copy()->min($yearEnd);
            if ($segEnd->lt($segStart)) {
                continue;
            }

            $requestedDays = (int) $segStart->diffInDays($segEnd) + 1;
            $balance = self::leaveBalanceForUser($userId, $year);
            if ($requestedDays > $balance['remaining_days']) {
                return sprintf(
                    'Sisa kuota cuti tahun %d tidak mencukupi (tersisa %d dari %d hari, pengajuan %d hari).',
                    $year,
                    $balance['remaining_days'],
                    $balance['annual_quota'],
                    $requestedDays
                );
            }
        }

        return null;
    }

    public function index(Request $request)
    {
        $query = EmployeeRequest::query()->with('user:id,name,email,avatar,division,position')->latest();

        if ($request->user()->role === 'hrd') {
            $query->whereHas('user', fn ($userQuery) => $userQuery->where('role', 'karyawan'));
        } else {
            $query->where('user_id', $request->user()->id);
        }

        $balance = self::leaveBalanceForUser($request->user()->id);

        return response()->json([
            'data' => $query->get(),
            'leave_balance' => [
                'annual_quota' => $balance['annual_quota'],
                'used_days' => $balance['used_days'],
                'remaining_days' => $balance['remaining_days'],
            ],
        ]);
    }

    public function store(Request $request)
    {
        if ($request->has('start_time') && is_string($request->start_time) && strlen($request->start_time) > 5) {
            $request->merge(['start_time' => substr($request->start_time, 0, 5)]);
        }
        if ($request->has('end_time') && is_string($request->end_time) && strlen($request->end_time) > 5) {
            $request->merge(['end_time' => substr($request->end_time, 0, 5)]);
        }

        $validated = $request->validate([
            'type' => ['required', Rule::in(['cuti', 'izin', 'sakit', 'lembur'])],
            'start_date' => ['required', 'date'],
            'end_date' => ['nullable', 'date', 'after_or_equal:start_date'],
            'start_time' => ['required_if:type,lembur', 'nullable', 'date_format:H:i'],
            'end_time' => ['required_if:type,lembur', 'nullable', 'date_format:H:i', 'after:start_time'],
            'reason' => ['required', 'string', 'max:2000'],
            'attachment' => ['nullable', 'file', 'mimes:pdf,jpg,jpeg,png', 'max:5120'],
        ]);

        $attachmentPath = null;
        $attachmentOriginalName = null;
        $attachmentSize = null;

        if ($request->hasFile('attachment')) {
            $file = $request->file('attachment');
            $attachmentOriginalName = $file->getClientOriginalName();
            $attachmentSize = $file->getSize();

            $baseName = pathinfo($attachmentOriginalName, PATHINFO_FILENAME);
            $extension = strtolower($file->getClientOriginalExtension() ?: $file->extension() ?: 'bin');
            $safeName = Str::slug($baseName) ?: 'lampiran';
            $storedFilename = sprintf(
                '%s_%d_%s_%s.%s',
                $safeName,
                $request->user()->id,
                now()->format('YmdHis'),
                Str::lower(Str::random(4)),
                $extension
            );

            $attachmentPath = $file->storeAs('attachments', $storedFilename, 'public');
        }

        if ($validated['type'] !== 'lembur') {
            $validated['end_date'] ??= $validated['start_date'];
            $validated['start_time'] = null;
            $validated['end_time'] = null;
        }

        if ($validated['type'] === 'cuti') {
            $quotaError = self::validateCutiQuota(
                $request->user()->id,
                $validated['start_date'],
                $validated['end_date'] ?? $validated['start_date']
            );
            if ($quotaError !== null) {
                return response()->json(['message' => $quotaError], 422);
            }
        }

        $employeeRequest = EmployeeRequest::create([
            ...$validated,
            'attachment' => $attachmentPath,
            'attachment_original_name' => $attachmentOriginalName,
            'attachment_size' => $attachmentSize,
            'user_id' => $request->user()->id,
        ]);

        return response()->json([
            'message' => 'Pengajuan berhasil dikirim.',
            'data' => $employeeRequest,
        ], 201);
    }

    public function decide(Request $request, EmployeeRequest $employeeRequest)
    {
        abort_unless($employeeRequest->user()->where('role', 'karyawan')->exists(), 404);

        if ($employeeRequest->status !== 'pending') {
            return response()->json([
                'message' => 'Pengajuan ini sudah diputuskan.',
            ], 422);
        }

        $validated = $request->validate([
            'status' => ['required', Rule::in(['approved', 'rejected'])],
            'reviewer_note' => ['nullable', 'string', 'max:2000'],
        ]);

        if ($validated['status'] === 'approved' && $employeeRequest->type === 'cuti') {
            $quotaError = self::validateCutiQuota(
                $employeeRequest->user_id,
                (string) $employeeRequest->start_date,
                $employeeRequest->end_date ? (string) $employeeRequest->end_date : null
            );
            if ($quotaError !== null) {
                return response()->json(['message' => $quotaError], 422);
            }
        }

        $employeeRequest->update([
            ...$validated,
            'reviewed_by' => $request->user()->id,
            'reviewed_at' => now(),
        ]);

        $leaveBalance = self::leaveBalanceForUser(
            $employeeRequest->user_id,
            Carbon::parse($employeeRequest->start_date)->year
        );

        return response()->json([
            'message' => 'Keputusan pengajuan tersimpan.',
            'data' => $employeeRequest->fresh()->load('user:id,name,email,avatar,division,position'),
            'leave_balance' => [
                'annual_quota' => $leaveBalance['annual_quota'],
                'used_days' => $leaveBalance['used_days'],
                'remaining_days' => $leaveBalance['remaining_days'],
            ],
        ]);
    }

    public function attachment(Request $request, EmployeeRequest $employeeRequest)
    {
        $user = $request->user();
        abort_unless(
            $user->role === 'hrd' || $employeeRequest->user_id === $user->id,
            403
        );

        $path = $employeeRequest->attachment;
        abort_unless($path && Storage::disk('public')->exists($path), 404);

        return Storage::disk('public')->response(
            $path,
            $employeeRequest->attachment_original_name ?: basename($path)
        );
    }

}
