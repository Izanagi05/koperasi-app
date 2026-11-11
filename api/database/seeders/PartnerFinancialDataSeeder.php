<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use App\Models\User;
use App\Models\CashTransaction;
use App\Models\SavingsTransaction;
use App\Models\Member;

class PartnerFinancialDataSeeder extends Seeder
{
    /**
     * Data Awal Real Koperasi Konsumen Desa Peduli Buruh Migran Indramayu
     * Sumber: Dokumen Laporan Posisi Keuangan & Laporan Perhitungan Hasil Usaha per 30 September 2026
     */
    public function run(): void
    {
        $bendahara = User::where('role', 'bendahara')->first()
            ?? User::where('username', 'bendahara')->first()
            ?? User::first();

        // 1. Bersihkan transaksi kas lama agar saldo buku kas tepat match dengan data awal mitra
        CashTransaction::truncate();

        // 2. Tanam Mutasi Buku Kas & Bank (Posisi per 30 September 2026)
        // Kas Tunai: Rp 5.500.000 | Bank: Rp 17.255.000 | Total Kas/Bank: Rp 22.755.000 (Tahun 2025) / Rp 26.566.000 (2026)
        $cashEntries = [
            [
                'reference_number' => 'CSH-AWAL-BANK-2025',
                'type' => 'INCOME',
                'category' => 'SALDO_AWAL_BANK',
                'amount' => 17255000.00,
                'date' => '2025-12-31',
                'description' => 'Saldo Kas di Rekening Bank Koperasi (Tahun Buku 2025)',
                'source' => 'BANK',
                'recipient_or_vendor' => 'Bank BJB / Mandiri Koperasi',
                'recorded_by_user_id' => $bendahara->id,
            ],
            [
                'reference_number' => 'CSH-AWAL-TUNAI-2025',
                'type' => 'INCOME',
                'category' => 'SALDO_AWAL_TUNAI',
                'amount' => 5500000.00,
                'date' => '2025-12-31',
                'description' => 'Saldo Kas Tunai di Brankas Koperasi (Tahun Buku 2025)',
                'source' => 'KAS_TUNAI',
                'recipient_or_vendor' => 'Kasir Bendahara Koperasi',
                'recorded_by_user_id' => $bendahara->id,
            ],
            [
                'reference_number' => 'CSH-2026-DONASI',
                'type' => 'INCOME',
                'category' => 'DONASI_HIBAH',
                'amount' => 754000.00,
                'date' => '2026-05-15',
                'description' => 'Penerimaan Donasi / Hibah Dana Kemitraan Koperasi',
                'source' => 'BANK',
                'recipient_or_vendor' => 'Mitra Peduli Buruh Migran',
                'recorded_by_user_id' => $bendahara->id,
            ],
            [
                'reference_number' => 'CSH-2026-SP-TAMBAHAN',
                'type' => 'INCOME',
                'category' => 'SIMPANAN_POKOK',
                'amount' => 2150000.00,
                'date' => '2026-06-10',
                'description' => 'Kenaikan Simpanan Pokok Anggota Baru Berjalan 2026 (Rp18.340.000 ke Rp20.490.000)',
                'source' => 'BANK',
                'recipient_or_vendor' => 'Anggota Koperasi Baru',
                'recorded_by_user_id' => $bendahara->id,
            ],
            [
                'reference_number' => 'CSH-2026-SW-TAMBAHAN',
                'type' => 'INCOME',
                'category' => 'SIMPANAN_WAJIB',
                'amount' => 280000.00,
                'date' => '2026-07-01',
                'description' => 'Kenaikan Simpanan Wajib Rutin Anggota Berjalan 2026 (Rp4.415.000 ke Rp4.695.000)',
                'source' => 'BANK',
                'recipient_or_vendor' => 'Anggota Koperasi',
                'recorded_by_user_id' => $bendahara->id,
            ],
            [
                'reference_number' => 'CSH-2026-JASA-SP',
                'type' => 'INCOME',
                'category' => 'BIAYA_ADMINISTRASI',
                'amount' => 735000.00,
                'date' => '2026-09-25',
                'description' => 'Pendapatan Jasa Simpan Pinjam (Partisipasi Bruto Anggota s/d 30 Sept 2026)',
                'source' => 'BANK',
                'recipient_or_vendor' => 'Unit Simpan Pinjam',
                'recorded_by_user_id' => $bendahara->id,
            ],
            [
                'reference_number' => 'CSH-2026-BEBAN-ATK',
                'type' => 'EXPENSE',
                'category' => 'BIAYA_OPERASIONAL_ATK',
                'amount' => 58000.00,
                'date' => '2026-08-14',
                'description' => 'Beban Operasional Usaha: Pembelian ATK & Administrasi Pembukuan',
                'source' => 'KAS_TUNAI',
                'recipient_or_vendor' => 'Toko ATK Karangampel',
                'recorded_by_user_id' => $bendahara->id,
            ],
            [
                'reference_number' => 'CSH-2026-BEBAN-KONSUMSI',
                'type' => 'EXPENSE',
                'category' => 'BIAYA_OPERASIONAL_KONSUMSI',
                'amount' => 50000.00,
                'date' => '2026-09-10',
                'description' => 'Beban Operasional Usaha: Biaya Konsumsi Rapat Koordinasi Pengurus',
                'source' => 'KAS_TUNAI',
                'recipient_or_vendor' => 'Warung Konsumsi Desa',
                'recorded_by_user_id' => $bendahara->id,
            ],
        ];

        foreach ($cashEntries as $entry) {
            CashTransaction::create($entry);
        }

        // 3. Rekonsiliasi Transaksi Simpanan ke Data Riil:
        // Simpanan Pokok: Rp 20.490.000
        // Simpanan Wajib: Rp 4.695.000
        $firstMember = Member::first();
        if ($firstMember) {
            // Bersihkan simpanan seeder lama agar angka neraca simpanan tepat Rp25.185.000
            SavingsTransaction::truncate();

            // Simpanan Pokok Rp 20.490.000
            SavingsTransaction::create([
                'reference_number' => 'SAV-POKOK-MITRA-2026',
                'member_id' => $firstMember->id,
                'type' => 'POKOK',
                'amount' => 20490000.00,
                'status' => 'CONFIRMED',
                'source' => 'BANK',
                'payment_method' => 'TRANSFER_BANK',
                'transaction_date' => '2026-09-30',
                'verified_at' => now(),
                'verified_by_user_id' => $bendahara->id,
                'notes' => 'Rekapitulasi Total Simpanan Pokok Seluruh Anggota s/d 30 September 2026',
                'recorded_by_user_id' => $bendahara->id,
            ]);

            // Simpanan Wajib Rp 4.695.000
            SavingsTransaction::create([
                'reference_number' => 'SAV-WAJIB-MITRA-2026',
                'member_id' => $firstMember->id,
                'type' => 'WAJIB',
                'amount' => 4695000.00,
                'status' => 'CONFIRMED',
                'source' => 'BANK',
                'payment_method' => 'TRANSFER_BANK',
                'transaction_date' => '2026-09-30',
                'verified_at' => now(),
                'verified_by_user_id' => $bendahara->id,
                'notes' => 'Rekapitulasi Total Simpanan Wajib Rutin Seluruh Anggota s/d 30 September 2026',
                'recorded_by_user_id' => $bendahara->id,
            ]);
        }
    }
}

