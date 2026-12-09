<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // 1. Users table: face embedding & enrollment status for Face Recognition AI
        Schema::table('users', function (Blueprint $table) {
            if (!Schema::hasColumn('users', 'face_embedding')) {
                $table->longText('face_embedding')->nullable()->after('face_menengadah');
            }
            if (!Schema::hasColumn('users', 'face_enrolled_at')) {
                $table->timestamp('face_enrolled_at')->nullable()->after('face_embedding');
            }
            if (!Schema::hasColumn('users', 'is_face_registered')) {
                $table->boolean('is_face_registered')->default(false)->after('face_enrolled_at');
            }
        });

        // 2. Employee Requests: additional metadata for uploaded letters/surat
        Schema::table('employee_requests', function (Blueprint $table) {
            if (!Schema::hasColumn('employee_requests', 'attachment_original_name')) {
                $table->string('attachment_original_name')->nullable()->after('attachment');
            }
            if (!Schema::hasColumn('employee_requests', 'attachment_size')) {
                $table->unsignedBigInteger('attachment_size')->nullable()->after('attachment_original_name');
            }
        });

        // 3. Presensis table: face matching similarity scores
        Schema::table('presensis', function (Blueprint $table) {
            if (!Schema::hasColumn('presensis', 'similarity_masuk')) {
                $table->decimal('similarity_masuk', 5, 2)->nullable()->after('foto_masuk');
            }
            if (!Schema::hasColumn('presensis', 'similarity_pulang')) {
                $table->decimal('similarity_pulang', 5, 2)->nullable()->after('foto_pulang');
            }
            if (!Schema::hasColumn('presensis', 'device_info')) {
                $table->string('device_info')->nullable()->after('total_istirahat_detik');
            }
        });

        // 4. Dedicated table for Face Recognition & Detection logs for SI/AI team
        if (!Schema::hasTable('face_recognition_logs')) {
            Schema::create('face_recognition_logs', function (Blueprint $table) {
                $table->id();
                $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
                $table->foreignId('presensi_id')->nullable()->constrained('presensis')->nullOnDelete();
                $table->string('action_type')->default('attendance'); // 'attendance', 'enrollment', 'verification'
                $table->string('image_path')->nullable();
                $table->decimal('similarity_score', 5, 2)->nullable();
                $table->boolean('is_matched')->default(true);
                $table->decimal('confidence', 5, 4)->nullable();
                $table->json('face_landmarks')->nullable();
                $table->string('device_info')->nullable();
                $table->string('ip_address', 45)->nullable();
                $table->timestamps();

                $table->index(['user_id', 'created_at']);
                $table->index(['action_type', 'created_at']);
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('face_recognition_logs');

        Schema::table('presensis', function (Blueprint $table) {
            $table->dropColumn(['similarity_masuk', 'similarity_pulang', 'device_info']);
        });

        Schema::table('employee_requests', function (Blueprint $table) {
            $table->dropColumn(['attachment_original_name', 'attachment_size']);
        });

        Schema::table('users', function (Blueprint $table) {
            $table->dropColumn(['face_embedding', 'face_enrolled_at', 'is_face_registered']);
        });
    }
};
