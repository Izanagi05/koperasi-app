<?php

namespace Database\Seeders;

use Illuminate\Support\Facades\DB;

class KeuanganDanAkuntansiSeeder extends BaseModularSeeder
{
    public function run(): void
    {
        $adminId = $this->resolveOfficerId('admin', 1);
        $ketuaId = $this->resolveOfficerId('ketua', 8);
        $bendaharaId = $this->resolveOfficerId('bendahara', 16);

        $categories = DB::table('kategori_transaksi_keuangan')->pluck('id_kategori_transaksi', 'kode')->all();
        $accountsByCode = DB::table('akun_akuntansi')->pluck('id', 'kode')->all();

        // 1. Bersihkan tabel akuntansi & keuangan dengan urutan aman terhadap FK RESTRICT
        DB::table('detail_jurnal_umum')->delete();
        DB::table('jurnal_umum')->update([
            'id_pembalik_dari' => null,
            'id_transaksi_keuangan' => null,
        ]);
        DB::table('jurnal_umum')->delete();
        DB::table('periode_akuntansi')->delete();

        DB::table('transaksi_simpanan')->update(['id_transaksi_keuangan' => null]);
        DB::table('pencairan_pinjaman')->update(['id_transaksi_keuangan' => null]);
        DB::table('pembayaran_pinjaman')->update(['id_transaksi_keuangan' => null]);
        DB::table('pembelian_barang')->update(['id_transaksi_keuangan' => null]);
        DB::table('penjualan_barang')->update(['id_transaksi_keuangan' => null]);
        DB::table('pembayaran_shu')->update(['id_transaksi_keuangan' => null]);
        DB::table('transaksi_keuangan')->delete();
        DB::table('log_audit')->delete();

        $finId = 1;

        $resolveKasBankId = function (?string $metode): int {
            $m = strtolower($metode ?? 'tunai');
            if (str_contains($m, 'qris')) {
                return 3; // BANK-MDR
            }
            if (str_contains($m, 'transfer') || str_contains($m, 'bank')) {
                return 2; // BANK-BRI
            }
            return 1; // KAS-001
        };

        // 2. Sinkronisasi Transaksi Simpanan ('diterima') -> Transaksi Keuangan (Murni Data Excel DESBUMI Rp 25.185.000)
        $simpananRows = DB::table('transaksi_simpanan as ts')
            ->join('simpanan as s', 's.id_simpanan', '=', 'ts.id_simpanan')
            ->join('jenis_simpanan as js', 'js.id_jenis_simpanan', '=', 's.id_jenis_simpanan')
            ->join('anggota as a', 'a.id_anggota', '=', 'ts.id_anggota')
            ->where('ts.status', 'diterima')
            ->orderBy('ts.tanggal_pembayaran')
            ->orderBy('ts.id_transaksi_simpanan')
            ->select([
                'ts.*',
                'js.kode as kode_jenis',
                'js.nama as nama_jenis',
                'a.nama_lengkap',
            ])
            ->get();

        foreach ($simpananRows as $row) {
            $isTarik = strtolower($row->jenis_transaksi) === 'tarik';
            $kodeKat = $isTarik ? 'PENARIKAN_SIMPANAN' : ('SIMPANAN_' . strtoupper($row->kode_jenis));
            $katId = $categories[$kodeKat] ?? ($isTarik ? ($categories['PENARIKAN_SIMPANAN'] ?? 18) : ($categories['SIMPANAN_SUKARELA'] ?? 3));
            $akunId = $resolveKasBankId($row->metode_pembayaran);
            $dateCompact = str_replace('-', '', $row->tanggal_pembayaran);
            $prefix = $isTarik ? 'TRX-SIMP-OUT' : 'TRX-SIMP-IN';

            $currentFinId = $finId++;
            $this->putById('transaksi_keuangan', 'id_transaksi_keuangan', [
                'id_transaksi_keuangan' => $currentFinId,
                'nomor_transaksi' => sprintf('%s-%s-%04d', $prefix, $dateCompact, $row->id_transaksi_simpanan),
                'id_kategori_transaksi' => $katId,
                'nominal' => $row->nominal,
                'tanggal_transaksi' => $row->tanggal_pembayaran,
                'metode_pembayaran' => $row->metode_pembayaran,
                'id_akun_kas_asal' => $isTarik ? $akunId : null,
                'id_akun_kas_tujuan' => $isTarik ? null : $akunId,
                'referensi_modul' => 'simpanan',
                'referensi_id' => $row->id_transaksi_simpanan,
                'deskripsi' => sprintf(
                    '%s %s a.n. %s',
                    $isTarik ? 'Penarikan' : 'Setoran',
                    $row->nama_jenis,
                    $row->nama_lengkap
                ),
                'status' => 'dibukukan',
                'dicatat_oleh' => $row->dicatat_oleh ?? $bendaharaId,
                'diverifikasi_oleh' => $bendaharaId,
                'diverifikasi_pada' => $row->tanggal_pembayaran . ' 11:00:00',
                'created_at' => $row->tanggal_pembayaran . ' 10:00:00',
                'updated_at' => $row->tanggal_pembayaran . ' 11:00:00',
            ]);

            DB::table('transaksi_simpanan')
                ->where('id_transaksi_simpanan', $row->id_transaksi_simpanan)
                ->update(['id_transaksi_keuangan' => $currentFinId]);
        }

        // 3. Periode Akuntansi (2025 CLOSED, 2026 OPEN)
        $periods = [
            1 => ['Tahun Buku 2025', '2025-01-01', '2025-12-31', 'CLOSED', $ketuaId, '2026-01-15 17:00:00'],
            2 => ['Tahun Buku 2026', '2026-01-01', '2026-12-31', 'OPEN', null, null],
        ];

        foreach ($periods as $id => [$name, $start, $end, $status, $closedBy, $closedAt]) {
            $this->putById('periode_akuntansi', 'id', [
                'id' => $id,
                'nama' => $name,
                'tanggal_mulai' => $start,
                'tanggal_selesai' => $end,
                'status' => $status,
                'ditutup_oleh' => $closedBy,
                'ditutup_pada' => $closedAt,
                'created_at' => $start . ' 08:00:00',
                'updated_at' => $closedAt ?? ($start . ' 08:00:00'),
            ]);
        }

        // 4. Jurnal Umum Riil Bulanan dari Mutasi Simpanan DESBUMI (Seimbang Debit == Kredit)
        $monthlyBuckets = [];
        foreach ($simpananRows as $row) {
            $ym = substr((string) $row->tanggal_pembayaran, 0, 7);
            if (!isset($monthlyBuckets[$ym])) {
                $monthlyBuckets[$ym] = [
                    'lastDate' => $row->tanggal_pembayaran,
                    'cashIn' => 0.0,
                    'bankIn' => 0.0,
                    'cashOut' => 0.0,
                    'bankOut' => 0.0,
                    'pokokNet' => 0.0,
                    'wajibNet' => 0.0,
                    'sukarelaNet' => 0.0,
                ];
            }
            if ($row->tanggal_pembayaran > $monthlyBuckets[$ym]['lastDate']) {
                $monthlyBuckets[$ym]['lastDate'] = $row->tanggal_pembayaran;
            }

            $nominal = (float) $row->nominal;
            $isTarik = strtolower((string) $row->jenis_transaksi) === 'tarik';
            $kasId = $resolveKasBankId($row->metode_pembayaran);
            $isBank = $kasId !== 1;

            if ($isTarik) {
                if ($isBank) {
                    $monthlyBuckets[$ym]['bankOut'] += $nominal;
                } else {
                    $monthlyBuckets[$ym]['cashOut'] += $nominal;
                }
            } else {
                if ($isBank) {
                    $monthlyBuckets[$ym]['bankIn'] += $nominal;
                } else {
                    $monthlyBuckets[$ym]['cashIn'] += $nominal;
                }
            }

            $sign = $isTarik ? -1.0 : 1.0;
            $kodeJenis = strtoupper((string) $row->kode_jenis);
            if ($kodeJenis === 'POKOK') {
                $monthlyBuckets[$ym]['pokokNet'] += $sign * $nominal;
            } elseif ($kodeJenis === 'WAJIB') {
                $monthlyBuckets[$ym]['wajibNet'] += $sign * $nominal;
            } else {
                $monthlyBuckets[$ym]['sukarelaNet'] += $sign * $nominal;
            }
        }

        ksort($monthlyBuckets);

        $journalId = 1;
        $lineId = 1;
        foreach ($monthlyBuckets as $ym => $bucket) {
            $yearNum = (int) substr($ym, 0, 4);
            $periodId = $yearNum <= 2025 ? 1 : 2;
            $date = (string) $bucket['lastDate'];
            $dateCompact = str_replace('-', '', $date);

            $lines = [];
            if ($bucket['cashIn'] > 0) {
                $lines[] = ['1101', "Penerimaan kas tunai simpanan anggota ({$ym})", $bucket['cashIn'], 0.00];
            }
            if ($bucket['bankIn'] > 0) {
                $lines[] = ['1102', "Penerimaan bank simpanan anggota ({$ym})", $bucket['bankIn'], 0.00];
            }
            if ($bucket['cashOut'] > 0) {
                $lines[] = ['1101', "Pengeluaran kas tunai penarikan simpanan ({$ym})", 0.00, $bucket['cashOut']];
            }
            if ($bucket['bankOut'] > 0) {
                $lines[] = ['1102', "Pengeluaran bank penarikan simpanan ({$ym})", 0.00, $bucket['bankOut']];
            }

            if ($bucket['pokokNet'] > 0) {
                $lines[] = ['3101', "Akumulasi Simpanan Pokok anggota ({$ym})", 0.00, $bucket['pokokNet']];
            } elseif ($bucket['pokokNet'] < 0) {
                $lines[] = ['3101', "Pengurangan Simpanan Pokok anggota ({$ym})", abs($bucket['pokokNet']), 0.00];
            }

            if ($bucket['wajibNet'] > 0) {
                $lines[] = ['3102', "Akumulasi Simpanan Wajib anggota ({$ym})", 0.00, $bucket['wajibNet']];
            } elseif ($bucket['wajibNet'] < 0) {
                $lines[] = ['3102', "Pengurangan Simpanan Wajib anggota ({$ym})", abs($bucket['wajibNet']), 0.00];
            }

            if ($bucket['sukarelaNet'] > 0) {
                $lines[] = ['2103', "Akumulasi Simpanan Sukarela anggota ({$ym})", 0.00, $bucket['sukarelaNet']];
            } elseif ($bucket['sukarelaNet'] < 0) {
                $lines[] = ['2103', "Penarikan Simpanan Sukarela anggota ({$ym})", abs($bucket['sukarelaNet']), 0.00];
            }

            if (empty($lines)) {
                continue;
            }

            $currentJournalId = $journalId++;
            $this->putById('jurnal_umum', 'id', [
                'id' => $currentJournalId,
                'nomor' => sprintf('JRN-SIMP-%s-%04d', $dateCompact, $currentJournalId),
                'id_periode_akuntansi' => $periodId,
                'tanggal' => $date,
                'jenis' => $ym === '2025-01' ? 'OPENING_BALANCE' : 'TRANSACTION',
                'keterangan' => "Rekap mutasi simpanan anggota DESBUMI periode {$ym}",
                'id_transaksi_keuangan' => null,
                'status' => 'POSTED',
                'dibuat_oleh' => $bendaharaId,
                'diposting_oleh' => $ketuaId,
                'dibatalkan_oleh' => null,
                'diposting_pada' => $date . ' 16:00:00',
                'dibatalkan_pada' => null,
                'alasan_pembatalan' => null,
                'id_pembalik_dari' => null,
                'created_at' => $date . ' 15:00:00',
                'updated_at' => $date . ' 16:00:00',
            ]);

            foreach ($lines as [$accCode, $lineDesc, $debit, $credit]) {
                $accId = $accountsByCode[$accCode] ?? null;
                if (!$accId) {
                    continue;
                }
                $this->putById('detail_jurnal_umum', 'id', [
                    'id' => $lineId++,
                    'id_jurnal_umum' => $currentJournalId,
                    'id_akun_akuntansi' => $accId,
                    'keterangan' => $lineDesc,
                    'debit' => number_format($debit, 2, '.', ''),
                    'kredit' => number_format($credit, 2, '.', ''),
                    'id_anggota' => null,
                    'id_pinjaman' => null,
                    'id_barang' => null,
                    'id_aset' => null,
                    'created_at' => $date . ' 15:00:00',
                    'updated_at' => $date . ' 16:00:00',
                ]);
            }
        }

        // 5. Log Audit Awal (akan diselaraskan lagi oleh PengaturanSistemSeeder)
        $this->putById('log_audit', 'id_log_audit', [
            'id_log_audit' => 1,
            'id_pengguna' => $adminId,
            'id_peran' => 1,
            'aksi' => 'SEED_INIT',
            'modul' => 'sistem',
            'nama_tabel' => 'transaksi_simpanan',
            'id_data' => (string) $simpananRows->count(),
            'deskripsi' => 'Sinkronisasi transaksi keuangan & jurnal akuntansi murni dari data simpanan DESBUMI',
            'data_sebelumnya' => null,
            'data_sesudahnya' => json_encode(['resmi' => true, 'total_mutasi' => $simpananRows->count()]),
            'alamat_ip' => '127.0.0.1',
            'agen_pengguna' => 'KoperasiDESBUMISeeder/2.0',
            'created_at' => '2025-09-25 16:00:00',
            'updated_at' => '2025-09-25 16:00:00',
        ]);

        self::syncAllSequences();
    }
}
