<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('items', function (Blueprint $table) {
            $table->id();

            // Barang ikut terhapus jika user-nya dihapus.
            // Kategori tidak bisa dihapus selama masih dipakai oleh barang.
            $table->foreignId('user_id')->index()->constrained()->cascadeOnDelete();
            $table->foreignId('category_id')->index()->constrained()->restrictOnDelete();

            $table->enum('type', ['lost', 'found']);
            $table->string('title');
            $table->text('description');
            $table->string('location');
            $table->date('date'); // tanggal barang hilang / ditemukan
            $table->string('image')->nullable(); // path gambar di disk "public"
            $table->enum('status', ['open', 'claimed', 'returned'])->default('open');
            $table->timestamps();

            // Mempercepat filter daftar barang
            $table->index(['type', 'status']);
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('items');
    }
};
