<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (! Schema::hasTable('face_photos')) {
            Schema::create('face_photos', function (Blueprint $table) {
                $table->id();
                $table->unsignedBigInteger('user_id');
                $table->string('person_name', 100)->nullable();
                $table->string('pose', 20)->default('front');
                $table->string('image_path', 191);
                $table->float('quality_score')->nullable();
                $table->string('source', 20)->default('dataset');
                $table->timestamp('created_at')->useCurrent();

                $table->index('user_id', 'idx_fp_user');
                $table->unique('image_path', 'uq_fp_path');
            });
        }

        if (! Schema::hasTable('face_models')) {
            Schema::create('face_models', function (Blueprint $table) {
                $table->id();
                $table->string('model_version', 80);
                $table->string('arch', 30);
                $table->integer('num_classes');
                $table->longText('label_map');
                $table->float('val_acc')->nullable();
                $table->float('test_acc')->nullable();
                $table->float('threshold')->nullable();
                $table->timestamp('created_at')->useCurrent();
            });
        }

        if (! Schema::hasTable('face_verification_logs')) {
            Schema::create('face_verification_logs', function (Blueprint $table) {
                $table->id();
                $table->unsignedBigInteger('user_id');
                $table->unsignedBigInteger('predicted_user_id')->nullable();
                $table->float('score')->nullable();
                $table->float('threshold')->nullable();
                $table->boolean('matched')->default(false);
                $table->string('reason', 40)->default('OK');
                $table->string('source', 20)->default('api');
                $table->timestamp('created_at')->useCurrent();

                $table->index('user_id', 'idx_fvl_user');
                $table->index('created_at', 'idx_fvl_time');
            });
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('face_verification_logs');
        Schema::dropIfExists('face_models');
        Schema::dropIfExists('face_photos');
    }
};
