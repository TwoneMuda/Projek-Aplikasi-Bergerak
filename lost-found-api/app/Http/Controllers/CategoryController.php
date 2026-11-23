<?php

namespace App\Http\Controllers;

use App\Http\Resources\CategoryResource;
use App\Models\Category;
use App\Support\ApiResponse;
use Illuminate\Http\JsonResponse;

class CategoryController extends Controller
{
    /**
     * GET /api/categories — daftar semua kategori (publik).
     */
    public function index(): JsonResponse
    {
        // Urut sesuai id supaya kategori "Lainnya" tetap di urutan terakhir
        $categories = Category::orderBy('id')->get();

        return ApiResponse::success(CategoryResource::collection($categories), 'Data kategori berhasil diambil');
    }
}
