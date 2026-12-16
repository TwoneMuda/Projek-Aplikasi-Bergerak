<?php

namespace App\Http\Controllers;

use App\Http\Requests\UpdatePasswordRequest;
use App\Http\Requests\UpdateProfileRequest;
use App\Http\Resources\UserResource;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class ProfileController extends Controller
{
    /**
     * GET /api/profile — profil user yang sedang login.
     */
    public function show(Request $request): JsonResponse
    {
        return ApiResponse::success(new UserResource($request->user()), 'Profil berhasil diambil');
    }

    /**
     * PUT /api/profile — ubah nama, email, dan nomor HP sendiri.
     */
    public function update(UpdateProfileRequest $request): JsonResponse
    {
        $user = $request->user();
        $user->update($request->validated());

        return ApiResponse::success(new UserResource($user), 'Profil berhasil diperbarui');
    }

    /**
     * PUT /api/profile/password — ganti password setelah cek password saat ini.
     */
    public function updatePassword(UpdatePasswordRequest $request): JsonResponse
    {
        $user = $request->user();

        if (! Hash::check($request->validated('current_password'), $user->password)) {
            return ApiResponse::error('Password saat ini salah', 422, [
                'current_password' => ['Password saat ini salah'],
            ]);
        }

        $user->update(['password' => $request->validated('password')]);

        return ApiResponse::success(null, 'Password berhasil diganti');
    }
}
