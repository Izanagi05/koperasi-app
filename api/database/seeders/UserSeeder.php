<?php

namespace Database\Seeders;

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;

class UserSeeder extends BaseModularSeeder
{
    /**
     * Pemetaan peran kepengurusan resmi ke username anggota DESBUMI.
     *
     * KETUA      : Ashen Kuraesin (No. 2)
     * BENDAHARA  : Wiwin C        (No. 10)
     * SEKRETARIS : Nurliawati     (No. 21)
     * PENGAWAS   : Winda Meylani  (No. 33) & Laely Khiyaroh (No. 34)
     */
    private const OFFICER_ROLE_BY_USERNAME = [
        'ashen_kuraesin' => 4, // ketua
        'wiwin_c'        => 5, // bendahara
        'nurliawati'     => 6, // sekretaris
        'winda_meylani'  => 7, // pengawas
        'laely_khiyaroh' => 7, // pengawas
    ];

    public function run(): void
    {
        $adminPasswordHash = Hash::make('admin123');
        $officerPasswordHash = Hash::make('password123');
        $memberPasswordHash = Hash::make('default123');

        // 1. Akun Administrator Sistem IT (ID 1 & ID 6)
        $systemAdmins = [
            1 => [
                'name' => 'Administrator Koperasi',
                'email' => 'admin@koperasi.id',
                'id_peran' => 1, // admin
                'password' => $adminPasswordHash,
            ],
            6 => [
                'name' => 'Super Administrator Koperasi',
                'email' => 'superadmin@koperasi.id',
                'id_peran' => 1, // admin
                'password' => $adminPasswordHash,
            ],
        ];

        foreach ($systemAdmins as $id => $person) {
            $this->putById('users', 'id', [
                'id' => $id,
                'name' => $person['name'],
                'email' => $person['email'],
                'email_verified_at' => self::CREATED_AT,
                'password' => $person['password'],
                'id_peran' => $person['id_peran'],
                'status' => 'aktif',
                'remember_token' => null,
                'created_at' => self::CREATED_AT,
                'updated_at' => self::UPDATED_AT,
            ]);
        }

        // 2. 48 Akun Anggota Resmi DESBUMI (ID 7 s/d 54), termasuk 5 Akun Kepengurusan Aktif
        $jsonPath = file_exists(database_path('seeders/data/excel_members_juli.json'))
            ? database_path('seeders/data/excel_members_juli.json')
            : storage_path('app/excel_members_juli.json');
        $membersData = file_exists($jsonPath)
            ? (json_decode((string) file_get_contents($jsonPath), true) ?: [])
            : [];

        $usedUsernames = [];
        foreach ($membersData as $item) {
            $no = (int) $item['no'];
            $nama = trim((string) $item['nama']);
            $saldoPokok = (float) ($item['saldo_pokok'] ?? 0);
            $saldoWajib = (float) ($item['saldo_wajib'] ?? 0);
            $saldoTotal = (float) ($item['saldo_total'] ?? 0);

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
            $isActiveMember = ($saldoTotal > 0 || $saldoPokok > 0 || $saldoWajib > 0);
            $officerRoleId = self::OFFICER_ROLE_BY_USERNAME[$username] ?? null;

            $roleId = $officerRoleId ?? ($isActiveMember ? 3 : 2); // 3 = anggota, 2 = calon_anggota
            $passwordHash = $officerRoleId !== null ? $officerPasswordHash : $memberPasswordHash;

            $userId = 6 + $no; // ID 7 s/d 54

            $this->putById('users', 'id', [
                'id' => $userId,
                'name' => $nama,
                'email' => $email,
                'email_verified_at' => self::CREATED_AT,
                'password' => $passwordHash,
                'id_peran' => $roleId,
                'status' => 'aktif',
                'remember_token' => null,
                'created_at' => '2025-01-02 08:00:00',
                'updated_at' => self::UPDATED_AT,
            ]);
        }

        // 3. Migrasikan & bersihkan akun pengurus fiktif lama (ID 2..5) bila masih ada di DB
        $legacyMap = [
            2 => 8,  // Ketua: Ashen Kuraesin
            3 => 16, // Bendahara: Wiwin C
            4 => 27, // Sekretaris: Nurliawati
            5 => 40, // Pengawas: Laely Khiyaroh
        ];

        $this->reassignLegacyUserIds($legacyMap);
        DB::table('users')->whereIn('id', array_keys($legacyMap))->delete();
    }

    private function reassignLegacyUserIds(array $map): void
    {
        $existing = DB::table('users')->whereIn('id', array_keys($map))->pluck('id')->all();
        if (empty($existing)) {
            return;
        }

        if (DB::getDriverName() === 'pgsql') {
            $fkRows = DB::select("
                SELECT DISTINCT kcu.table_name, kcu.column_name
                FROM information_schema.table_constraints tc
                JOIN information_schema.key_column_usage kcu
                    ON tc.constraint_name = kcu.constraint_name
                   AND tc.table_schema = kcu.table_schema
                JOIN information_schema.constraint_column_usage ccu
                    ON ccu.constraint_name = tc.constraint_name
                   AND ccu.table_schema = tc.table_schema
                WHERE tc.constraint_type = 'FOREIGN KEY'
                  AND tc.table_schema = current_schema()
                  AND ccu.table_name = 'users'
            ");

            foreach ($fkRows as $row) {
                foreach ($map as $oldId => $newId) {
                    DB::table($row->table_name)->where($row->column_name, $oldId)->update([$row->column_name => $newId]);
                }
            }

            return;
        }

        $targets = [
            ['anggota', 'id_pengguna'],
            ['transaksi_simpanan', 'dicatat_oleh'],
            ['pinjaman', 'id_penyetuju_satu'],
            ['pinjaman', 'id_penyetuju_dua'],
            ['pinjaman', 'terakhir_diubah_oleh'],
            ['pencairan_pinjaman', 'diproses_oleh'],
            ['pembayaran_pinjaman', 'dicatat_oleh'],
            ['pembayaran_pinjaman', 'diverifikasi_oleh'],
            ['transaksi_keuangan', 'dicatat_oleh'],
            ['transaksi_keuangan', 'diverifikasi_oleh'],
            ['jurnal_umum', 'dibuat_oleh'],
            ['jurnal_umum', 'diposting_oleh'],
            ['periode_akuntansi', 'dibuat_oleh'],
            ['periode_akuntansi', 'ditutup_oleh'],
            ['pengaturan_sistem', 'diperbarui_oleh'],
            ['pembelian_barang', 'dicatat_oleh'],
            ['penjualan_barang', 'dicatat_oleh'],
            ['periode_shu', 'dibuat_oleh'],
            ['periode_shu', 'disetujui_oleh'],
            ['hasil_shu_penerima', 'id_pengguna'],
            ['pembayaran_shu', 'diproses_oleh'],
            ['log_audit', 'id_pengguna'],
            ['notifikasi_siaran', 'dibuat_oleh'],
            ['user_social_accounts', 'user_id'],
        ];

        foreach ($targets as [$table, $column]) {
            if (!Schema::hasTable($table) || !Schema::hasColumn($table, $column)) {
                continue;
            }
            foreach ($map as $oldId => $newId) {
                DB::table($table)->where($column, $oldId)->update([$column => $newId]);
            }
        }
    }
}
