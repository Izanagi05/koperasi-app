<?php

namespace Database\Seeders;

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;

class UserSeeder extends BaseModularSeeder
{
    public function run(): void
    {
        $adminPasswordHash = Hash::make('admin123');
        $officerPasswordHash = Hash::make('password123');
        $memberPasswordHash = Hash::make('default123');

        // 1. Akun Pengurus & Sistem Resmi (ID 1 s/d 6)
        $officers = [
            1 => [
                'name' => 'Administrator Koperasi',
                'email' => 'admin@koperasi.id',
                'id_peran' => 1, // admin
                'password' => $adminPasswordHash,
            ],
            2 => [
                'name' => 'Drs. H. Bambang Soedirman, M.M.',
                'email' => 'ketua@koperasi.id',
                'id_peran' => 4, // ketua
                'password' => $officerPasswordHash,
            ],
            3 => [
                'name' => 'Hj. Nurul Hidayati, S.E.',
                'email' => 'bendahara@koperasi.id',
                'id_peran' => 5, // bendahara
                'password' => $officerPasswordHash,
            ],
            4 => [
                'name' => 'Ahmad Fauzi, S.Kom.',
                'email' => 'sekretaris@koperasi.id',
                'id_peran' => 6, // sekretaris
                'password' => $officerPasswordHash,
            ],
            5 => [
                'name' => 'Prof. Ir. Suyanto, Ph.D.',
                'email' => 'pengawas@koperasi.id',
                'id_peran' => 7, // pengawas
                'password' => $officerPasswordHash,
            ],
            6 => [
                'name' => 'Super Administrator Koperasi',
                'email' => 'superadmin@koperasi.id',
                'id_peran' => 1, // admin
                'password' => $adminPasswordHash,
            ],
        ];

        foreach ($officers as $id => $person) {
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

        // 2. 47 Akun Anggota Resmi DESBUMI (ID 7 s/d 53) dari Buku Keuangan Juli 2025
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
            $roleId = $isActiveMember ? 3 : 2; // 3 = anggota, 2 = calon_anggota

            $userId = 6 + $no; // ID 7 s/d 53

            $this->putById('users', 'id', [
                'id' => $userId,
                'name' => $nama,
                'email' => $email,
                'email_verified_at' => self::CREATED_AT,
                'password' => $memberPasswordHash,
                'id_peran' => $roleId,
                'status' => 'aktif',
                'remember_token' => null,
                'created_at' => '2025-01-02 08:00:00',
                'updated_at' => self::UPDATED_AT,
            ]);
        }
    }
}
