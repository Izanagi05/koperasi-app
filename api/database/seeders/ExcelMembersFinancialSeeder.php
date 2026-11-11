<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use App\Models\User;
use App\Models\Member;
use App\Models\SavingsTransaction;
use App\Models\CashTransaction;
use App\Models\AuditLog;

class ExcelMembersFinancialSeeder extends Seeder
{
    /**
     * Seed akun pengguna dan transaksi keuangan anggota dari file Excel resmi
     * DATA KEUANGAN KOPERASI ANGGOTA juli.xlsx (Sheet DATA AWAL s/d JULI).
     */
    public function run(): void
    {
        $jsonPath = storage_path('app/excel_members_juli.json');
        if (!file_exists($jsonPath)) {
            $this->command->error("File {$jsonPath} tidak ditemukan!");
            return;
        }

        $rawJson = file_get_contents($jsonPath);
        $membersData = json_decode($rawJson, true);

        if (!$membersData || !is_array($membersData)) {
            $this->command->error("Format JSON tidak valid!");
            return;
        }

        $bendahara = User::where('role', 'bendahara')->first() ?? User::where('role', 'ketua')->first();
        $sekretaris = User::where('role', 'sekretaris')->first() ?? User::where('role', 'ketua')->first();
        $adminId = $bendahara ? $bendahara->id : 1;

        $createdUsersCount = 0;
        $createdTxCount = 0;
        $usedUsernames = [];

        foreach ($membersData as $item) {
            $no = (int) $item['no'];
            $nama = trim($item['nama']);
            $desbumi = trim($item['desbumi']);
            $saldoPokok = (float) $item['saldo_pokok'];
            $saldoWajib = (float) $item['saldo_wajib'];
            $saldoTotal = (float) $item['saldo_total'];
            $keterangan = trim($item['keterangan']);

            // Buat username unik yang bersih
            $cleanName = Str::slug($nama, '_');
            $cleanName = preg_replace('/[^a-z0-9_]/', '', strtolower($cleanName));
            if (empty($cleanName)) {
                $cleanName = 'anggota_' . $no;
            }

            // Tangani nama duplikat (misal solihah No 38 & No 47)
            $username = $cleanName;
            if (in_array($username, $usedUsernames) || User::where('username', $username)->where('name', '!=', $nama)->exists()) {
                $username = $cleanName . '_' . $no;
            }
            $usedUsernames[] = $username;

            $email = "{$username}@koperasi.id";
            $phone = '0812' . sprintf('%08d', 20250000 + $no);
            $nik = '321201' . sprintf('%010d', 8800000000 + $no);
            $memberNumber = 'AGT-2025-' . sprintf('%03d', $no);

            // Tentukan status simpanan pokok dan fasilitas pinjaman
            $simpananPokokStatus = 'UNPAID';
            $isLoanFeatureUnlocked = false;
            if ($saldoPokok >= 1000000) {
                $simpananPokokStatus = 'PAID_FULL';
                $isLoanFeatureUnlocked = true;
            } elseif ($saldoPokok >= 500000) {
                $simpananPokokStatus = 'PARTIAL_500K';
                $isLoanFeatureUnlocked = true;
            } elseif ($saldoPokok > 0) {
                $simpananPokokStatus = 'PARTIAL';
            }

            $memberStatus = ($saldoTotal > 0 || $saldoPokok > 0 || $saldoWajib > 0) ? 'ACTIVE' : 'PAYMENT_PENDING';
            $role = ($memberStatus === 'ACTIVE') ? 'anggota' : 'calon_anggota';

            // Pekerjaan & Alamat
            $occupation = 'Purna PMI & Wirausaha Desa';
            if (stripos($keterangan, 'Singapura') !== false || stripos($keterangan, 'PMI Aktif') !== false) {
                $occupation = 'Pekerja Migran Aktif (Singapura)';
            } elseif (stripos($nama, 'Kuwu') !== false) {
                $occupation = 'Kuwu / Tokoh Masyarakat Desa';
            }

            $desaFull = $desbumi ? "Desa {$desbumi}" : 'Desa Juntinyuat';
            $address = "{$desaFull}, Blok Desa RT 01/01, Kab. Indramayu, Jawa Barat";

            // 1. Buat / Perbarui Akun User (Password Default: default123)
            $user = User::updateOrCreate(
                ['username' => $username],
                [
                    'name' => $nama,
                    'email' => $email,
                    'phone' => $phone,
                    'role' => $role,
                    'password' => Hash::make('default123'),
                    'is_active' => true,
                    'must_change_password' => false,
                    'initial_password_hint' => 'default123',
                ]
            );

            // 2. Buat / Perbarui Profil Anggota
            $member = Member::updateOrCreate(
                ['member_number' => $memberNumber],
                [
                    'user_id' => $user->id,
                    'full_name' => $nama,
                    'nik' => $nik,
                    'email' => $email,
                    'phone' => $phone,
                    'address' => $address,
                    'occupation' => $occupation,
                    'birth_date' => '1988-06-15',
                    'birth_place' => 'Indramayu',
                    'gender' => (stripos($nama, 'Eko') !== false || stripos($nama, 'Wanidi') !== false) ? 'Laki-laki' : 'Perempuan',
                    'status' => $memberStatus,
                    'registration_date' => '2025-01-02',
                    'verified_at' => ($memberStatus === 'ACTIVE') ? now() : null,
                    'verified_by_user_id' => ($memberStatus === 'ACTIVE') ? $sekretaris->id : null,
                    'activated_at' => ($memberStatus === 'ACTIVE') ? now() : null,
                    'simpanan_pokok_paid' => ($saldoPokok > 0),
                    'simpanan_pokok_paid_at' => ($saldoPokok > 0) ? now() : null,
                    'simpanan_pokok_receipt_number' => ($saldoPokok > 0) ? 'KW-SP-2025-' . sprintf('%03d', $no) : null,
                    'simpanan_pokok_paid_amount' => $saldoPokok,
                    'simpanan_pokok_status' => $simpananPokokStatus,
                    'is_loan_feature_unlocked' => $isLoanFeatureUnlocked,
                    'is_legacy_member' => true,
                ]
            );

            // 3. Suntikkan Transaksi Simpanan Riil Sesuai Excel
            // A. Saldo Awal (Sheet DATA AWAL)
            $awalSp = (float) $item['awal_sp'];
            $awalSw = (float) $item['awal_sw'];

            if ($awalSp > 0) {
                SavingsTransaction::updateOrCreate(
                    ['reference_number' => 'SAV-INIT-SP-' . sprintf('%03d', $no)],
                    [
                        'member_id' => $member->id,
                        'type' => 'POKOK',
                        'amount' => $awalSp,
                        'status' => 'CONFIRMED',
                        'source' => 'BANK',
                        'payment_method' => 'TRANSFER_BANK',
                        'transaction_date' => '2025-01-01',
                        'verified_at' => '2025-01-01 10:00:00',
                        'notes' => 'Saldo Awal Simpanan Pokok 2025 (Buku Koperasi)',
                        'recorded_by_user_id' => $adminId,
                    ]
                );
                $createdTxCount++;
            }

            if ($awalSw > 0) {
                SavingsTransaction::updateOrCreate(
                    ['reference_number' => 'SAV-INIT-SW-' . sprintf('%03d', $no)],
                    [
                        'member_id' => $member->id,
                        'type' => 'WAJIB',
                        'amount' => $awalSw,
                        'status' => 'CONFIRMED',
                        'source' => 'BANK',
                        'payment_method' => 'TRANSFER_BANK',
                        'transaction_date' => '2025-01-01',
                        'verified_at' => '2025-01-01 10:00:00',
                        'notes' => 'Saldo Awal Simpanan Wajib 2025 (Buku Koperasi)',
                        'recorded_by_user_id' => $adminId,
                    ]
                );
                $createdTxCount++;
            }

            // B. Transaksi Setoran Bulanan (Sheet JANUARY s/d JULI)
            if (!empty($item['history'])) {
                foreach ($item['history'] as $hIdx => $h) {
                    $monthName = $h['month'];
                    $txDate = $h['date'];
                    $sp = (float) $h['sp'];
                    $sw = (float) $h['sw'];

                    if ($sp > 0) {
                        // Khusus No 28 (Susilawati): Pada sheet Juni tercatat setoran SP 50.000 namun pada saldo final Juli disesuaikan menjadi 10.000
                        if ($no === 28 && $monthName === 'JUNI') {
                            continue;
                        }
                        SavingsTransaction::updateOrCreate(
                            ['reference_number' => "SAV-{$monthName}-SP-" . sprintf('%03d', $no)],
                            [
                                'member_id' => $member->id,
                                'type' => 'POKOK',
                                'amount' => $sp,
                                'status' => 'CONFIRMED',
                                'source' => 'BANK',
                                'payment_method' => 'TRANSFER_BANK',
                                'transaction_date' => $txDate,
                                'verified_at' => $txDate . ' 14:00:00',
                                'notes' => "Setoran Simpanan Pokok Bulan {$monthName} 2025",
                                'recorded_by_user_id' => $adminId,
                            ]
                        );
                        $createdTxCount++;
                    }

                    if ($sw > 0) {
                        SavingsTransaction::updateOrCreate(
                            ['reference_number' => "SAV-{$monthName}-SW-" . sprintf('%03d', $no)],
                            [
                                'member_id' => $member->id,
                                'type' => 'WAJIB',
                                'amount' => $sw,
                                'status' => 'CONFIRMED',
                                'source' => 'BANK',
                                'payment_method' => 'TRANSFER_BANK',
                                'transaction_date' => $txDate,
                                'verified_at' => $txDate . ' 14:00:00',
                                'notes' => "Setoran Simpanan Wajib Bulan {$monthName} 2025",
                                'recorded_by_user_id' => $adminId,
                            ]
                        );
                        $createdTxCount++;
                    }
                }
            }

            // C. Penyesuaian Khusus Jika Ada Anggota Baru yang belum masuk di DATA AWAL & mutasi bulanan
            // Pastikan total transaksi simpanan di database sama persis dengan saldo kumulatif di Sheet JULI
            $currentPokokTx = (float) SavingsTransaction::where('member_id', $member->id)->where('type', 'POKOK')->sum('amount');
            $diffPokok = $saldoPokok - $currentPokokTx;
            if ($diffPokok > 0) {
                SavingsTransaction::updateOrCreate(
                    ['reference_number' => 'SAV-ADJ-SP-' . sprintf('%03d', $no)],
                    [
                        'member_id' => $member->id,
                        'type' => 'POKOK',
                        'amount' => $diffPokok,
                        'status' => 'CONFIRMED',
                        'source' => 'KAS_TUNAI',
                        'payment_method' => 'TUNAI',
                        'transaction_date' => '2025-07-25',
                        'verified_at' => '2025-07-25 15:00:00',
                        'notes' => 'Setoran Simpanan Pokok Anggota Baru (Buku Keuangan Juli 2025)',
                        'recorded_by_user_id' => $adminId,
                    ]
                );
                $createdTxCount++;
            }

            $currentWajibTx = (float) SavingsTransaction::where('member_id', $member->id)->where('type', 'WAJIB')->sum('amount');
            $diffWajib = $saldoWajib - $currentWajibTx;
            if ($diffWajib > 0) {
                SavingsTransaction::updateOrCreate(
                    ['reference_number' => 'SAV-ADJ-SW-' . sprintf('%03d', $no)],
                    [
                        'member_id' => $member->id,
                        'type' => 'WAJIB',
                        'amount' => $diffWajib,
                        'status' => 'CONFIRMED',
                        'source' => 'KAS_TUNAI',
                        'payment_method' => 'TUNAI',
                        'transaction_date' => '2025-07-25',
                        'verified_at' => '2025-07-25 15:00:00',
                        'notes' => 'Setoran Simpanan Wajib Anggota Baru (Buku Keuangan Juli 2025)',
                        'recorded_by_user_id' => $adminId,
                    ]
                );
                $createdTxCount++;
            }

            $createdUsersCount++;
        }

        // 4. Catat Total Simpanan ke Arus Kas Koperasi (Cash Transaction) murni sesuai Excel Rp 24.295.000
        CashTransaction::truncate();

        CashTransaction::create([
            'reference_number' => 'CSH-BANK-POKOK-2025',
            'type' => 'INCOME',
            'category' => 'SIMPANAN_POKOK',
            'amount' => 19785000.00,
            'date' => '2025-07-31',
            'description' => 'Kas Masuk Bank: Total Simpanan Pokok 47 Anggota (Buku Juli 2025)',
            'source' => 'BANK',
            'recipient_or_vendor' => '47 Anggota Koperasi',
            'recorded_by_user_id' => $adminId,
        ]);

        CashTransaction::create([
            'reference_number' => 'CSH-TUNAI-WAJIB-2025',
            'type' => 'INCOME',
            'category' => 'SIMPANAN_WAJIB',
            'amount' => 4510000.00,
            'date' => '2025-07-31',
            'description' => 'Kas Masuk Tunai: Total Simpanan Wajib 47 Anggota (Buku Juli 2025)',
            'source' => 'KAS_TUNAI',
            'recipient_or_vendor' => '47 Anggota Koperasi',
            'recorded_by_user_id' => $adminId,
        ]);

        $this->command->info("BERHASIL: {$createdUsersCount} Akun Anggota dan {$createdTxCount} Transaksi Simpanan telah disuntikkan!");
        $this->command->info("Total Simpanan di Database: Rp " . number_format($totalSimpananExcel, 0, ',', '.'));
    }
}
