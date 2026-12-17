<?php

namespace Tests\Feature;

use App\Models\EmployeeRequest;
use App\Models\FaceModel;
use App\Models\FacePhoto;
use App\Models\Presensi;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class RoleFeaturesTest extends TestCase
{
    use RefreshDatabase;

    public function test_all_roles_can_record_and_view_their_own_attendance(): void
    {
        foreach (['hrd', 'karyawan'] as $role) {
            $user = $this->makeUser($role);
            Sanctum::actingAs($user);

            $this->postJson('/api/attendance/check-in')->assertCreated();
            $this->postJson('/api/attendance/check-out')->assertOk();
            $this->getJson('/api/attendance?month='.now()->format('Y-m'))
                ->assertOk()
                ->assertJsonCount(1, 'data');
        }

        $this->assertDatabaseCount('presensis', 2);
    }

    public function test_mobile_user_can_submit_and_view_their_own_request(): void
    {
        $employee = $this->makeUser('karyawan');
        Sanctum::actingAs($employee);

        $response = $this->postJson('/api/requests', [
            'type' => 'cuti',
            'start_date' => now()->addDay()->toDateString(),
            'end_date' => now()->addDays(2)->toDateString(),
            'reason' => 'Keperluan keluarga',
        ])->assertCreated();

        $requestId = $response->json('data.id');
        $this->getJson('/api/requests')
            ->assertOk()
            ->assertJsonPath('data.0.id', $requestId)
            ->assertJsonPath('data.0.status', 'pending');
        $this->assertDatabaseHas('employee_requests', [
            'id' => $requestId,
            'status' => 'pending',
        ]);
    }

    public function test_hrd_can_review_employee_requests_and_employee_cannot_decide_them(): void
    {
        $employee = $this->makeUser('karyawan');
        $hrd = $this->makeUser('hrd');
        $employeeRequest = EmployeeRequest::create([
            'user_id' => $employee->id,
            'type' => 'cuti',
            'start_date' => now()->addDay()->toDateString(),
            'end_date' => now()->addDay()->toDateString(),
            'reason' => 'Keperluan keluarga',
        ]);
        $rejectedRequest = EmployeeRequest::create([
            'user_id' => $employee->id,
            'type' => 'lembur',
            'start_date' => now()->toDateString(),
            'end_date' => now()->toDateString(),
            'start_time' => '17:00',
            'end_time' => '19:00',
            'reason' => 'Penyelesaian pekerjaan',
        ]);

        Sanctum::actingAs($employee);
        $this->getJson('/api/requests')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.user_id', $employee->id);
        $this->patchJson("/api/requests/{$employeeRequest->id}/decision", [
            'status' => 'approved',
        ])->assertForbidden();

        Sanctum::actingAs($hrd);
        $this->getJson('/api/requests')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.user.name', $employee->name);
        $this->patchJson("/api/requests/{$employeeRequest->id}/decision", [
            'status' => 'approved',
            'reviewer_note' => 'Disetujui.',
        ])->assertOk()
            ->assertJsonPath('data.status', 'approved')
            ->assertJsonPath('data.reviewer_note', 'Disetujui.');
        $this->patchJson("/api/requests/{$rejectedRequest->id}/decision", [
            'status' => 'rejected',
            'reviewer_note' => 'Mohon ajukan kembali dengan detail.',
        ])->assertOk()
            ->assertJsonPath('data.status', 'rejected')
            ->assertJsonPath('data.reviewer_note', 'Mohon ajukan kembali dengan detail.');

        $this->assertDatabaseHas('employee_requests', [
            'id' => $employeeRequest->id,
            'status' => 'approved',
            'reviewed_by' => $hrd->id,
        ]);
        $this->assertDatabaseHas('employee_requests', [
            'id' => $rejectedRequest->id,
            'status' => 'rejected',
            'reviewed_by' => $hrd->id,
        ]);
    }

    public function test_hrd_dashboard_returns_employee_attendance_request_and_notification_summaries(): void
    {
        $hrd = $this->makeUser('hrd');
        $employee = $this->makeUser('karyawan');
        $inactiveEmployee = $this->makeUser('karyawan');
        $inactiveEmployee->update(['is_active' => false]);

        Presensi::create([
            'user_id' => $employee->id,
            'tanggal' => today()->toDateString(),
            'jam_masuk' => '08:00:00',
        ]);
        Presensi::create([
            'user_id' => $hrd->id,
            'tanggal' => today()->toDateString(),
            'jam_masuk' => '08:00:00',
        ]);
        EmployeeRequest::create([
            'user_id' => $employee->id,
            'type' => 'cuti',
            'start_date' => today()->toDateString(),
            'end_date' => today()->toDateString(),
            'reason' => 'Cuti',
            'status' => 'approved',
        ]);
        EmployeeRequest::create([
            'user_id' => $employee->id,
            'type' => 'sakit',
            'start_date' => today()->toDateString(),
            'end_date' => today()->toDateString(),
            'reason' => 'Sakit',
            'status' => 'approved',
        ]);
        EmployeeRequest::create([
            'user_id' => $employee->id,
            'type' => 'izin',
            'start_date' => today()->toDateString(),
            'end_date' => today()->toDateString(),
            'reason' => 'Izin',
        ]);

        $weekIndex = intdiv(today()->day - 1, 7);
        $expectedWeek = 'M'.($weekIndex + 1);

        Sanctum::actingAs($hrd);
        $this->getJson('/api/hrd/dashboard')
            ->assertOk()
            ->assertJsonPath('data.summary.employee_count', 1)
            ->assertJsonPath('data.summary.present_count', 1)
            ->assertJsonPath('data.summary.attendance_rate', 100)
            ->assertJsonPath('data.summary.active_cuti_count', 1)
            ->assertJsonPath('data.summary.active_sakit_count', 1)
            ->assertJsonPath('data.summary.pending_request_count', 1)
            ->assertJsonPath('data.summary.monthly_attendance_count', 1)
            ->assertJsonPath('data.summary.monthly_request_count', 3)
            ->assertJsonPath('data.notifications.0.user.name', $employee->name)
            ->assertJsonPath('data.employee_statuses.0.id', $employee->id)
            ->assertJsonPath('data.employee_statuses.0.status', 'hadir')
            ->assertJsonPath("data.weekly_attendance.{$weekIndex}.week", $expectedWeek)
            ->assertJsonPath("data.weekly_attendance.{$weekIndex}.count", 1)
            ->assertJsonPath('data.month', now()->format('Y-m'))
            ->assertJsonPath('data.status_date', today()->toDateString());

        Sanctum::actingAs($employee);
        $this->getJson('/api/hrd/dashboard')->assertForbidden();
    }

    public function test_hrd_dashboard_can_load_a_selected_month_and_validates_the_month_format(): void
    {
        $hrd = $this->makeUser('hrd');
        $employee = $this->makeUser('karyawan');
        $employeeOnLeave = $this->makeUser('karyawan');
        $previousMonth = now()->subMonth();
        $statusDate = $previousMonth->copy()->startOfMonth()->addDays(5);
        Presensi::create([
            'user_id' => $employee->id,
            'tanggal' => $previousMonth->copy()->startOfMonth()->toDateString(),
            'jam_masuk' => '08:00:00',
        ]);
        EmployeeRequest::create([
            'user_id' => $employeeOnLeave->id,
            'type' => 'sakit',
            'start_date' => $statusDate->toDateString(),
            'end_date' => $statusDate->toDateString(),
            'reason' => 'Sakit',
            'status' => 'approved',
        ]);
        Sanctum::actingAs($hrd);

        $this->getJson('/api/hrd/dashboard?month='.$previousMonth->format('Y-m').'&date='.$statusDate->toDateString())
            ->assertOk()
            ->assertJsonPath('data.summary.monthly_attendance_count', 1)
            ->assertJsonPath('data.month', $previousMonth->format('Y-m'))
            ->assertJsonPath('data.status_date', $statusDate->toDateString())
            ->assertJsonFragment([
                'id' => $employeeOnLeave->id,
                'status' => 'sakit',
            ]);

        $this->getJson('/api/hrd/dashboard?month=invalid')->assertUnprocessable();
        $this->getJson('/api/hrd/dashboard?date=invalid')->assertUnprocessable();
    }

    public function test_admin_management_and_approval_are_not_exposed_on_mobile_api(): void
    {
        $employee = $this->makeUser('karyawan');
        Sanctum::actingAs($employee);

        $this->getJson('/api/admin/users')->assertNotFound();
        $this->patchJson('/api/admin/requests/1/decision', [
            'status' => 'approved',
        ])->assertNotFound();
    }

    public function test_authenticated_user_can_update_their_profile(): void
    {
        $user = $this->makeUser('karyawan');
        Sanctum::actingAs($user);

        $this->putJson('/api/profile', [
            'name' => 'Updated Employee',
            'email' => $user->email,
        ])->assertOk()
            ->assertJsonPath('data.name', 'Updated Employee');

        $this->assertDatabaseHas('users', [
            'id' => $user->id,
            'name' => 'Updated Employee',
        ]);
    }

    public function test_user_can_upload_pdf_attachment_for_employee_request(): void
    {
        Storage::fake('public');
        $user = $this->makeUser('karyawan');
        Sanctum::actingAs($user);

        $file = UploadedFile::fake()->create('surat_izin.pdf', 500, 'application/pdf');

        $response = $this->post('/api/requests', [
            'type' => 'izin',
            'start_date' => now()->addDay()->toDateString(),
            'end_date' => now()->addDay()->toDateString(),
            'reason' => 'Periksa dokter',
            'attachment' => $file,
        ], ['Accept' => 'application/json'])->assertCreated();

        $this->assertNotNull($response->json('data.attachment'));
        $this->assertStringContainsString('surat-izin', (string) $response->json('data.attachment'));
        $this->assertSame('surat_izin.pdf', $response->json('data.attachment_original_name'));
        $this->assertGreaterThan(0, (int) $response->json('data.attachment_size'));
        $this->assertNotNull($response->json('data.attachment_url'));
        Storage::disk('public')->assertExists($response->json('data.attachment'));
    }

    public function test_user_can_upload_profile_avatar(): void
    {
        Storage::fake('public');
        $user = $this->makeUser('hrd');
        Sanctum::actingAs($user);

        $avatar = UploadedFile::fake()->image('profile.png', 100, 100);

        $response = $this->post('/api/profile/avatar', [
            'avatar' => $avatar,
        ], ['Accept' => 'application/json'])->assertOk();

        $this->assertNotNull($response->json('avatar_url'));
        $path = $response->json('data.avatar');
        $this->assertNotNull($path);
        Storage::disk('public')->assertExists($path);
    }

    public function test_user_can_load_their_avatar_through_the_cors_enabled_api(): void
    {
        Storage::fake('public');
        $user = $this->makeUser('karyawan');
        $path = UploadedFile::fake()->image('profile.png', 100, 100)
            ->store('avatars', 'public');
        $user->update(['avatar' => $path]);
        Sanctum::actingAs($user);

        $this->withHeader('Origin', 'http://localhost:5177')
            ->get('/api/profile/avatar')
            ->assertOk()
            ->assertHeader('Access-Control-Allow-Origin', '*')
            ->assertHeader('Content-Type', 'image/png');
    }

    public function test_employee_profile_and_avatar_updates_propagate_to_hrd_and_admin_views(): void
    {
        Storage::fake('public');

        $admin = $this->makeUser('admin');
        $hrd = $this->makeUser('hrd');
        $employee = $this->makeUser('karyawan');

        EmployeeRequest::create([
            'user_id' => $employee->id,
            'type' => 'izin',
            'start_date' => now()->toDateString(),
            'end_date' => now()->toDateString(),
            'reason' => 'Urusan keluarga',
        ]);

        Sanctum::actingAs($employee);
        $this->putJson('/api/profile', [
            'name' => 'Karyawan Baru',
            'email' => $employee->email,
            'phone' => '081234567899',
            'address' => 'Yogyakarta Baru',
        ])->assertOk();

        $avatar = UploadedFile::fake()->image('new_avatar.png', 120, 120);
        $avatarRes = $this->post('/api/profile/avatar', [
            'avatar' => $avatar,
        ], ['Accept' => 'application/json'])->assertOk();
        $avatarUrl = $avatarRes->json('avatar_url');
        $this->assertNotNull($avatarUrl);

        Sanctum::actingAs($hrd);
        $this->getJson('/api/hrd/dashboard')
            ->assertOk()
            ->assertJsonPath('data.employee_statuses.0.name', 'Karyawan Baru')
            ->assertJsonPath('data.employee_statuses.0.avatar_url', $avatarUrl)
            ->assertJsonPath('data.notifications.0.user.avatar_url', $avatarUrl);

        $this->getJson('/api/requests')
            ->assertOk()
            ->assertJsonPath('data.0.user.name', 'Karyawan Baru')
            ->assertJsonPath('data.0.user.avatar_url', $avatarUrl);

        $this->actingAs($admin)
            ->get('/admin/karyawan')
            ->assertOk()
            ->assertSee('Karyawan Baru')
            ->assertSee($avatarUrl, false);

        $this->actingAs($admin)
            ->get("/admin/karyawan/{$employee->id}")
            ->assertOk()
            ->assertSee('Karyawan Baru')
            ->assertSee($avatarUrl, false);

        $this->actingAs($admin)
            ->get('/admin/monitoring')
            ->assertOk()
            ->assertSee($avatarUrl, false);

        $this->actingAs($admin)
            ->get('/admin/laporan')
            ->assertOk()
            ->assertSee($avatarUrl, false);
    }

    public function test_face_model_many_to_many_relationships_work(): void
    {
        $employee = $this->makeUser('karyawan');
        $photo = FacePhoto::create([
            'user_id' => $employee->id,
            'person_name' => $employee->name,
            'pose' => 'front',
            'image_path' => '1_User/front_test.jpg',
            'quality_score' => 120.5,
            'source' => 'api',
        ]);
        $model = FaceModel::create([
            'model_version' => 'deepface-facenet512-test',
            'arch' => 'Facenet512',
            'num_classes' => 1,
            'label_map' => json_encode([(string) $employee->id => $employee->name]),
            'threshold' => 0.65,
        ]);

        $model->users()->attach($employee->id, [
            'label_index' => 0,
            'photo_count' => 1,
        ]);
        $model->photos()->attach($photo->id, [
            'split' => 'gallery',
        ]);

        $this->assertCount(1, $model->fresh()->users);
        $this->assertCount(1, $model->fresh()->photos);
        $this->assertCount(1, $employee->fresh()->faceModels);
        $this->assertCount(1, $photo->fresh()->models);
    }

    public function test_request_attachment_endpoint_allows_hrd_and_owner_and_blocks_other_employees(): void
    {
        Storage::fake('public');
        Storage::disk('public')->put('attachments/surat_izin.pdf', '%PDF-1.4 sample');

        $owner = $this->makeUser('karyawan');
        $other = $this->makeUser('karyawan');
        $hrd = $this->makeUser('hrd');

        $employeeRequest = EmployeeRequest::create([
            'user_id' => $owner->id,
            'type' => 'izin',
            'start_date' => today()->toDateString(),
            'end_date' => today()->toDateString(),
            'reason' => 'Urusan keluarga',
            'attachment' => 'attachments/surat_izin.pdf',
            'attachment_original_name' => 'surat_izin.pdf',
        ]);

        Sanctum::actingAs($hrd);
        $this->get('/api/requests/'.$employeeRequest->id.'/attachment')->assertOk();

        Sanctum::actingAs($owner);
        $this->get('/api/requests/'.$employeeRequest->id.'/attachment')->assertOk();

        Sanctum::actingAs($other);
        $this->get('/api/requests/'.$employeeRequest->id.'/attachment')->assertForbidden();
    }

    public function test_hrd_attendance_is_evaluated_against_session_and_visible_in_admin_web(): void
    {
        $admin = $this->makeUser('admin');
        $hrd = $this->makeUser('hrd');
        $hrd->update(['name' => 'HRD Hadir']);

        $this->travelTo(today()->setTime(8, 15, 0));
        Sanctum::actingAs($hrd);
        $this->postJson('/api/attendance/check-in')
            ->assertCreated()
            ->assertJsonPath('data.is_late', true)
            ->assertJsonPath('data.late_minutes', 15);

        $this->travelTo(today()->setTime(17, 30, 0));
        $this->postJson('/api/attendance/check-out')
            ->assertOk()
            ->assertJsonPath('data.is_overtime', true)
            ->assertJsonPath('data.overtime_minutes', 30);

        $this->actingAs($admin);
        $this->get('/admin/monitoring')->assertOk()->assertSee('HRD Hadir');
        $this->get('/admin/laporan')->assertOk()->assertSee('HRD Hadir');
        $this->get('/admin/karyawan')->assertOk()->assertSee('HRD Hadir');
    }

    public function test_user_avatar_endpoint_allows_hrd_and_owner_and_blocks_other_employees(): void
    {
        Storage::fake('public');
        Storage::disk('public')->put('avatars/hrd_photo.jpg', 'hrd-avatar-bytes');
        Storage::disk('public')->put('avatars/emp_photo.jpg', 'emp-avatar-bytes');

        $hrd = $this->makeUser('hrd');
        $hrd->update(['avatar' => 'avatars/hrd_photo.jpg']);

        $employee = $this->makeUser('karyawan');
        $employee->update(['avatar' => 'avatars/emp_photo.jpg']);

        $otherEmployee = $this->makeUser('karyawan');

        Sanctum::actingAs($hrd);
        $this->get('/api/users/'.$hrd->id.'/avatar')->assertOk();
        $this->get('/api/users/'.$employee->id.'/avatar')->assertOk();

        Sanctum::actingAs($employee);
        $this->get('/api/users/'.$employee->id.'/avatar')->assertOk();

        Sanctum::actingAs($otherEmployee);
        $this->get('/api/users/'.$employee->id.'/avatar')->assertForbidden();
    }

    public function test_approved_leave_request_populates_attendance_leave_days_blocks_check_in_and_updates_leave_balance(): void
    {
        $this->travelTo(\Carbon\Carbon::create(2026, 5, 10, 9, 0, 0));

        $employee = $this->makeUser('karyawan');
        $hrd = $this->makeUser('hrd');

        $leaveRequest = EmployeeRequest::create([
            'user_id' => $employee->id,
            'type' => 'cuti',
            'start_date' => '2026-05-10',
            'end_date' => '2026-05-12',
            'reason' => 'Acara keluarga',
        ]);

        Sanctum::actingAs($hrd);
        $this->patchJson("/api/requests/{$leaveRequest->id}/decision", [
            'status' => 'approved',
        ])->assertOk();

        Sanctum::actingAs($employee);
        $this->getJson('/api/attendance?month=2026-05')
            ->assertOk()
            ->assertJsonPath('leave_days.2026-05-10.type', 'cuti')
            ->assertJsonPath('leave_days.2026-05-11.type', 'cuti')
            ->assertJsonPath('leave_days.2026-05-12.type', 'cuti');

        $this->postJson('/api/attendance/check-in')
            ->assertStatus(422)
            ->assertJsonFragment([
                'message' => 'Anda sedang dalam status cuti yang disetujui pada hari ini sehingga tidak perlu Clock In.',
            ]);

        $this->getJson('/api/requests')
            ->assertOk()
            ->assertJsonPath('leave_balance.annual_quota', 10)
            ->assertJsonPath('leave_balance.used_days', 3)
            ->assertJsonPath('leave_balance.remaining_days', 7);
    }

    public function test_deepface_provider_reports_inconsistent_and_multi_face_rejections_and_rolls_back_admin_face_update(): void
    {
        Storage::fake('public');
        config()->set('services.face_recognition.enabled', true);
        config()->set('services.face_recognition.url', 'http://127.0.0.1:8001');

        \Illuminate\Support\Facades\Http::fake([
            '127.0.0.1:8001/register-batch' => \Illuminate\Support\Facades\Http::response([
                'success' => false,
                'saved' => 0,
                'reason' => 'WAJAH_TIDAK_KONSISTEN',
                'message' => 'Registrasi ditolak: seluruh foto pose harus milik satu orang yang sama (wajah berbeda terdeteksi pada pose: left).',
            ], 200),
            '127.0.0.1:8001/verify' => \Illuminate\Support\Facades\Http::response([
                'success' => false,
                'matched' => false,
                'reason' => 'LEBIH_DARI_SATU_WAJAH',
            ], 200),
        ]);

        $admin = $this->makeUser('admin');
        $employee = $this->makeUser('karyawan');
        $employee->update(['face_depan' => 'faces/original_front.jpg']);
        Storage::disk('public')->put('faces/original_front.jpg', 'orig');

        $this->actingAs($admin);
        $this->put("/admin/karyawan/{$employee->id}", [
            'name' => $employee->name,
            'email' => $employee->email,
            'face_samping_kiri' => UploadedFile::fake()->image('other_person.jpg'),
        ])->assertRedirect()->assertSessionHas('error');

        $this->assertSame('faces/original_front.jpg', $employee->fresh()->face_depan);
        $this->assertNull($employee->fresh()->face_samping_kiri);

        $provider = app(\App\Services\FaceRecognition\DeepFaceRecognitionProvider::class);
        $matched = $provider->verify($employee, UploadedFile::fake()->image('two_faces.jpg'));
        $this->assertFalse($matched);
        $this->assertSame(
            'Terdeteksi lebih dari satu wajah. Pastikan hanya wajah Anda sendiri yang terlihat.',
            $provider->lastVerificationResult()['message']
        );
    }

    private function makeUser(string $role): User
    {
        static $index = 0;
        $index++;

        return User::create([
            'name' => ucfirst($role).' User',
            'email' => "{$role}{$index}@example.com",
            'password' => 'password123',
            'role' => $role,
        ]);
    }
}
