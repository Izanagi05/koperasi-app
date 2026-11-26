<?php

namespace Database\Seeders;

use Illuminate\Support\Facades\DB;

class PinjamanSeeder extends BaseModularSeeder
{
    public function run(): void
    {
        // Bersihkan seluruh data pinjaman dummy (menunggu pengajuan riil anggota/pengurus)
        DB::table('detail_pembayaran_pinjaman')->delete();
        DB::table('pembayaran_pinjaman')->delete();
        DB::table('angsuran_pinjaman')->delete();
        DB::table('periode_pinjaman')->delete();
        DB::table('pencairan_pinjaman')->delete();
        DB::table('pinjaman')->delete();

        // 1. Master Jenis Pinjaman Aktif
        $types = [
            1 => [
                'nama' => 'Pinjaman Reguler',
                'minimal' => '500000.00',
                'maksimal' => '10000000.00',
                'admin' => '30000.00',
                'periode' => 3,
                'min_tenor' => 1,
                'max_tenor' => 12,
                'jasa' => '1.00',
                'denda' => '0.00',
                'status' => 'aktif',
            ],
            2 => [
                'nama' => 'Pinjaman Penutup SP',
                'minimal' => '500000.00',
                'maksimal' => '1000000.00',
                'admin' => '20000.00',
                'periode' => 3,
                'min_tenor' => 1,
                'max_tenor' => 24,
                'jasa' => '1.50',
                'denda' => '0.00',
                'status' => 'aktif',
            ],
            3 => [
                'nama' => 'Pinjaman Modal Usaha Mikro',
                'minimal' => '2000000.00',
                'maksimal' => '25000000.00',
                'admin' => '50000.00',
                'periode' => 6,
                'min_tenor' => 3,
                'max_tenor' => 36,
                'jasa' => '1.25',
                'denda' => '10000.00',
                'status' => 'aktif',
            ],
            4 => [
                'nama' => 'Pinjaman Darurat Kesejahteraan',
                'minimal' => '300000.00',
                'maksimal' => '3000000.00',
                'admin' => '15000.00',
                'periode' => 1,
                'min_tenor' => 1,
                'max_tenor' => 6,
                'jasa' => '0.50',
                'denda' => '0.00',
                'status' => 'aktif',
            ],
        ];

        foreach ($types as $id => $type) {
            $this->putById('jenis_pinjaman', 'id_jenis_pinjaman', [
                'id_jenis_pinjaman' => $id,
                'nama' => $type['nama'],
                'minimal_pinjaman' => $type['minimal'],
                'maksimal_pinjaman' => $type['maksimal'],
                'biaya_administrasi' => $type['admin'],
                'periode_biaya_bulan' => $type['periode'],
                'minimal_tenor' => $type['min_tenor'] ?? 1,
                'maksimal_tenor' => $type['max_tenor'] ?? 12,
                'persentase_jasa' => $type['jasa'] ?? 0.00,
                'denda_keterlambatan' => $type['denda'] ?? 0.00,
                'status' => $type['status'],
            ]);
        }
    }
}
