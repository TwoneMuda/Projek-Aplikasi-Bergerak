<?php

namespace App\Http\Controllers;

use App\Http\Requests\LoginRequest;
use App\Http\Requests\RegisterRequest;
use App\Http\Resources\UserResource;
use App\Models\User;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AuthController extends Controller
{
    /**
     * POST /api/register — daftar akun baru, langsung diberi token.
     */
    public function register(RegisterRequest $request): JsonResponse
    {
        $user = User::create($request->validated()); // password otomatis ter-hash oleh cast "hashed"

        return ApiResponse::success([
            'user' => UserResource::make($user),
            'token' => $user->createToken('mobile')->plainTextToken,
        ], 'Registrasi berhasil', 201);
    }

    /**
     * POST /api/login — login dengan email & password.
     */
    public function login(LoginRequest $request): JsonResponse
    {
        $user = User::where('email', $request->email)->first();

        // User dan password dicek dalam satu kondisi agar tidak memberi tahu mana yang salah
        if (! $user || ! Hash::check($request->password, $user->password)) {
            return ApiResponse::error('Email atau password salah', 401);
        }

        return ApiResponse::success([
            'user' => UserResource::make($user),
            'token' => $user->createToken('mobile')->plainTextToken,
        ], 'Login berhasil');
    }

    /**
     * POST /api/logout — hapus token yang sedang dipakai
     * (token di perangkat lain milik user yang sama tetap aktif).
     */
    public function logout(Request $request): JsonResponse
    {
        $request->user()->currentAccessToken()->delete();

        return ApiResponse::success(null, 'Logout berhasil');
    }
}
