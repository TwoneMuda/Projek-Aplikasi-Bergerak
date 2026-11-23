<?php

namespace App\Http\Requests;

/**
 * Aturan validasi update sama dengan tambah barang (semua field tetap wajib
 * karena PUT mengganti seluruh data). Otorisasi "hanya pemilik" dilakukan di controller.
 */
class UpdateItemRequest extends StoreItemRequest {}
