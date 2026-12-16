<?php

use App\Http\Controllers\AuthController;
use App\Http\Controllers\CategoryController;
use App\Http\Controllers\ClaimController;
use App\Http\Controllers\FileController;
use App\Http\Controllers\ItemController;
use App\Http\Controllers\ProfileController;
use Illuminate\Support\Facades\Route;

// Publik (tanpa login)
Route::post('/register', [AuthController::class, 'register']);
Route::post('/login', [AuthController::class, 'login'])->middleware('throttle:10,1'); // maks 10 percobaan per menit
Route::get('/categories', [CategoryController::class, 'index']);
Route::get('/files/{path}', [FileController::class, 'show'])->where('path', '.*');
Route::get('/items', [ItemController::class, 'index']);
Route::get('/items/{item}', [ItemController::class, 'show']);

// Wajib login
Route::middleware('auth:sanctum')->group(function () {
    Route::post('/logout', [AuthController::class, 'logout']);

    Route::get('/profile', [ProfileController::class, 'show']);
    Route::put('/profile', [ProfileController::class, 'update']);
    Route::put('/profile/password', [ProfileController::class, 'updatePassword']);

    Route::get('/my-items', [ItemController::class, 'myItems']);
    Route::post('/items', [ItemController::class, 'store']);
    Route::put('/items/{item}', [ItemController::class, 'update']);
    Route::patch('/items/{item}/status', [ItemController::class, 'updateStatus']);
    Route::delete('/items/{item}', [ItemController::class, 'destroy']);

    Route::get('/claims', [ClaimController::class, 'myClaims']);
    Route::get('/items/{item}/claims', [ClaimController::class, 'index']);
    Route::post('/items/{item}/claims', [ClaimController::class, 'store']);
    Route::patch('/claims/{claim}/status', [ClaimController::class, 'updateStatus']);
});
