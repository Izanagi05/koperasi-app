<?php

namespace Database\Seeders;

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;

class AnggotaSeeder extends BaseModularSeeder
{
    public function run(): void
    {
        // Reset sementara relasi id_pengguna agar tidak bentrok unique constraint saat update id_anggota
        DB::table('anggota')->update(['id_pengguna' => null]);

        $jsonPath = file_exists(database_path('seeders/data/excel_members_juli.json'))
            ? database_path('seeders/data/excel_members_juli.json')
            : storage_path('app/excel_members_juli.json');
        $membersData = file_exists($jsonPath)
            ? (json_decode((string) file_get_contents($jsonPath), true) ?: [])
            : [];

        $usersByEmail = DB::table('users')->pluck('id', 'email')->all();

        $usedUsernames = [];
        foreach ($membersData as $item) {
            $no = (int) $item['no'];
            $nama = trim((string) $item['nama']);
            $desbumi = trim((string) ($item['desbumi'] ?? 'Juntinyuat'));
            $saldoPokok = (float) ($item['saldo_pokok'] ?? 0);
            $saldoWajib = (float) ($item['saldo_wajib'] ?? 0);
            $saldoTotal = (float) ($item['saldo_total'] ?? 0);
            $keterangan = trim((string) ($item['keterangan'] ?? ''));

            $cleanName = Str::slug($nama, '_');
            $cleanName = preg_replace('/[^a-z0-9_]/', '', strtolower($cleanName));
            if (empty($cleanName)) {
                $cleanName = 'anggota_' . $no;
            }

            $username = $cleanName;
            if (in_array($username, $usedUsernames, true)) {
                $username = $cleanName . '_' . $no;
            }
            $usedUsernames[] = $username;

            $email = "{$username}@koperasi.id";
            $userId = $usersByEmail[$email] ?? (6 + $no);

            $nomorAnggota = sprintf('AGT-2025-%03d', $no);
            $nomorRegister = sprintf('REG-2025-%03d', $no);
            $nik = '321201' . sprintf('%010d', 8800000000 + $no);
            $phone = '0812' . sprintf('%08d', 20250000 + $no);

            $isOfficer = in_array($username, [
                'ashen_kuraesin',
                'wiwin_c',
                'nurliawati',
                'winda_meylani',
                'laely_khiyaroh',
            ], true);
            $isActiveMember = $isOfficer || ($saldoTotal > 0 || $saldoPokok > 0 || $saldoWajib > 0);
            $statusKeanggotaan = $isActiveMember ? 'aktif' : 'menunggu_sp';

            $occupation = 'Purna PMI & Wirausaha Desa';
            if (stripos($keterangan, 'Singapura') !== false || stripos($keterangan, 'PMI Aktif') !== false) {
                $occupation = 'Pekerja Migran Aktif (Singapura)';
            } elseif (stripos($nama, 'Kuwu') !== false) {
                $occupation = 'Kuwu / Tokoh Masyarakat Desa';
            } elseif (stripos($desbumi, 'Migrant CARE') !== false) {
                $occupation = 'Pendamping Komunitas Migrant CARE';
            }

            $desaFull = stripos($desbumi, 'Migrant CARE') !== false
                ? 'Sekretariat Migrant CARE Indramayu'
                : "Desa {$desbumi}";
            $address = "{$desaFull}, Blok Desa RT 01/01, Kab. Indramayu, Jawa Barat";
            $gender = (stripos($nama, 'Eko') !== false || stripos($nama, 'Wanidi') !== false)
                ? 'laki-laki'
                : 'perempuan';
            $birthDate = sprintf('19%02d-%02d-%02d', 75 + ($no % 20), ($no % 12) + 1, ($no % 27) + 1);

            $this->putById('anggota', 'id_anggota', [
                'id_anggota' => $no,
                'id_pengguna' => $userId,
                'nomor_anggota' => $nomorAnggota,
                'nomor_register' => $nomorRegister,
                'nama_lengkap' => $nama,
                'nik' => $nik,
                'foto_ktp' => 'ktp/sample-ktp-' . $no . '.jpg',
                'tempat_lahir' => $desbumi ?: 'Indramayu',
                'tanggal_lahir' => $birthDate,
                'jenis_kelamin' => $gender,
                'alamat' => $address,
                'nomor_telepon' => $phone,
                'email' => $email,
                'pekerjaan' => $occupation,
                'nama_perusahaan' => 'DESBUMI ' . ($desbumi ?: 'Indramayu'),
                'jabatan' => $keterangan !== '' ? $keterangan : ('Anggota DESBUMI ' . $desbumi),
                'alamat_pekerjaan' => $desaFull . ', Kabupaten Indramayu',
                'status_keanggotaan' => $statusKeanggotaan,
                'diaktifkan_pada' => $isActiveMember ? '2025-01-02 09:00:00' : null,
                'dinonaktifkan_pada' => null,
                'created_at' => '2025-01-02 08:30:00',
                'updated_at' => self::UPDATED_AT,
            ]);
        }
    }
}
