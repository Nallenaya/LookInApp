<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('face_model_user')) {
            Schema::create('face_model_user', function (Blueprint $table) {
                $table->id();
                $table->foreignId('face_model_id')
                    ->constrained('face_models')
                    ->cascadeOnDelete();
                $table->foreignId('user_id')
                    ->constrained('users')
                    ->cascadeOnDelete();
                $table->integer('label_index')->nullable();
                $table->unsignedInteger('photo_count')->default(0);
                $table->timestamps();

                $table->unique(['face_model_id', 'user_id'], 'uq_face_model_user');
                $table->index('user_id', 'idx_fmu_user');
            });
        }

        if (! Schema::hasTable('face_model_photo')) {
            Schema::create('face_model_photo', function (Blueprint $table) {
                $table->id();
                $table->foreignId('face_model_id')
                    ->constrained('face_models')
                    ->cascadeOnDelete();
                $table->foreignId('face_photo_id')
                    ->constrained('face_photos')
                    ->cascadeOnDelete();
                $table->string('split', 20)->default('gallery');
                $table->timestamps();

                $table->unique(['face_model_id', 'face_photo_id'], 'uq_face_model_photo');
                $table->index('face_photo_id', 'idx_fmp_photo');
            });
        }

        if (Schema::getConnection()->getDriverName() === 'sqlite') {
            return;
        }

        // Remove any orphan records before adding foreign keys on MySQL/MariaDB.
        if (Schema::hasTable('face_photos')) {
            DB::statement('DELETE FROM face_photos WHERE user_id NOT IN (SELECT id FROM users)');
            if (! $this->hasForeignKey('face_photos', 'face_photos_user_id_foreign')) {
                Schema::table('face_photos', function (Blueprint $table) {
                    $table->foreign('user_id', 'face_photos_user_id_foreign')
                        ->references('id')
                        ->on('users')
                        ->cascadeOnDelete();
                });
            }
        }

        if (Schema::hasTable('face_verification_logs')) {
            DB::statement('DELETE FROM face_verification_logs WHERE user_id NOT IN (SELECT id FROM users)');
            DB::statement('UPDATE face_verification_logs SET predicted_user_id = NULL WHERE predicted_user_id IS NOT NULL AND predicted_user_id NOT IN (SELECT id FROM users)');

            if (! $this->hasForeignKey('face_verification_logs', 'face_verification_logs_user_id_foreign')) {
                Schema::table('face_verification_logs', function (Blueprint $table) {
                    $table->foreign('user_id', 'face_verification_logs_user_id_foreign')
                        ->references('id')
                        ->on('users')
                        ->cascadeOnDelete();
                });
            }
            if (! $this->hasForeignKey('face_verification_logs', 'face_verification_logs_predicted_user_id_foreign')) {
                Schema::table('face_verification_logs', function (Blueprint $table) {
                    $table->index('predicted_user_id', 'idx_fvl_predicted_user');
                    $table->foreign('predicted_user_id', 'face_verification_logs_predicted_user_id_foreign')
                        ->references('id')
                        ->on('users')
                        ->nullOnDelete();
                });
            }
        }

        if (Schema::hasTable('sessions')) {
            DB::statement('DELETE FROM sessions WHERE user_id IS NOT NULL AND user_id NOT IN (SELECT id FROM users)');
            if (! $this->hasForeignKey('sessions', 'sessions_user_id_foreign')) {
                Schema::table('sessions', function (Blueprint $table) {
                    $table->foreign('user_id', 'sessions_user_id_foreign')
                        ->references('id')
                        ->on('users')
                        ->cascadeOnDelete();
                });
            }
        }
    }

    public function down(): void
    {
        if (Schema::getConnection()->getDriverName() !== 'sqlite') {
            if (Schema::hasTable('sessions') && $this->hasForeignKey('sessions', 'sessions_user_id_foreign')) {
                Schema::table('sessions', fn (Blueprint $table) => $table->dropForeign('sessions_user_id_foreign'));
            }
            if (Schema::hasTable('face_verification_logs')) {
                if ($this->hasForeignKey('face_verification_logs', 'face_verification_logs_predicted_user_id_foreign')) {
                    Schema::table('face_verification_logs', function (Blueprint $table) {
                        $table->dropForeign('face_verification_logs_predicted_user_id_foreign');
                        $table->dropIndex('idx_fvl_predicted_user');
                    });
                }
                if ($this->hasForeignKey('face_verification_logs', 'face_verification_logs_user_id_foreign')) {
                    Schema::table('face_verification_logs', fn (Blueprint $table) => $table->dropForeign('face_verification_logs_user_id_foreign'));
                }
            }
            if (Schema::hasTable('face_photos') && $this->hasForeignKey('face_photos', 'face_photos_user_id_foreign')) {
                Schema::table('face_photos', fn (Blueprint $table) => $table->dropForeign('face_photos_user_id_foreign'));
            }
        }

        Schema::dropIfExists('face_model_photo');
        Schema::dropIfExists('face_model_user');
    }

    private function hasForeignKey(string $table, string $constraintName): bool
    {
        $dbName = DB::getDatabaseName();

        return DB::table('information_schema.TABLE_CONSTRAINTS')
            ->where('CONSTRAINT_SCHEMA', $dbName)
            ->where('TABLE_NAME', $table)
            ->where('CONSTRAINT_NAME', $constraintName)
            ->where('CONSTRAINT_TYPE', 'FOREIGN KEY')
            ->exists();
    }
};
