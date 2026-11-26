<?php

namespace Database\Seeders;

use Illuminate\Support\Facades\DB;

class ShuSeeder extends BaseModularSeeder
{
    public function run(): void
    {
        $sekretarisId = $this->resolveOfficerId('sekretaris', 27);
        $ketuaId = $this->resolveOfficerId('ketua', 8);

        // Bersihkan seluruh hasil/periode SHU dummy; pertahankan master skema SHU AD/ART Notaris
        DB::table('pembayaran_shu')->delete();
        DB::table('detail_hasil_shu')->delete();
        DB::table('hasil_shu_penerima')->delete();
        DB::table('hasil_alokasi_shu')->delete();
        DB::table('periode_shu')->delete();
        DB::table('komponen_skema_shu')->delete();
        DB::table('skema_shu')->delete();

        $year = 2026;
        $approvedAt = '2026-01-20 09:00:00';

        $this->putById('skema_shu', 'id_skema_shu', [
            'id_skema_shu' => 1,
            'nama_skema' => 'Skema SHU AD/ART Notaris Tahun Buku 2026',
            'tahun_buku' => $year,
            'versi' => 1,
            'status' => 'disetujui',
            'dibuat_oleh' => $sekretarisId,
            'disetujui_oleh' => $ketuaId,
            'disetujui_pada' => $approvedAt,
            'created_at' => "{$year}-01-15 08:00:00",
            'updated_at' => $approvedAt,
        ]);

        // Komponen Skema SHU Sesuai Akta Notaris (Total 100%)
        $components = [
            [1, null, 'CADANGAN', 'Dana Cadangan', '20.00', 'tetap', 'dana', null, 1],
            [2, null, 'ANGGOTA', 'Jasa Anggota', '50.00', 'tetap', 'anggota', null, 2],
            [3, null, 'PENGURUS_PENGAWAS', 'Bagian Pengurus dan Pengawas', '15.00', 'per_peran', 'pengurus_pengawas', null, 3],
            [4, null, 'KARYAWAN', 'Bagian Karyawan', '5.00', 'tetap', 'karyawan', null, 4],
            [5, null, 'SOSIAL', 'Dana Sosial', '5.00', 'tetap', 'dana', null, 5],
            [6, null, 'PENDIDIKAN', 'Dana Pendidikan', '2.50', 'tetap', 'dana', null, 6],
            [7, null, 'PEMBANGUNAN', 'Dana Pembangunan Wilayah Kerja', '2.50', 'tetap', 'dana', null, 7],
            [8, 2, 'ANGGOTA_SIMPANAN', 'Jasa Simpanan (Modal)', '50.00', 'simpanan', 'anggota', null, 1],
            [9, 2, 'ANGGOTA_PINJAMAN', 'Jasa Pinjaman Anggota', '25.00', 'jasa_pinjaman', 'anggota', null, 2],
            [10, 2, 'ANGGOTA_PEMBELIAN', 'Jasa Transaksi Pembelian', '25.00', 'pembelian', 'anggota', null, 3],
            [11, 3, 'PENGURUS', 'Bagian Pengurus', '66.67', 'per_peran', 'pengurus', 4, 1],
            [12, 3, 'PENGAWAS', 'Bagian Pengawas', '33.33', 'per_peran', 'pengawas', 7, 2],
        ];

        foreach ($components as [$id, $parentId, $code, $name, $percentage, $basis, $receiverType, $roleId, $order]) {
            $this->putById('komponen_skema_shu', 'id_komponen', [
                'id_komponen' => $id,
                'id_skema_shu' => 1,
                'id_komponen_induk' => $parentId,
                'kode_komponen' => $code,
                'nama_komponen' => $name,
                'persentase' => $percentage,
                'dasar_perhitungan' => $basis,
                'jenis_penerima' => $receiverType,
                'id_peran' => $roleId,
                'urutan' => $order,
            ]);
        }
    }
}
