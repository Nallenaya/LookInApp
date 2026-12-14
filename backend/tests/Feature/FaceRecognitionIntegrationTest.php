<?php

namespace Tests\Feature;

use App\Models\Presensi;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Storage;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class FaceRecognitionIntegrationTest extends TestCase
{
    use RefreshDatabase;

    protected function setUp(): void
    {
        parent::setUp();

        config([
            'services.face_recognition.enabled' => true,
            'services.face_recognition.url' => 'http://127.0.0.1:8001',
            'services.face_recognition.api_key' => 'test-secret',
            'services.face_recognition.timeout' => 10,
        ]);
    }

    public function test_employee_can_enroll_and_remove_face_through_deepface_service(): void
    {
        Http::fake([
            'http://127.0.0.1:8001/register' => Http::response([
                'success' => true,
                'user_id' => 1,
                'saved' => 1,
                'photos' => 1,
                'in_current_model' => true,
                'reason' => 'OK',
            ], 200),
            'http://127.0.0.1:8001/register/*' => Http::response([
                'deleted' => 1,
                'needs_retrain' => false,
            ], 200),
        ]);

        $employee = $this->makeUser('karyawan');
        Sanctum::actingAs($employee);

        $image = UploadedFile::fake()->image('face.jpg', 300, 300);

        $this->post('/api/face/enroll', [
            'pose' => 'front',
            'file' => $image,
        ], ['Accept' => 'application/json'])
            ->assertOk()
            ->assertJsonPath('data.is_face_registered', true);

        $this->assertTrue((bool) $employee->fresh()->is_face_registered);
        $this->assertDatabaseHas('face_recognition_logs', [
            'user_id' => $employee->id,
            'action_type' => 'enrollment',
            'is_matched' => true,
        ]);

        $this->deleteJson('/api/face/enroll')
            ->assertOk()
            ->assertJsonPath('data.is_face_registered', false);

        $this->assertFalse((bool) $employee->fresh()->is_face_registered);
    }

    public function test_check_in_and_check_out_verify_face_against_deepface_and_record_similarity(): void
    {
        Storage::fake('public');
        Http::fake([
            'http://127.0.0.1:8001/verify' => Http::sequence()
                ->push([
                    'success' => true,
                    'matched' => true,
                    'reason' => 'OK',
                    'message' => 'Berhasil presensi (Karyawan Test)',
                    'score' => 0.875,
                    'threshold' => 0.70,
                    'user_id' => 1,
                ], 200)
                ->push([
                    'success' => true,
                    'matched' => true,
                    'reason' => 'OK',
                    'message' => 'Berhasil presensi (Karyawan Test)',
                    'score' => 0.912,
                    'threshold' => 0.70,
                    'user_id' => 1,
                ], 200),
        ]);

        $employee = $this->makeUser('karyawan');
        Sanctum::actingAs($employee);

        $this->post('/api/attendance/check-in', [
            'foto' => UploadedFile::fake()->image('in.jpg', 320, 320),
        ], ['Accept' => 'application/json'])
            ->assertCreated()
            ->assertJsonPath('face_verified', true)
            ->assertJsonPath('similarity', 87.5);

        $this->post('/api/attendance/check-out', [
            'foto' => UploadedFile::fake()->image('out.jpg', 320, 320),
        ], ['Accept' => 'application/json'])
            ->assertOk()
            ->assertJsonPath('face_verified', true)
            ->assertJsonPath('similarity', 91.2);

        $presensi = Presensi::where('user_id', $employee->id)->firstOrFail();
        $this->assertEquals(87.5, (float) $presensi->similarity_masuk);
        $this->assertEquals(91.2, (float) $presensi->similarity_pulang);
        $this->assertDatabaseCount('face_recognition_logs', 2);

        Http::assertSent(fn ($request) => $request->hasHeader('X-Api-Key', 'test-secret'));
    }

    public function test_check_in_rejects_mismatched_face_without_recording_attendance(): void
    {
        Http::fake([
            'http://127.0.0.1:8001/verify' => Http::response([
                'success' => true,
                'matched' => false,
                'reason' => 'OK',
                'message' => 'Wajah tidak cocok dengan Karyawan Test',
                'score' => 0.35,
                'threshold' => 0.70,
                'user_id' => 1,
            ], 200),
        ]);

        $employee = $this->makeUser('karyawan');
        Sanctum::actingAs($employee);

        $this->post('/api/attendance/check-in', [
            'foto' => UploadedFile::fake()->image('wrong.jpg', 320, 320),
        ], ['Accept' => 'application/json'])
            ->assertUnprocessable()
            ->assertJsonPath('reason', 'OK');

        $this->assertDatabaseCount('presensis', 0);
        $this->assertDatabaseHas('face_recognition_logs', [
            'user_id' => $employee->id,
            'action_type' => 'attendance',
            'is_matched' => false,
        ]);
    }

    public function test_check_in_rejects_missing_photo_when_face_verification_is_enabled(): void
    {
        $employee = $this->makeUser('karyawan');
        Sanctum::actingAs($employee);

        $this->postJson('/api/attendance/check-in')->assertUnprocessable();
        $this->assertDatabaseCount('presensis', 0);
    }

    public function test_check_in_returns_503_when_face_service_fails_without_creating_attendance(): void
    {
        Http::fake([
            'http://127.0.0.1:8001/verify' => Http::response([
                'success' => false,
                'reason' => 'MODEL_BELUM_ADA',
                'message' => 'Model DeepFace belum dimuat.',
            ], 200),
        ]);

        $employee = $this->makeUser('karyawan');
        Sanctum::actingAs($employee);

        $this->post('/api/attendance/check-in', [
            'foto' => UploadedFile::fake()->image('in.jpg', 320, 320),
        ], ['Accept' => 'application/json'])
            ->assertStatus(503);

        $this->assertDatabaseCount('presensis', 0);
    }

    public function test_face_detect_returns_alignment_status_from_deepface_service(): void
    {
        Http::fake([
            'http://127.0.0.1:8001/detect-face' => Http::sequence()
                ->push([
                    'aligned' => false,
                    'reason' => 'OFF_CENTER',
                    'message' => 'Geser wajah tepat ke tengah bingkai.',
                ], 200)
                ->push([
                    'aligned' => true,
                    'reason' => 'OK',
                    'message' => 'Wajah tepat di bingkai. Memproses presensi...',
                ], 200),
        ]);

        $employee = $this->makeUser('karyawan');
        Sanctum::actingAs($employee);

        $this->post('/api/attendance/face-detect', [
            'foto' => UploadedFile::fake()->image('frame1.jpg', 320, 320),
        ], ['Accept' => 'application/json'])
            ->assertOk()
            ->assertJsonPath('aligned', false)
            ->assertJsonPath('reason', 'OFF_CENTER');

        $this->post('/api/attendance/face-detect', [
            'foto' => UploadedFile::fake()->image('frame2.jpg', 320, 320),
        ], ['Accept' => 'application/json'])
            ->assertOk()
            ->assertJsonPath('aligned', true)
            ->assertJsonPath('reason', 'OK');
    }

    public function test_check_in_auto_syncs_stored_admin_faces_when_face_service_reports_unregistered(): void
    {
        Storage::fake('public');

        $employee = $this->makeUser('karyawan');
        Storage::disk('public')->put('faces/front.jpg', UploadedFile::fake()->image('front.jpg', 300, 300)->get());
        Storage::disk('public')->put('faces/left.jpg', UploadedFile::fake()->image('left.jpg', 300, 300)->get());
        $employee->forceFill([
            'face_depan' => 'faces/front.jpg',
            'face_samping_kiri' => 'faces/left.jpg',
            'face_samping_kanan' => 'assets/design/face-right.png',
            'is_face_registered' => false,
        ])->save();

        Http::fake([
            'http://127.0.0.1:8001/verify' => Http::sequence()
                ->push([
                    'success' => false,
                    'matched' => false,
                    'reason' => 'WAJAH_BELUM_TERDAFTAR',
                    'message' => 'Wajah akun ini belum didaftarkan.',
                    'score' => null,
                    'threshold' => 0.65,
                    'user_id' => $employee->id,
                ], 200)
                ->push([
                    'success' => true,
                    'matched' => true,
                    'reason' => 'OK',
                    'message' => 'Berhasil presensi (Karyawan Test)',
                    'score' => 0.84,
                    'threshold' => 0.65,
                    'user_id' => $employee->id,
                ], 200),
            'http://127.0.0.1:8001/register-batch' => Http::response([
                'success' => true,
                'user_id' => $employee->id,
                'saved' => 2,
                'photos' => 2,
                'in_current_model' => true,
            ], 200),
        ]);

        Sanctum::actingAs($employee);

        $this->post('/api/attendance/check-in', [
            'foto' => UploadedFile::fake()->image('in.jpg', 320, 320),
        ], ['Accept' => 'application/json'])
            ->assertCreated()
            ->assertJsonPath('face_verified', true)
            ->assertJsonPath('similarity', 84);

        $this->assertTrue((bool) $employee->fresh()->is_face_registered);
        Http::assertSent(fn ($request) => $request->url() === 'http://127.0.0.1:8001/register-batch');
    }

    private function makeUser(string $role): User
    {
        return User::create([
            'name' => 'Karyawan Test',
            'email' => uniqid($role, true).'@example.com',
            'password' => 'password123',
            'role' => $role,
            'is_active' => true,
        ]);
    }
}
