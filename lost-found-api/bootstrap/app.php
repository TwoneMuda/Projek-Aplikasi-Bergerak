<?php

use App\Support\ApiResponse;
use Illuminate\Auth\AuthenticationException;
use Illuminate\Foundation\Application;
use Illuminate\Foundation\Configuration\Exceptions;
use Illuminate\Foundation\Configuration\Middleware;
use Illuminate\Http\Exceptions\ThrottleRequestsException;
use Illuminate\Http\Request;
use Illuminate\Validation\ValidationException;
use Symfony\Component\HttpKernel\Exception\AccessDeniedHttpException;
use Symfony\Component\HttpKernel\Exception\NotFoundHttpException;

return Application::configure(basePath: dirname(__DIR__))
    ->withRouting(
        web: __DIR__.'/../routes/web.php',
        api: __DIR__.'/../routes/api.php',
        commands: __DIR__.'/../routes/console.php',
        health: '/up',
    )
    ->withMiddleware(function (Middleware $middleware): void {
        //
    })
    ->withExceptions(function (Exceptions $exceptions): void {
        $exceptions->shouldRenderJsonWhen(
            fn (Request $request) => $request->is('api/*') || $request->expectsJson(),
        );

        // Semua error pada route API dikembalikan dengan format { success, message, data }
        $exceptions->render(function (Throwable $e, Request $request) {
            if (! $request->is('api/*')) {
                return null; // route web tetap memakai penanganan bawaan Laravel
            }

            return match (true) {
                $e instanceof ValidationException => ApiResponse::error(
                    'Data yang dikirim tidak valid', 422, $e->errors()
                ),
                $e instanceof AuthenticationException => ApiResponse::error('Silakan login terlebih dahulu', 401),
                $e instanceof AccessDeniedHttpException => ApiResponse::error('Anda tidak memiliki akses untuk aksi ini', 403),
                $e instanceof NotFoundHttpException => ApiResponse::error('Data tidak ditemukan', 404),
                $e instanceof ThrottleRequestsException => ApiResponse::error('Terlalu banyak permintaan, coba lagi beberapa saat lagi', 429),
                default => null, // error lain tetap ditangani bawaan Laravel
            };
        });
    })->create();
