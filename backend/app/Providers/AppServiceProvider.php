<?php

namespace App\Providers;

use App\Contracts\FaceRecognition\FaceRecognitionProvider;
use App\Services\FaceRecognition\DeepFaceRecognitionProvider;
use Illuminate\Support\ServiceProvider;

class AppServiceProvider extends ServiceProvider
{
    /**
     * Register any application services.
     */
    public function register(): void
    {
        $this->app->singleton(
            FaceRecognitionProvider::class,
            DeepFaceRecognitionProvider::class
        );
    }

    /**
     * Bootstrap any application services.
     */
    public function boot(): void
    {
        //
    }
}
