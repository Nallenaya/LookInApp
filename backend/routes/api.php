<?php

use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\EmployeeRequestController;
use App\Http\Controllers\Api\FaceEnrollmentController;
use App\Http\Controllers\Api\HrdDashboardController;
use App\Http\Controllers\Api\PresensiController;
use App\Http\Controllers\Api\ProfileController;
use Illuminate\Support\Facades\Route;

Route::post('/login', [AuthController::class, 'login']);

// The mobile API is reserved for HRD and employee accounts.
Route::middleware(['auth:sanctum', 'role:hrd,karyawan'])->group(function () {
    Route::post('/logout', [AuthController::class, 'logout']);

    Route::get('/profile', [ProfileController::class, 'show']);
    Route::put('/profile', [ProfileController::class, 'update']);
    Route::get('/profile/avatar', [ProfileController::class, 'avatar']);
    Route::post('/profile/avatar', [ProfileController::class, 'uploadAvatar']);
    Route::get('/users/{user}/avatar', [ProfileController::class, 'userAvatar']);

    Route::get('/face/status', [FaceEnrollmentController::class, 'status']);
    Route::post('/face/enroll', [FaceEnrollmentController::class, 'enroll']);
    Route::delete('/face/enroll', [FaceEnrollmentController::class, 'destroy']);

    Route::get('/hrd/dashboard', HrdDashboardController::class)
        ->middleware('role:hrd');
    Route::get('/attendance', [PresensiController::class, 'index']);
    Route::post('/attendance/face-detect', [PresensiController::class, 'detectFace']);
    Route::post('/attendance/check-in', [PresensiController::class, 'checkIn']);
    Route::post('/attendance/start-break', [PresensiController::class, 'startBreak']);
    Route::post('/attendance/stop-break', [PresensiController::class, 'stopBreak']);
    Route::post('/attendance/check-out', [PresensiController::class, 'checkOut']);
    Route::get('/requests', [EmployeeRequestController::class, 'index']);
    Route::post('/requests', [EmployeeRequestController::class, 'store']);
    Route::get('/requests/{employeeRequest}/attachment', [EmployeeRequestController::class, 'attachment']);
});

Route::middleware(['auth:sanctum', 'role:hrd'])->patch(
    '/requests/{employeeRequest}/decision',
    [EmployeeRequestController::class, 'decide']
);
