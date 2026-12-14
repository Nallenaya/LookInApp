<?php

namespace App\Http\Controllers\Api;

use App\Models\EmployeeRequest;
use Illuminate\Http\Request;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;

class EmployeeRequestController
{
    public function index(Request $request)
    {
        $query = EmployeeRequest::query()->with('user:id,name,email,avatar,division,position')->latest();

        if ($request->user()->role === 'hrd') {
            $query->whereHas('user', fn ($userQuery) => $userQuery->where('role', 'karyawan'));
        } else {
            $query->where('user_id', $request->user()->id);
        }

        return response()->json(['data' => $query->get()]);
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

        $employeeRequest->update([
            ...$validated,
            'reviewed_by' => $request->user()->id,
            'reviewed_at' => now(),
        ]);

        return response()->json([
            'message' => 'Keputusan pengajuan tersimpan.',
            'data' => $employeeRequest->fresh()->load('user:id,name,email,avatar,division,position'),
        ]);
    }

}
