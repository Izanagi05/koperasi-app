<?php

namespace Database\Seeders;

use Illuminate\Support\Facades\DB;

class UnitUsahaSeeder extends BaseModularSeeder
{
    public function run(): void
    {
        // Bersihkan transaksi & katalog dummy unit usaha (sisakan master kategori barang)
        if (\Illuminate\Support\Facades\Schema::hasTable('mutasi_stok')) {
            DB::table('mutasi_stok')->delete();
        }
        DB::table('detail_pembelian_barang')->delete();
        DB::table('detail_penjualan_barang')->delete();
        DB::table('pembelian_barang')->delete();
        DB::table('penjualan_barang')->delete();
        DB::table('barang')->delete();

        // 1. Kategori Barang (Master)
        $categories = [
            [1, 'Beras dan Pangan Pokok'],
            [2, 'Sembako'],
            [3, 'Minuman'],
            [4, 'Pertanian'],
            [5, 'Kebutuhan Rumah Tangga'],
        ];

        foreach ($categories as [$id, $name]) {
            $this->putById('kategori_barang', 'id_kategori_barang', [
                'id_kategori_barang' => $id,
                'nama' => $name,
            ]);
        }
    }
}
