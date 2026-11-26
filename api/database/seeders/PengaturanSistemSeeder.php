<?php

namespace Database\Seeders;

use Illuminate\Support\Facades\DB;

class PengaturanSistemSeeder extends BaseModularSeeder
{
    public function run(): void
    {
        $adminId = $this->resolveOfficerId('admin', 1);
        $ketuaId = $this->resolveOfficerId('ketua', 8);
        $bendaharaId = $this->resolveOfficerId('bendahara', 16);
        $sekretarisId = $this->resolveOfficerId('sekretaris', 27);

        // 1. Log Audit Ringkas Berbasis Data Resmi DESBUMI
        $logs = [
            [1, 'login', 'sistem', 'users', (string) $adminId, 'Administrator masuk ke sistem koperasi.'],
            [2, 'seed', 'keanggotaan', 'anggota', '48', 'Sinkronisasi 48 data anggota & 5 pengurus resmi DESBUMI (43 aktif, 5 calon menunggu SP).'],
            [3, 'seed', 'simpanan', 'transaksi_simpanan', '171', 'Pencatatan 171 mutasi simpanan resmi Buku DESBUMI Jan–Sep 2025 (Rp 25.185.000).'],
            [4, 'create', 'keuangan', 'transaksi_keuangan', '171', 'Pembukuan kas tunai dari total simpanan anggota Rp 25.185.000.'],
            [5, 'update', 'sistem', 'pengaturan_sistem', '1', 'Penyelarasan profil koperasi & aturan level simpanan pokok.'],
        ];

        DB::table('log_audit')->where('id_log_audit', '>', count($logs))->delete();

        foreach ($logs as [$id, $action, $module, $table, $dataId, $description]) {
            $roleId = $id === 1 || $id === 5 ? 1 : ($id === 2 ? 6 : 5);
            $userId = $roleId === 1 ? $adminId : ($roleId === 6 ? $sekretarisId : $bendaharaId);

            $this->putById('log_audit', 'id_log_audit', [
                'id_log_audit' => $id,
                'id_pengguna' => $userId,
                'id_peran' => $roleId,
                'aksi' => $action,
                'modul' => $module,
                'nama_tabel' => $table,
                'id_data' => $dataId,
                'deskripsi' => $description,
                'data_sebelumnya' => null,
                'data_sesudahnya' => json_encode(['resmi' => true, 'aksi' => $action], JSON_UNESCAPED_UNICODE),
                'alamat_ip' => '127.0.0.1',
                'agen_pengguna' => 'KoperasiDESBUMISeeder/2.0',
                'created_at' => self::CREATED_AT,
                'updated_at' => self::UPDATED_AT,
            ]);
        }

        // 2. Pengaturan Sistem
        $defaultLeveling = json_encode([
            [
                'level' => 0,
                'batas_simpanan_pokok' => 0,
                'label' => 'Calon Anggota',
                'deskripsi' => 'Akses dasar portal, belum memenuhi syarat keanggotaan penuh.'
            ],
            [
                'level' => 1,
                'batas_simpanan_pokok' => 100000,
                'label' => 'Anggota Tingkat 1',
                'deskripsi' => 'Hak suara awal, akses transaksi simpanan pokok dan wajib.'
            ],
            [
                'level' => 2,
                'batas_simpanan_pokok' => 500000,
                'label' => 'Anggota Tingkat 2',
                'deskripsi' => 'Hak pengajuan pinjaman reguler dan program simpanan sukarela.'
            ],
            [
                'level' => 3,
                'batas_simpanan_pokok' => 1000000,
                'label' => 'Anggota Penuh (Level 3)',
                'deskripsi' => 'Hak penuh koperasi, prioritas pinjaman, dan pembagian SHU maksimal.'
            ]
        ], JSON_UNESCAPED_UNICODE);

        $settings = [
            [1, 'nama_koperasi', 'Koperasi Konsumen Desa Peduli Buruh Migran Indramayu', 'teks', 'Nama resmi koperasi yang tampil pada aplikasi.'],
            [2, 'alamat_koperasi', 'Perumahan Wijaya kusuma, Jalan Melati II Blok C1 Nomor 44, Karangampel - Indramayu', 'teks', 'Alamat kantor koperasi.'],
            [3, 'email_koperasi', 'Indramayu@migrantcare.net', 'teks', 'Email kontak resmi koperasi.'],
            [4, 'telepon_koperasi', '+62 813-2385-0043', 'teks', 'Nomor telepon/WhatsApp resmi kantor koperasi.'],
            [5, 'periode_simpanan_wajib', 'bulanan', 'teks', 'Frekuensi pembayaran simpanan wajib.'],
            [6, 'batas_pengajuan_pinjaman', '20000000', 'angka', 'Batas umum pengajuan pinjaman dalam rupiah.'],
            [7, 'verifikasi_transaksi_keuangan', 'true', 'boolean', 'Transaksi tertentu perlu verifikasi sebelum dibukukan.'],
            [8, 'mode_demo', 'true', 'boolean', 'Penanda data demo untuk lingkungan pengembangan.'],
            [9, 'aturan_level_simpanan', $defaultLeveling, 'json', 'Konfigurasi ambang batas nominal Simpanan Pokok untuk Level Akses Keanggotaan 0, 1, 2, dan 3.'],
            [10, 'pinjaman.maksimal_aktif_per_anggota', '1', 'angka', 'Batas maksimal pinjaman dengan status aktif yang dapat dimiliki oleh satu anggota sekaligus.'],
            [11, 'pinjaman.minimal_bulan_keanggotaan', '0', 'angka', 'Masa keanggotaan minimal (dalam bulan) sebelum anggota berhak mengajukan pinjaman baru.'],
            [12, 'unit_usaha.metode_hpp', 'AVERAGE', 'teks', 'Metode kalkulasi HPP dan penilaian stok unit usaha (FIFO atau AVERAGE).'],
            [13, 'aset.tanggal_cutoff_penyusutan', '12-31', 'teks', 'Tanggal cut-off tutup buku untuk perhitungan beban penyusutan inventaris aset tahunan (format MM-DD).'],
            [14, 'shu.persentase_pajak_anggota', '0.00', 'angka', 'Persentase potongan pajak PPh pasal 4 ayat 2 atas penerimaan SHU anggota (%).'],
        ];

        foreach ($settings as [$id, $key, $value, $type, $description]) {
            $this->putById('pengaturan_sistem', 'id_pengaturan', [
                'id_pengaturan' => $id,
                'kunci_pengaturan' => $key,
                'nilai_pengaturan' => $value,
                'tipe_nilai' => $type,
                'deskripsi' => $description,
                'diperbarui_oleh' => $adminId,
                'created_at' => self::CREATED_AT,
                'updated_at' => self::UPDATED_AT,
            ]);
        }
    }
}
