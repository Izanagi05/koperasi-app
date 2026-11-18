<?php

namespace Database\Seeders;

use Illuminate\Support\Facades\DB;

class SimpananSeeder extends BaseModularSeeder
{
    public function run(): void
    {
        $users = DB::table('users')->pluck('id', 'email')->all();
        $bendaharaId = $users['bendahara@koperasi.id'] ?? $users['bendahara@koperasi.test'] ?? 3;

        // Bersihkan transaksi_simpanan & rekening simpanan lama agar ID terurut bersih
        DB::table('transaksi_simpanan')->delete();
        DB::table('simpanan')->delete();

        // 1. Master Jenis Simpanan (POKOK, WAJIB, SUKARELA)
        $types = [
            [1, 'POKOK', 'Simpanan Pokok', 'Setoran modal dasar keanggotaan (Rp100.000 awal s.d. Rp1.000.000 penuh).', '1000000.00', '5000.00', true, false, true],
            [2, 'WAJIB', 'Simpanan Wajib', 'Setoran wajib rutin bulanan anggota aktif (Rp5.000/bulan).', '5000.00', '5000.00', true, false, true],
            [3, 'SUKARELA', 'Simpanan Sukarela', 'Tabungan sukarela anggota yang dapat disetor dan ditarik sewaktu-waktu.', null, '5000.00', false, true, true],
        ];

        foreach ($types as [$id, $kode, $nama, $deskripsi, $nominal, $minSetor, $wajib, $bisaDitarik, $aktif]) {
            $this->putById('jenis_simpanan', 'id_jenis_simpanan', [
                'id_jenis_simpanan' => $id,
                'kode' => $kode,
                'nama' => $nama,
                'deskripsi' => $deskripsi,
                'nominal_standar' => $nominal,
                'minimal_setoran' => $minSetor,
                'wajib_dibayar' => $wajib,
                'bisa_ditarik' => $bisaDitarik,
                'status_aktif' => $aktif,
                'created_at' => '2023-01-01 08:00:00',
                'updated_at' => self::UPDATED_AT,
            ]);
        }

        // Hapus jenis simpanan ekstra bila ada dari seed sebelumnya yang tidak terpakai
        DB::table('jenis_simpanan')->whereNotIn('id_jenis_simpanan', [1, 2, 3])->delete();

        // 2. Muat data 47 Anggota Resmi DESBUMI dari JSON Buku Keuangan Juli 2025
        $jsonPath = file_exists(database_path('seeders/data/excel_members_juli.json'))
            ? database_path('seeders/data/excel_members_juli.json')
            : storage_path('app/excel_members_juli.json');
        $membersData = file_exists($jsonPath)
            ? (json_decode((string) file_get_contents($jsonPath), true) ?: [])
            : [];

        $accountMap = []; // [memberId][typeId] = id_simpanan
        $simpananId = 1;

        foreach ($membersData as $item) {
            $memberId = (int) $item['no'];
            $saldoTotal = (float) ($item['saldo_total'] ?? 0);
            $openDate = '2025-01-02';

            // Calon anggota menunggu_sp (No 29 Seli & No 30 Munah) tetap dibuatkan rekening POKOK
            $typeIds = $saldoTotal > 0 ? [1, 2, 3] : [1];

            foreach ($typeIds as $typeId) {
                $prefix = match ($typeId) {
                    1 => 'SP',
                    2 => 'SW',
                    3 => 'SS',
                    default => 'SMP',
                };
                $target = match ($typeId) {
                    1 => '1000000.00',
                    3 => '5000000.00',
                    default => null,
                };

                $this->putById('simpanan', 'id_simpanan', [
                    'id_simpanan' => $simpananId,
                    'id_anggota' => $memberId,
                    'id_jenis_simpanan' => $typeId,
                    'nomor_rekening_simpanan' => sprintf('%s-%04d-%02d', $prefix, $memberId, $typeId),
                    'target_simpanan' => $target,
                    'tanggal_dibuka' => $openDate,
                    'status' => 'aktif',
                    'created_at' => $openDate . ' 09:00:00',
                    'updated_at' => self::UPDATED_AT,
                ]);

                $accountMap[$memberId][$typeId] = $simpananId;
                $simpananId++;
            }
        }

        // 3. Suntikkan 136 Transaksi Simpanan Riil Sesuai Buku Keuangan DESBUMI (Saldo Awal + Jan s/d Juli 2025)
        $txId = 1;
        $addTx = function (array $data) use (&$txId, $bendaharaId) {
            $txDate = $data['tanggal_pembayaran'] ?? '2025-01-01';
            $row = array_merge([
                'id_transaksi_simpanan' => $txId++,
                'bukti_pembayaran' => null,
                'periode' => substr($txDate, 0, 7),
                'jenis_transaksi' => 'setor',
                'status' => 'diterima',
                'id_transaksi_keuangan' => null,
                'dicatat_oleh' => $bendaharaId,
                'catatan' => null,
                'created_at' => $txDate . ' 10:00:00',
                'updated_at' => $txDate . ' 14:00:00',
            ], $data);
            $this->putById('transaksi_simpanan', 'id_transaksi_simpanan', $row);
        };

        foreach ($membersData as $item) {
            $no = (int) $item['no'];
            $awalSp = (float) ($item['awal_sp'] ?? 0);
            $awalSw = (float) ($item['awal_sw'] ?? 0);
            $saldoPokok = (float) ($item['saldo_pokok'] ?? 0);
            $saldoWajib = (float) ($item['saldo_wajib'] ?? 0);

            $recordedSp = 0.0;
            $recordedSw = 0.0;

            // A. Saldo Awal 2025 (Sheet DATA AWAL)
            if ($awalSp > 0 && isset($accountMap[$no][1])) {
                $addTx([
                    'id_simpanan' => $accountMap[$no][1],
                    'id_anggota' => $no,
                    'nominal' => number_format($awalSp, 2, '.', ''),
                    'tanggal_pembayaran' => '2025-01-01',
                    'metode_pembayaran' => 'transfer',
                    'periode' => '2025-01',
                    'catatan' => 'Saldo Awal Simpanan Pokok 2025 (Buku Koperasi DESBUMI)',
                ]);
                $recordedSp += $awalSp;
            }

            if ($awalSw > 0 && isset($accountMap[$no][2])) {
                $addTx([
                    'id_simpanan' => $accountMap[$no][2],
                    'id_anggota' => $no,
                    'nominal' => number_format($awalSw, 2, '.', ''),
                    'tanggal_pembayaran' => '2025-01-01',
                    'metode_pembayaran' => 'transfer',
                    'periode' => '2025-01',
                    'catatan' => 'Saldo Awal Simpanan Wajib 2025 (Buku Koperasi DESBUMI)',
                ]);
                $recordedSw += $awalSw;
            }

            // B. Transaksi Setoran Bulanan (Sheet JANUARY s/d JULI)
            if (!empty($item['history']) && is_array($item['history'])) {
                foreach ($item['history'] as $h) {
                    $monthName = (string) ($h['month'] ?? '');
                    $txDate = (string) ($h['date'] ?? '2025-07-25');
                    $sp = (float) ($h['sp'] ?? 0);
                    $sw = (float) ($h['sw'] ?? 0);

                    if ($sp > 0 && isset($accountMap[$no][1])) {
                        // Khusus No 28 (Susilawati): Pada sheet Juni tercatat setoran SP 50.000 namun pada saldo final Juli disesuaikan menjadi 10.000
                        if ($no === 28 && $monthName === 'JUNI') {
                            continue;
                        }
                        $addTx([
                            'id_simpanan' => $accountMap[$no][1],
                            'id_anggota' => $no,
                            'nominal' => number_format($sp, 2, '.', ''),
                            'tanggal_pembayaran' => $txDate,
                            'metode_pembayaran' => 'transfer',
                            'periode' => substr($txDate, 0, 7),
                            'catatan' => "Setoran Simpanan Pokok Bulan {$monthName} 2025",
                        ]);
                        $recordedSp += $sp;
                    }

                    if ($sw > 0 && isset($accountMap[$no][2])) {
                        $addTx([
                            'id_simpanan' => $accountMap[$no][2],
                            'id_anggota' => $no,
                            'nominal' => number_format($sw, 2, '.', ''),
                            'tanggal_pembayaran' => $txDate,
                            'metode_pembayaran' => 'transfer',
                            'periode' => substr($txDate, 0, 7),
                            'catatan' => "Setoran Simpanan Wajib Bulan {$monthName} 2025",
                        ]);
                        $recordedSw += $sw;
                    }
                }
            }

            // C. Rekonsiliasi Akhir Juli 2025 (Memastikan saldo pokok & wajib tiap anggota sama persis 100% dengan Sheet JULI)
            $diffPokok = round($saldoPokok - $recordedSp, 2);
            if ($diffPokok > 0 && isset($accountMap[$no][1])) {
                $addTx([
                    'id_simpanan' => $accountMap[$no][1],
                    'id_anggota' => $no,
                    'nominal' => number_format($diffPokok, 2, '.', ''),
                    'tanggal_pembayaran' => '2025-07-25',
                    'metode_pembayaran' => 'tunai',
                    'periode' => '2025-07',
                    'catatan' => 'Setoran Simpanan Pokok Anggota Baru (Buku Keuangan Juli 2025)',
                ]);
            }

            $diffWajib = round($saldoWajib - $recordedSw, 2);
            if ($diffWajib > 0 && isset($accountMap[$no][2])) {
                $addTx([
                    'id_simpanan' => $accountMap[$no][2],
                    'id_anggota' => $no,
                    'nominal' => number_format($diffWajib, 2, '.', ''),
                    'tanggal_pembayaran' => '2025-07-25',
                    'metode_pembayaran' => 'tunai',
                    'periode' => '2025-07',
                    'catatan' => 'Setoran Simpanan Wajib Anggota Baru (Buku Keuangan Juli 2025)',
                ]);
            }
        }
    }
}
