<?php

namespace App\Support;

use Illuminate\Http\JsonResponse;
use Illuminate\Http\Resources\Json\JsonResource;

class ApiResponse
{
    /**
     * Agar URL dan karakter Unicode tampil apa adanya di JSON.
     */
    private const JSON_FLAGS = JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE;

    /**
     * Response sukses dengan format { success, message, data }.
     *
     * Jika $data berupa API Resource (single / collection / pagination), resource
     * dirender dulu supaya meta & links pagination berada di level teratas,
     * bukan tersembunyi di dalam "data".
     */
    public static function success(mixed $data = null, string $message = 'Berhasil', int $status = 200): JsonResponse
    {
        $payload = $data instanceof JsonResource
            ? $data->toResponse(request())->getData(true)
            : ['data' => $data];

        // Operator + menjaga urutan: success & message selalu di paling depan
        return response()->json(['success' => true, 'message' => $message] + $payload, $status, [], self::JSON_FLAGS);
    }

    /**
     * Response gagal dengan format yang sama.
     *
     * @param  mixed  $data  Detail tambahan, misalnya pesan error per field saat validasi gagal
     */
    public static function error(string $message, int $status = 400, mixed $data = null): JsonResponse
    {
        return response()->json([
            'success' => false,
            'message' => $message,
            'data' => $data,
        ], $status, [], self::JSON_FLAGS);
    }
}
