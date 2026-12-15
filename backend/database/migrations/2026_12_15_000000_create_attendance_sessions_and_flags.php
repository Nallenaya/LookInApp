<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('attendance_sessions')) {
            Schema::create('attendance_sessions', function (Blueprint $table) {
                $table->id();
                $table->string('name', 100)->default('Sesi Reguler');
                $table->time('check_in_start')->default('07:00:00');
                $table->time('check_in_end')->default('08:00:00');
                $table->time('check_out_start')->default('16:00:00');
                $table->time('check_out_end')->default('17:00:00');
                $table->boolean('is_active')->default(true);
                $table->foreignId('updated_by')
                    ->nullable()
                    ->constrained('users')
                    ->nullOnDelete();
                $table->timestamps();
            });

            DB::table('attendance_sessions')->insert([
                'name' => 'Sesi Reguler',
                'check_in_start' => '07:00:00',
                'check_in_end' => '08:00:00',
                'check_out_start' => '16:00:00',
                'check_out_end' => '17:00:00',
                'is_active' => true,
                'created_at' => now(),
                'updated_at' => now(),
            ]);
        }

        Schema::table('presensis', function (Blueprint $table) {
            if (! Schema::hasColumn('presensis', 'attendance_session_id')) {
                $table->foreignId('attendance_session_id')
                    ->nullable()
                    ->after('user_id')
                    ->constrained('attendance_sessions')
                    ->nullOnDelete();
            }
            if (! Schema::hasColumn('presensis', 'is_late')) {
                $table->boolean('is_late')->default(false)->after('status');
            }
            if (! Schema::hasColumn('presensis', 'late_minutes')) {
                $table->unsignedInteger('late_minutes')->default(0)->after('is_late');
            }
            if (! Schema::hasColumn('presensis', 'is_overtime')) {
                $table->boolean('is_overtime')->default(false)->after('late_minutes');
            }
            if (! Schema::hasColumn('presensis', 'overtime_minutes')) {
                $table->unsignedInteger('overtime_minutes')->default(0)->after('is_overtime');
            }
            if (! Schema::hasColumn('presensis', 'check_in_status')) {
                $table->string('check_in_status', 30)->nullable()->after('overtime_minutes');
            }
            if (! Schema::hasColumn('presensis', 'check_out_status')) {
                $table->string('check_out_status', 30)->nullable()->after('check_in_status');
            }
        });
    }

    public function down(): void
    {
        Schema::table('presensis', function (Blueprint $table) {
            if (Schema::hasColumn('presensis', 'attendance_session_id')) {
                $table->dropConstrainedForeignId('attendance_session_id');
            }
            foreach ([
                'check_out_status',
                'check_in_status',
                'overtime_minutes',
                'is_overtime',
                'late_minutes',
                'is_late',
            ] as $column) {
                if (Schema::hasColumn('presensis', $column)) {
                    $table->dropColumn($column);
                }
            }
        });

        Schema::dropIfExists('attendance_sessions');
    }
};
