<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use App\Models\User;
use App\Models\Member;
use App\Models\SavingsTransaction;
use App\Models\Loan;
use App\Models\LoanPeriod;
use App\Models\LoanInstallment;
use App\Models\InstallmentPayment;
use App\Models\CashTransaction;
use App\Models\InventoryItem;
use App\Models\AuditLog;

class FinancialAndMemberSeeder extends Seeder
{
    public function run(): void
    {
        $ketua = User::where('username', 'ketua')->first();
        $sekretaris = User::where('username', 'sekretaris')->first();
        $bendahara = User::where('username', 'bendahara')->first();

        // 1. Tambahan Users Anggota
        $membersData = [
            [
                'username' => 'siti_masitoh',
                'name' => 'Hj. Siti Masitoh',
                'email' => 'siti.masitoh@koperasi.id',
                'phone' => '085698765432',
                'nik' => '3212015509880002',
                'member_number' => 'AGT-2023-001',
                'address' => 'Desa Karanganyar Blok C No. 04, Kec. Pasekan, Indramayu',
                'occupation' => 'Purna PMI Taiwan & Pengusaha Olahan Mangga',
                'birth_date' => '1988-09-15',
                'birth_place' => 'Indramayu',
                'gender' => 'Perempuan',
                'status' => 'ACTIVE',
                'simpanan_pokok_status' => 'PAID_FULL',
                'simpanan_pokok_paid_amount' => 1000000.00,
                'is_loan_unlocked' => true,
            ],
            [
                'username' => 'budi_santoso',
                'name' => 'Budi Santoso',
                'email' => 'budi.santoso@email.com',
                'phone' => '081288990011',
                'nik' => '3212011203850002',
                'member_number' => 'AGT-2024-002',
                'address' => 'Jl. Karangampel Barat No. 12, Indramayu',
                'occupation' => 'Purna PMI & Peternak Bebek Petelur',
                'birth_date' => '1985-03-12',
                'birth_place' => 'Indramayu',
                'gender' => 'Laki-laki',
                'status' => 'ACTIVE',
                'simpanan_pokok_status' => 'PAID_FULL',
                'simpanan_pokok_paid_amount' => 1000000.00,
                'is_loan_unlocked' => true,
            ],
            [
                'username' => 'hendra_kusuma',
                'name' => 'Hendra Kusuma',
                'email' => 'hendra.k@email.com',
                'phone' => '081277665544',
                'nik' => '3212022407880003',
                'member_number' => 'AGT-2024-003',
                'address' => 'Desa Dadap RT 05/01, Juntinyuat, Indramayu',
                'occupation' => 'Nelayan & Pengolah Ikan Asin',
                'birth_date' => '1988-07-24',
                'birth_place' => 'Indramayu',
                'gender' => 'Laki-laki',
                'status' => 'ACTIVE',
                'simpanan_pokok_status' => 'PAID_FULL',
                'simpanan_pokok_paid_amount' => 1000000.00,
                'is_loan_unlocked' => true,
            ],
            [
                'username' => 'joko_purnomo',
                'name' => 'Joko Purnomo',
                'email' => 'joko.purnomo@email.com',
                'phone' => '081344556677',
                'nik' => '3212031505910004',
                'member_number' => 'CALON-2026-004',
                'address' => 'Desa Segeran Kidul, Juntinyuat, Indramayu',
                'occupation' => 'Calon Pekerja Migran (CPMI)',
                'birth_date' => '1991-05-15',
                'birth_place' => 'Indramayu',
                'gender' => 'Laki-laki',
                'status' => 'PENDING_VERIFICATION',
                'simpanan_pokok_status' => 'UNPAID',
                'simpanan_pokok_paid_amount' => 0.00,
                'is_loan_unlocked' => false,
            ],
            [
                'username' => 'rina_kartika',
                'name' => 'Rina Kartika',
                'email' => 'rina.kartika@email.com',
                'phone' => '085699887766',
                'nik' => '3212046301930005',
                'member_number' => 'CALON-2026-005',
                'address' => 'Komplek Griya Indramayu Blok D-14',
                'occupation' => 'Keluarga PMI Taiwan',
                'birth_date' => '1993-01-23',
                'birth_place' => 'Indramayu',
                'gender' => 'Perempuan',
                'status' => 'PAYMENT_PENDING',
                'simpanan_pokok_status' => 'UNPAID',
                'simpanan_pokok_paid_amount' => 0.00,
                'is_loan_unlocked' => false,
            ],
            [
                'username' => 'dewi_anggraini',
                'name' => 'Dewi Anggraini',
                'email' => 'dewi.a@email.com',
                'phone' => '081299887711',
                'nik' => '3212054508920006',
                'member_number' => 'AGT-2024-006',
                'address' => 'Jl. Pasar Karangampel No. 44, Indramayu',
                'occupation' => 'Purna PMI Hong Kong & Pedagang Busana Muslim',
                'birth_date' => '1992-08-14',
                'birth_place' => 'Indramayu',
                'gender' => 'Perempuan',
                'status' => 'ACTIVE',
                'simpanan_pokok_status' => 'PARTIAL_500K',
                'simpanan_pokok_paid_amount' => 500000.00,
                'is_loan_unlocked' => true,
            ],
        ];

        $createdMembers = [];
        // Ambil member yang sudah ada (Siti Aminah)
        $sitiMember = Member::where('member_number', 'AGT-2024-001')->first();
        if ($sitiMember) {
            $createdMembers['siti'] = $sitiMember;
        }

        foreach ($membersData as $m) {
            $user = User::updateOrCreate(
                ['username' => $m['username']],
                [
                    'name' => $m['name'],
                    'email' => $m['email'],
                    'phone' => $m['phone'],
                    'role' => ($m['status'] === 'ACTIVE') ? 'anggota' : 'calon_anggota',
                    'password' => Hash::make('password123'),
                    'is_active' => true,
                    'must_change_password' => false,
                    'initial_password_hint' => 'password123',
                ]
            );

            $member = Member::updateOrCreate(
                ['member_number' => $m['member_number']],
                [
                    'user_id' => $user->id,
                    'full_name' => $m['name'],
                    'nik' => $m['nik'],
                    'email' => $m['email'],
                    'phone' => $m['phone'],
                    'address' => $m['address'],
                    'occupation' => $m['occupation'],
                    'birth_date' => $m['birth_date'],
                    'birth_place' => $m['birth_place'],
                    'gender' => $m['gender'],
                    'ktp_image_url' => 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=400',
                    'status' => $m['status'],
                    'registration_date' => '2024-02-01',
                    'verified_at' => ($m['status'] !== 'PENDING_VERIFICATION') ? now() : null,
                    'verified_by_user_id' => ($m['status'] !== 'PENDING_VERIFICATION') ? $sekretaris->id : null,
                    'activated_at' => ($m['status'] === 'ACTIVE') ? now() : null,
                    'simpanan_pokok_paid' => ($m['simpanan_pokok_status'] !== 'UNPAID'),
                    'simpanan_pokok_paid_at' => ($m['simpanan_pokok_status'] !== 'UNPAID') ? now() : null,
                    'simpanan_pokok_receipt_number' => ($m['simpanan_pokok_status'] !== 'UNPAID') ? 'KW-SP-' . substr($m['member_number'], -3) : null,
                    'simpanan_pokok_paid_amount' => $m['simpanan_pokok_paid_amount'],
                    'simpanan_pokok_status' => $m['simpanan_pokok_status'],
                    'is_loan_feature_unlocked' => $m['is_loan_unlocked'],
                    'is_legacy_member' => false,
                ]
            );

            $createdMembers[$m['username']] = $member;
        }

        // 2. Transaksi Simpanan (Savings Transactions)
        $savingsSeed = [
            // Siti Aminah (username: anggota) - Anggota Aktif Senior
            ['member' => $createdMembers['siti'] ?? null, 'ref' => 'SAV-2024-001', 'type' => 'POKOK', 'amount' => 1000000.00, 'date' => '2024-01-10', 'method' => 'TRANSFER_BANK', 'notes' => 'Simpanan Pokok Anggota Baru (Lunas 100%)'],
            ['member' => $createdMembers['siti'] ?? null, 'ref' => 'SAV-2024-002', 'type' => 'WAJIB', 'amount' => 300000.00, 'date' => '2024-07-05', 'method' => 'TRANSFER_BANK', 'notes' => 'Akumulasi Simpanan Wajib Semester I 2024 (6 Bulan)'],
            ['member' => $createdMembers['siti'] ?? null, 'ref' => 'SAV-2024-003', 'type' => 'WAJIB', 'amount' => 300000.00, 'date' => '2025-01-05', 'method' => 'TRANSFER_BANK', 'notes' => 'Akumulasi Simpanan Wajib Semester II 2024 (6 Bulan)'],
            ['member' => $createdMembers['siti'] ?? null, 'ref' => 'SAV-2026-011', 'type' => 'WAJIB', 'amount' => 150000.00, 'date' => '2026-09-05', 'method' => 'TRANSFER_BANK', 'notes' => 'Simpanan Wajib Rutin Triwulan III 2026'],
            ['member' => $createdMembers['siti'] ?? null, 'ref' => 'SAV-2026-012', 'type' => 'SUKARELA', 'amount' => 600000.00, 'date' => '2026-09-20', 'method' => 'QRIS', 'notes' => 'Tabungan Sukarela dari hasil panen usaha kue & katering'],
            ['member' => $createdMembers['siti'] ?? null, 'ref' => 'SAV-2026-013', 'type' => 'SUKARELA', 'amount' => 450000.00, 'date' => '2026-10-12', 'method' => 'QRIS', 'notes' => 'Setoran Simpanan Sukarela via Agen BRILink Desa Juntinyuat'],

            // Hj. Siti Masitoh (username: siti_masitoh) - Anggota Senior sejak 2023
            ['member' => $createdMembers['siti_masitoh'] ?? null, 'ref' => 'SAV-2023-101', 'type' => 'POKOK', 'amount' => 1000000.00, 'date' => '2023-06-15', 'method' => 'TRANSFER_BANK', 'notes' => 'Simpanan Pokok Anggota Pendiri Purna PMI (Lunas 100%)'],
            ['member' => $createdMembers['siti_masitoh'] ?? null, 'ref' => 'SAV-2024-102', 'type' => 'WAJIB', 'amount' => 600000.00, 'date' => '2024-12-10', 'method' => 'TRANSFER_BANK', 'notes' => 'Simpanan Wajib Tahunan 2024 (12 Bulan Lunas)'],
            ['member' => $createdMembers['siti_masitoh'] ?? null, 'ref' => 'SAV-2026-103', 'type' => 'WAJIB', 'amount' => 250000.00, 'date' => '2026-10-01', 'method' => 'TRANSFER_BANK', 'notes' => 'Simpanan Wajib Rutin s/d Oktober 2026'],
            ['member' => $createdMembers['siti_masitoh'] ?? null, 'ref' => 'SAV-2026-104', 'type' => 'SUKARELA', 'amount' => 1200000.00, 'date' => '2026-09-18', 'method' => 'TRANSFER_BANK', 'notes' => 'Tabungan Sukarela keuntungan produksi Keripik & Dodol Mangga'],
            ['member' => $createdMembers['siti_masitoh'] ?? null, 'ref' => 'SAV-2026-105', 'type' => 'SUKARELA', 'amount' => 550000.00, 'date' => '2026-10-15', 'method' => 'QRIS', 'notes' => 'Setoran Sukarela mingguan Warung Sembako Berkah Purna'],

            // Budi Santoso (username: budi_santoso) - Anggota Aktif Peternak Bebek
            ['member' => $createdMembers['budi_santoso'] ?? null, 'ref' => 'SAV-2024-004', 'type' => 'POKOK', 'amount' => 1000000.00, 'date' => '2024-02-01', 'method' => 'TRANSFER_BANK', 'notes' => 'Simpanan Pokok Anggota Baru (Lunas)'],
            ['member' => $createdMembers['budi_santoso'] ?? null, 'ref' => 'SAV-2024-005', 'type' => 'WAJIB', 'amount' => 450000.00, 'date' => '2026-09-01', 'method' => 'TRANSFER_BANK', 'notes' => 'Akumulasi Simpanan Wajib Rutin 9 Bulan'],
            ['member' => $createdMembers['budi_santoso'] ?? null, 'ref' => 'SAV-2026-021', 'type' => 'SUKARELA', 'amount' => 850000.00, 'date' => '2026-10-08', 'method' => 'QRIS', 'notes' => 'Simpanan Sukarela hasil penjualan telur bebek Karangampel'],

            // Hendra Kusuma (username: hendra_kusuma)
            ['member' => $createdMembers['hendra_kusuma'] ?? null, 'ref' => 'SAV-2024-006', 'type' => 'POKOK', 'amount' => 1000000.00, 'date' => '2024-02-15', 'method' => 'TRANSFER_BANK', 'notes' => 'Simpanan Pokok Anggota Baru (Lunas)'],
            ['member' => $createdMembers['hendra_kusuma'] ?? null, 'ref' => 'SAV-2024-007', 'type' => 'WAJIB', 'amount' => 300000.00, 'date' => '2026-08-15', 'method' => 'TRANSFER_BANK', 'notes' => 'Simpanan Wajib 6 Bulan'],
            ['member' => $createdMembers['hendra_kusuma'] ?? null, 'ref' => 'SAV-2026-031', 'type' => 'SUKARELA', 'amount' => 500000.00, 'date' => '2026-10-05', 'method' => 'TUNAI', 'notes' => 'Tabungan Sukarela hasil olahan ikan asin Dadap'],

            // Dewi Anggraini (Partial 500K)
            ['member' => $createdMembers['dewi_anggraini'] ?? null, 'ref' => 'SAV-2024-008', 'type' => 'POKOK', 'amount' => 500000.00, 'date' => '2024-04-12', 'method' => 'TRANSFER_BANK', 'notes' => 'Simpanan Pokok Bertahap (Tahap 1 Rp500.000)'],
            ['member' => $createdMembers['dewi_anggraini'] ?? null, 'ref' => 'SAV-2024-009', 'type' => 'WAJIB', 'amount' => 100000.00, 'date' => '2026-09-02', 'method' => 'TRANSFER_BANK', 'notes' => 'Simpanan Wajib 2 Bulan'],
            ['member' => $createdMembers['dewi_anggraini'] ?? null, 'ref' => 'SAV-2026-041', 'type' => 'SUKARELA', 'amount' => 200000.00, 'date' => '2026-10-01', 'method' => 'QRIS', 'notes' => 'Simpanan Sukarela Toko Busana Muslim'],
        ];

        foreach ($savingsSeed as $s) {
            if (!$s['member']) continue;
            SavingsTransaction::updateOrCreate(
                ['reference_number' => $s['ref']],
                [
                    'member_id' => $s['member']->id,
                    'type' => $s['type'],
                    'amount' => $s['amount'],
                    'status' => 'CONFIRMED',
                    'source' => 'BANK',
                    'payment_method' => $s['method'] ?? 'TRANSFER_BANK',
                    'transaction_date' => $s['date'],
                    'verified_at' => now(),
                    'notes' => $s['notes'],
                    'recorded_by_user_id' => $bendahara->id,
                ]
            );
        }

        // 3. Transaksi Pinjaman (Loans)
        // A. Siti Aminah (username: anggota) -> 1 Pinjaman Lunas 2024 + 1 Pinjaman Aktif 2026 (Jalan Angsuran ke-4 dari 6)
        if (isset($createdMembers['siti'])) {
            // Pinjaman Lunas Tahun 2024 (Riwayat Lunas)
            $loanHistSiti = Loan::updateOrCreate(
                ['loan_number' => 'LOAN-2024-001'],
                [
                    'member_id' => $createdMembers['siti']->id,
                    'principal_amount' => 3000000.00,
                    'tenor_months' => 3,
                    'status' => 'PAID',
                    'monthly_installment' => 1000000.00,
                    'remaining_balance' => 0.00,
                    'paid_balance' => 3000000.00,
                    'fund_source' => 'BANK',
                    'purpose' => 'Modal Awal Etalase Kue Basah & Katering Desa Juntinyuat',
                    'bendahara_verified_by' => $bendahara->id,
                    'ketua_approved_by' => $ketua->id,
                    'disbursed_by' => $bendahara->id,
                ]
            );

            // Pinjaman Aktif Berjalan 2026 (Sudah bayar 3x angsuran, sekarang masuk Angsuran ke-4 dari 6 bulan)
            $loanActiveSiti = Loan::updateOrCreate(
                ['loan_number' => 'LOAN-2026-088'],
                [
                    'member_id' => $createdMembers['siti']->id,
                    'principal_amount' => 6000000.00,
                    'tenor_months' => 6,
                    'status' => 'ACTIVE',
                    'monthly_installment' => 1000000.00,
                    'remaining_balance' => 3000000.00,
                    'paid_balance' => 3000000.00,
                    'fund_source' => 'BANK',
                    'purpose' => 'Ekspansi Usaha Kue Tradisional, Katering & Olahan Mangga Purna PMI',
                    'bendahara_verified_by' => $bendahara->id,
                    'ketua_approved_by' => $ketua->id,
                    'disbursed_by' => $bendahara->id,
                ]
            );

            $periodSiti = LoanPeriod::updateOrCreate(
                ['loan_id' => $loanActiveSiti->id, 'period_number' => 1],
                [
                    'start_date' => '2026-07-10',
                    'end_date' => '2026-12-10',
                    'admin_fee_amount' => 30000.00,
                    'admin_fee_paid' => true,
                    'admin_fee_paid_at' => '2026-07-10 10:00:00',
                    'status' => 'ACTIVE',
                    'notes' => 'Periode pinjaman modal usaha produktif 6 bulan',
                ]
            );

            for ($m = 1; $m <= 6; $m++) {
                // Bulan 1, 2, 3 sudah PAID; Bulan 4 DUE (jatuh tempo sekarang); Bulan 5 & 6 UPCOMING
                $status = ($m <= 3) ? 'PAID' : (($m === 4) ? 'DUE' : 'UPCOMING');
                $paidAmt = ($m <= 3) ? 1000000.00 : 0.00;
                $dueDate = date('Y-m-d', strtotime("2026-07-10 +{$m} month"));
                LoanInstallment::updateOrCreate(
                    ['loan_id' => $loanActiveSiti->id, 'month_number' => $m],
                    [
                        'period_id' => $periodSiti->id,
                        'due_date' => $dueDate,
                        'amount' => 1000000.00,
                        'paid_amount' => $paidAmt,
                        'paid_at' => ($m <= 3) ? $dueDate . ' 14:20:00' : null,
                        'status' => $status,
                    ]
                );
            }
        }

        // B. Hj. Siti Masitoh (username: siti_masitoh) -> 1 Pinjaman Lunas 2024 + 1 Pinjaman Aktif 2026 (Jalan Angsuran ke-4 dari 6)
        if (isset($createdMembers['siti_masitoh'])) {
            Loan::updateOrCreate(
                ['loan_number' => 'LOAN-2024-019'],
                [
                    'member_id' => $createdMembers['siti_masitoh']->id,
                    'principal_amount' => 4500000.00,
                    'tenor_months' => 3,
                    'status' => 'PAID',
                    'monthly_installment' => 1500000.00,
                    'remaining_balance' => 0.00,
                    'paid_balance' => 4500000.00,
                    'fund_source' => 'BANK',
                    'purpose' => 'Modal Awal Warung Sembako Berkah Purna Desa Karanganyar',
                    'bendahara_verified_by' => $bendahara->id,
                    'ketua_approved_by' => $ketua->id,
                    'disbursed_by' => $bendahara->id,
                ]
            );

            $loanMasitoh = Loan::updateOrCreate(
                ['loan_number' => 'LOAN-2026-102'],
                [
                    'member_id' => $createdMembers['siti_masitoh']->id,
                    'principal_amount' => 9000000.00,
                    'tenor_months' => 6,
                    'status' => 'ACTIVE',
                    'monthly_installment' => 1500000.00,
                    'remaining_balance' => 4500000.00,
                    'paid_balance' => 4500000.00,
                    'fund_source' => 'BANK',
                    'purpose' => 'Rumah Produksi Keripik & Dodol Mangga Gedong Gincu "Berkah Purna"',
                    'bendahara_verified_by' => $bendahara->id,
                    'ketua_approved_by' => $ketua->id,
                    'disbursed_by' => $bendahara->id,
                ]
            );

            $periodMasitoh = LoanPeriod::updateOrCreate(
                ['loan_id' => $loanMasitoh->id, 'period_number' => 1],
                [
                    'start_date' => '2026-07-15',
                    'end_date' => '2027-01-15',
                    'admin_fee_amount' => 30000.00,
                    'admin_fee_paid' => true,
                    'admin_fee_paid_at' => '2026-07-15 09:30:00',
                    'status' => 'ACTIVE',
                    'notes' => 'Periode pinjaman ekspansi produksi olahan mangga',
                ]
            );

            for ($m = 1; $m <= 6; $m++) {
                $status = ($m <= 3) ? 'PAID' : (($m === 4) ? 'DUE' : 'UPCOMING');
                $paidAmt = ($m <= 3) ? 1500000.00 : 0.00;
                $dueDate = date('Y-m-d', strtotime("2026-07-15 +{$m} month"));
                LoanInstallment::updateOrCreate(
                    ['loan_id' => $loanMasitoh->id, 'month_number' => $m],
                    [
                        'period_id' => $periodMasitoh->id,
                        'due_date' => $dueDate,
                        'amount' => 1500000.00,
                        'paid_amount' => $paidAmt,
                        'paid_at' => ($m <= 3) ? $dueDate . ' 11:15:00' : null,
                        'status' => $status,
                    ]
                );
            }
        }

        // C. Budi Santoso (username: budi_santoso) -> Pinjaman Aktif Ternak Bebek Petelur (Jalan Angsuran ke-3 dari 6)
        if (isset($createdMembers['budi_santoso'])) {
            $loanBudi = Loan::updateOrCreate(
                ['loan_number' => 'LOAN-2026-042'],
                [
                    'member_id' => $createdMembers['budi_santoso']->id,
                    'principal_amount' => 4500000.00,
                    'tenor_months' => 6,
                    'status' => 'ACTIVE',
                    'monthly_installment' => 750000.00,
                    'remaining_balance' => 3000000.00,
                    'paid_balance' => 1500000.00,
                    'fund_source' => 'BANK',
                    'purpose' => 'Perluasan Kandang & Bibit Ternak Bebek Petelur Karangampel',
                    'bendahara_verified_by' => $bendahara->id,
                    'ketua_approved_by' => $ketua->id,
                    'disbursed_by' => $bendahara->id,
                ]
            );

            $periodBudi = LoanPeriod::updateOrCreate(
                ['loan_id' => $loanBudi->id, 'period_number' => 1],
                [
                    'start_date' => '2026-08-05',
                    'end_date' => '2027-02-05',
                    'admin_fee_amount' => 30000.00,
                    'admin_fee_paid' => true,
                    'admin_fee_paid_at' => '2026-08-05 10:00:00',
                    'status' => 'ACTIVE',
                    'notes' => 'Periode pinjaman ternak bebek petelur 6 bulan',
                ]
            );

            for ($m = 1; $m <= 6; $m++) {
                $status = ($m <= 2) ? 'PAID' : (($m === 3) ? 'DUE' : 'UPCOMING');
                $paidAmt = ($m <= 2) ? 750000.00 : 0.00;
                $dueDate = date('Y-m-d', strtotime("2026-08-05 +{$m} month"));
                LoanInstallment::updateOrCreate(
                    ['loan_id' => $loanBudi->id, 'month_number' => $m],
                    [
                        'period_id' => $periodBudi->id,
                        'due_date' => $dueDate,
                        'amount' => 750000.00,
                        'paid_amount' => $paidAmt,
                        'paid_at' => ($m <= 2) ? $dueDate . ' 13:45:00' : null,
                        'status' => $status,
                    ]
                );
            }
        }

        // 4. Kas Koperasi (Cash Transactions)
        $cashSeed = [
            [
                'ref' => 'CSH-2024-001',
                'type' => 'INCOME',
                'category' => 'MODAL_AWAL',
                'amount' => 50000000.00,
                'date' => '2024-01-02',
                'description' => 'Penyertaan Modal Awal & Kas Bank Koperasi Konsumen Indramayu',
                'source' => 'BANK',
                'vendor' => 'Pendiri Koperasi',
            ],
            [
                'ref' => 'CSH-2024-002',
                'type' => 'INCOME',
                'category' => 'SIMPANAN_POKOK',
                'amount' => 3500000.00,
                'date' => '2024-02-15',
                'description' => 'Penerimaan Simpanan Pokok Anggota Awal',
                'source' => 'BANK',
                'vendor' => 'Anggota Koperasi',
            ],
            [
                'ref' => 'CSH-2024-003',
                'type' => 'EXPENSE',
                'category' => 'PENCAIRAN_PINJAMAN',
                'amount' => 5000000.00,
                'date' => '2024-03-01',
                'description' => 'Pencairan Pinjaman Usaha Mikro Siti Aminah (LOAN-2024-001)',
                'source' => 'BANK',
                'vendor' => 'Siti Aminah',
            ],
            [
                'ref' => 'CSH-2024-004',
                'type' => 'INCOME',
                'category' => 'BIAYA_ADMINISTRASI',
                'amount' => 30000.00,
                'date' => '2024-03-01',
                'description' => 'Penerimaan Biaya Administrasi Akad Pinjaman LOAN-2024-001',
                'source' => 'BANK',
                'vendor' => 'Siti Aminah',
            ],
            [
                'ref' => 'CSH-2024-005',
                'type' => 'EXPENSE',
                'category' => 'OPERASIONAL',
                'amount' => 1250000.00,
                'date' => '2024-03-10',
                'description' => 'Pembelian Kertas, Tinta Printer & ATK Kesekretariatan',
                'source' => 'KAS_TUNAI',
                'vendor' => 'Toko ATK Karangampel',
            ],
        ];

        foreach ($cashSeed as $c) {
            CashTransaction::updateOrCreate(
                ['reference_number' => $c['ref']],
                [
                    'type' => $c['type'],
                    'category' => $c['category'],
                    'amount' => $c['amount'],
                    'date' => $c['date'],
                    'description' => $c['description'],
                    'source' => $c['source'],
                    'recipient_or_vendor' => $c['vendor'],
                    'recorded_by_user_id' => $bendahara->id,
                ]
            );
        }

        // 5. Inventaris Kantor (Inventory Items)
        $inventorySeed = [
            [
                'code' => 'AST-ELK-001',
                'name' => 'Laptop ASUS ExpertBook B1 (Operasional Kantor)',
                'category' => 'ELEKTRONIK',
                'quantity' => 2,
                'unit' => 'Unit',
                'condition' => 'BAIK',
                'price' => 9500000.00,
                'date' => '2023-05-10',
                'location' => 'Ruang Sekretariat & Keuangan',
                'pic' => 'Ahmad Fauzi, S.Kom.',
                'notes' => 'Digunakan untuk input data dan sistem pelayanan koperasi.',
            ],
            [
                'code' => 'AST-ELK-002',
                'name' => 'Printer All-in-One Epson EcoTank L3210',
                'category' => 'ELEKTRONIK',
                'quantity' => 1,
                'unit' => 'Unit',
                'condition' => 'BAIK',
                'price' => 2400000.00,
                'date' => '2023-05-12',
                'location' => 'Ruang Administrasi',
                'pic' => 'Ahmad Fauzi, S.Kom.',
                'notes' => 'Pencetakan kwitansi, bukti transaksi, dan kartu anggota.',
            ],
            [
                'code' => 'AST-FUR-001',
                'name' => 'Meja Kerja Kayu Jati Kantor + Kursi Putar',
                'category' => 'FURNITUR',
                'quantity' => 4,
                'unit' => 'Set',
                'condition' => 'BAIK',
                'price' => 1800000.00,
                'date' => '2023-05-15',
                'location' => 'Ruang Pengurus',
                'pic' => 'Hj. Nurul Hidayati, S.E.',
                'notes' => 'Fasilitas kerja pengurus harian.',
            ],
            [
                'code' => 'AST-KTR-001',
                'name' => 'Brankas Besi Tahan Api Uchida',
                'category' => 'PERLENGKAPAN_KANTOR',
                'quantity' => 1,
                'unit' => 'Unit',
                'condition' => 'BAIK',
                'price' => 4500000.00,
                'date' => '2023-05-20',
                'location' => 'Ruang Bendahara (Terkunci)',
                'pic' => 'Hj. Nurul Hidayati, S.E.',
                'notes' => 'Penyimpanan uang tunai fisik, buku bilyet, dan sertifikat legalitas.',
            ],
        ];

        foreach ($inventorySeed as $inv) {
            InventoryItem::updateOrCreate(
                ['item_code' => $inv['code']],
                [
                    'name' => $inv['name'],
                    'category' => $inv['category'],
                    'quantity' => $inv['quantity'],
                    'unit' => $inv['unit'],
                    'condition' => $inv['condition'],
                    'purchase_price' => $inv['price'],
                    'purchase_date' => $inv['date'],
                    'location' => $inv['location'],
                    'pic' => $inv['pic'],
                    'notes' => $inv['notes'],
                ]
            );
        }
    }
}
