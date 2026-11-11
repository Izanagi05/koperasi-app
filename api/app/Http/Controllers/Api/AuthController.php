<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Auth;
use App\Models\User;
use App\Models\UserSocialAccount;
use App\Models\AuditLog;
use App\Services\ImageCompressionService;

class AuthController extends Controller
{
    /**
     * Otentikasi login pengguna
     */
    public function login(Request $request)
    {
        $login = $request->input('login') ?? $request->input('identifier') ?? $request->input('username');
        if (!$login || !$request->filled('password')) {
            return response()->json([
                'success' => false,
                'message' => 'Username/email dan password wajib diisi.',
                'errors' => [
                    'login' => [!$login ? 'The login field is required.' : null],
                    'password' => [!$request->filled('password') ? 'The password field is required.' : null],
                ],
            ], 422);
        }

        $user = User::where('username', $login)
            ->orWhere('email', $login)
            ->orWhere('phone', $login)
            ->first();

        if (!$user) {
            $member = \App\Models\Member::where('nik', $login)
                ->orWhere('member_number', $login)
                ->first();
            if ($member && $member->user_id) {
                $user = User::find($member->user_id);
            }
        }

        if (!$user || !Hash::check($request->input('password'), $user->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Username atau password yang Anda masukkan salah.',
            ], 401);
        }

        if (!$user->is_active) {
            return response()->json([
                'success' => false,
                'message' => 'Akun Anda dinonaktifkan. Silakan hubungi pengurus koperasi.',
            ], 403);
        }

        // Buat token baru Sanctum (tanpa menghapus token aktif di perangkat lain seperti HP/Web)
        $token = $user->createToken('auth-token')->plainTextToken;

        // Catat Audit Log
        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'LOGIN',
            'module' => 'PENGATURAN',
            'entity_id' => (string) $user->id,
            'description' => "Pengguna {$user->name} ({$user->role}) berhasil login.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Login berhasil.',
            'token' => $token,
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'username' => $user->username,
                'email' => $user->email,
                'phone' => $user->phone,
                'role' => $user->role,
                'avatar_url' => $user->avatar_url ? (str_starts_with($user->avatar_url, 'http') ? $user->avatar_url : url($user->avatar_url)) : null,
                'must_change_password' => $user->must_change_password,
                'officer' => $user->officer,
                'member' => $user->member,
                'social_accounts' => $user->socialAccounts,
            ],
        ]);
    }

    /**
     * Dapatkan profil pengguna saat ini
     */
    public function me(Request $request)
    {
        $user = $request->user();
        if ($user) {
            $user = $user->fresh(['officer', 'member', 'socialAccounts']) ?? $user;
        }

        return response()->json([
            'success' => true,
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'username' => $user->username,
                'email' => $user->email,
                'phone' => $user->phone,
                'role' => $user->role,
                'avatar_url' => $user->avatar_url ? (str_starts_with($user->avatar_url, 'http') ? $user->avatar_url : url($user->avatar_url)) : null,
                'must_change_password' => $user->must_change_password,
                'officer' => $user->officer,
                'member' => $user->member,
                'social_accounts' => $user->socialAccounts,
            ],
        ]);
    }

    /**
     * Logout pengguna
     */
    public function logout(Request $request)
    {
        $user = $request->user();

        if ($user) {
            $user->currentAccessToken()->delete();

            AuditLog::create([
                'user_id' => $user->id,
                'user_name' => $user->name,
                'user_role' => $user->role,
                'action' => 'LOGOUT',
                'module' => 'PENGATURAN',
                'entity_id' => (string) $user->id,
                'description' => "Pengguna {$user->name} logout dari sistem.",
                'ip_address' => $request->ip(),
                'user_agent' => $request->userAgent(),
                'created_at' => now(),
            ]);
        }

        return response()->json([
            'success' => true,
            'message' => 'Logout berhasil.',
        ]);
    }

    /**
     * Ganti password (termasuk reset password awal)
     */
    public function changePassword(Request $request)
    {
        $request->validate([
            'current_password' => 'required|string',
            'new_password' => 'required|string|min:6',
        ]);

        $user = $request->user();

        if (!Hash::check($request->input('current_password'), $user->password)) {
            return response()->json([
                'success' => false,
                'message' => 'Password saat ini tidak sesuai.',
            ], 422);
        }

        $user->password = Hash::make($request->input('new_password'));
        $user->must_change_password = false;
        $user->initial_password_hint = null;
        $user->save();

        // OWASP A07: Cabut sesi aktif lainnya setelah ganti password
        if ($user->currentAccessToken()) {
            $user->tokens()->where('id', '!=', $user->currentAccessToken()->id)->delete();
        }

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'UPDATE',
            'module' => 'PENGATURAN',
            'entity_id' => (string) $user->id,
            'description' => "Pengguna {$user->name} mengganti kata sandi akun.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Password berhasil diperbarui.',
        ]);
    }

    /**
     * Perbarui data profil akun pengguna
     */
    public function updateProfile(Request $request)
    {
        $user = $request->user();

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'phone' => 'nullable|string|max:30',
            'email' => 'nullable|email|max:255|unique:users,email,' . $user->id,
            'avatar_url' => 'nullable|string',
            'address' => 'nullable|string',
        ]);

        if (!empty($validated['avatar_url'])) {
            $compressedAvatar = ImageCompressionService::compressAndSave($validated['avatar_url'], 'avatars', 600, 600, 85);
            if ($compressedAvatar) {
                $validated['avatar_url'] = $compressedAvatar;
            }
        }

        $user->name = $validated['name'];
        if (array_key_exists('phone', $validated)) {
            $user->phone = $validated['phone'];
        }
        if (array_key_exists('email', $validated)) {
            $user->email = $validated['email'];
        }
        if (array_key_exists('avatar_url', $validated)) {
            $user->avatar_url = $validated['avatar_url'];
        }
        $user->save();

        // Sinkronisasi ke profil Anggota jika ada relasi
        if ($user->member) {
            $user->member->full_name = $user->name;
            if (array_key_exists('phone', $validated)) {
                $user->member->phone = $user->phone;
            }
            if (array_key_exists('email', $validated)) {
                $user->member->email = $user->email;
            }
            if (array_key_exists('address', $validated) && $validated['address']) {
                $user->member->address = $validated['address'];
            }
            $user->member->save();
        }

        // Note: Foto profil akun pengguna (Pengaturan Profil) tidak disinkronisasi ke avatar struktur pengurus CMS
        // agar foto landing page struktur pengurus sepenuhnya independen diatur lewat CMS


        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'UPDATE',
            'module' => 'PENGATURAN',
            'entity_id' => (string) $user->id,
            'description' => "Pengguna {$user->name} memperbarui data profil akun.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Profil berhasil diperbarui.',
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'username' => $user->username,
                'email' => $user->email,
                'phone' => $user->phone,
                'role' => $user->role,
                'avatar_url' => $user->avatar_url ? (str_starts_with($user->avatar_url, 'http') ? $user->avatar_url : url($user->avatar_url)) : null,
                'must_change_password' => $user->must_change_password,
                'officer' => $user->officer,
                'member' => $user->member,
                'social_accounts' => $user->socialAccounts,
            ],
        ]);
    }

    /**
     * Helper untuk mengenali pengguna aktif baik dari Bearer Token Sanctum
     * maupun fallback identitas sesi jika token lama sempat terhapus
     */
    private function resolveUserForSocialAction(Request $request): ?User
    {
        $user = $request->user('sanctum') ?? $request->user();
        if ($user) {
            return $user;
        }

        $userId = $request->input('user_id') ?? $request->query('user_id');
        if ($userId && is_numeric($userId)) {
            $found = User::find((int) $userId);
            if ($found) return $found;
        }

        $identifier = $request->input('user_email')
            ?? $request->input('identifier')
            ?? $request->query('user_email');
        if ($identifier) {
            $cleanId = trim((string) $identifier);
            $found = User::where('email', $cleanId)
                ->orWhere('username', $cleanId)
                ->orWhere('phone', $cleanId)
                ->first();
            if ($found) return $found;

            $member = \App\Models\Member::where('nik', $cleanId)
                ->orWhere('member_number', $cleanId)
                ->orWhere('email', $cleanId)
                ->first();
            if ($member && $member->user_id) {
                $found = User::find($member->user_id);
                if ($found) return $found;
            }
        }

        $role = $request->input('user_role') ?? $request->query('user_role');
        if ($role) {
            $found = User::where('role', strtolower(trim((string) $role)))->first();
            if ($found) return $found;
        }

        return null;
    }

    /**
     * Ambil daftar akun sosial (Google, Apple, Facebook) yang tertaut pada akun ini dari Database
     */
    public function getSocialAccounts(Request $request)
    {
        $user = $this->resolveUserForSocialAction($request);
        if (!$user) {
            return response()->json([
                'success' => true,
                'data' => [],
            ]);
        }

        $accounts = UserSocialAccount::where('user_id', $user->id)
            ->orderBy('updated_at', 'desc')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $accounts,
        ]);
    }

    /**
     * Tautkan akun SSO (Google / Apple ID / Facebook) ke akun Koperasi di Database PostgreSQL
     */
    public function linkSocialAccount(Request $request)
    {
        $validated = $request->validate([
            'provider' => 'required|string|in:google,apple,facebook',
            'provider_email' => 'required|email|max:191',
            'provider_id' => 'nullable|string|max:191',
            'provider_name' => 'nullable|string|max:191',
            'avatar_url' => 'nullable|string',
        ]);

        $user = $this->resolveUserForSocialAction($request);
        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Sesi akun tidak ditemukan. Silakan keluar lalu login kembali terlebih dahulu.',
            ], 401);
        }

        $provider = strtolower(trim($validated['provider']));
        $email = strtolower(trim($validated['provider_email']));

        // Cek apakah email SSO ini sudah dipakai oleh akun Koperasi lain di DB
        $existingOther = UserSocialAccount::where('provider', $provider)
            ->whereRaw('LOWER(provider_email) = ?', [$email])
            ->where('user_id', '!=', $user->id)
            ->first();

        if ($existingOther) {
            return response()->json([
                'success' => false,
                'message' => "Akun " . strtoupper($provider) . " ({$email}) sudah tertaut pada akun anggota/pengurus lain.",
            ], 422);
        }

        $social = UserSocialAccount::updateOrCreate(
            [
                'user_id' => $user->id,
                'provider' => $provider,
            ],
            [
                'provider_id' => $validated['provider_id'] ?? ('sso_' . $provider . '_' . $user->id),
                'provider_email' => $email,
                'provider_name' => $validated['provider_name'] ?? $user->name,
                'avatar_url' => $validated['avatar_url'] ?? $user->avatar_url,
            ]
        );

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'UPDATE',
            'module' => 'PENGATURAN',
            'entity_id' => (string) $user->id,
            'description' => "Menautkan akun SSO " . strtoupper($provider) . " ({$email}) ke akun Koperasi.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        // Jika request tadi masuk tanpa token Sanctum yang valid, terbitkan token baru agar sesi HP pulih
        $freshToken = null;
        if (!$request->user('sanctum')) {
            $freshToken = $user->createToken('auth-token-restored')->plainTextToken;
        }

        return response()->json([
            'success' => true,
            'message' => "Akun " . strtoupper($provider) . " ({$email}) berhasil ditautkan ke database.",
            'data' => $social,
            'social_accounts' => UserSocialAccount::where('user_id', $user->id)->get(),
            'token' => $freshToken,
        ]);
    }

    /**
     * Putuskan tautan akun SSO dari Database PostgreSQL
     */
    public function unlinkSocialAccount(Request $request, string $provider)
    {
        $user = $this->resolveUserForSocialAction($request);
        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Sesi akun tidak ditemukan.',
            ], 401);
        }

        $cleanProvider = strtolower(trim($provider));

        $deleted = UserSocialAccount::where('user_id', $user->id)
            ->where('provider', $cleanProvider)
            ->delete();

        if ($deleted) {
            AuditLog::create([
                'user_id' => $user->id,
                'user_name' => $user->name,
                'user_role' => $user->role,
                'action' => 'DELETE',
                'module' => 'PENGATURAN',
                'entity_id' => (string) $user->id,
                'description' => "Memutuskan tautan akun SSO " . strtoupper($cleanProvider) . " dari akun Koperasi.",
                'ip_address' => $request->ip(),
                'user_agent' => $request->userAgent(),
                'created_at' => now(),
            ]);
        }

        return response()->json([
            'success' => true,
            'message' => "Tautan akun " . strtoupper($cleanProvider) . " berhasil diputuskan.",
            'social_accounts' => UserSocialAccount::where('user_id', $user->id)->get(),
        ]);
    }

    /**
     * Daftar akun SSO yang sudah ditautkan pada database (untuk Account Chooser SSO)
     */
    public function getPublicLinkedAccounts(Request $request)
    {
        $provider = strtolower(trim($request->query('provider', 'google')));
        $rows = UserSocialAccount::with('user')
            ->where('provider', $provider)
            ->orderBy('updated_at', 'desc')
            ->get()
            ->map(function ($item) {
                return [
                    'provider' => $item->provider,
                    'email' => $item->provider_email,
                    'displayName' => $item->provider_name ?? $item->user?->name ?? 'Anggota Koperasi',
                    'memberFullName' => $item->user?->name ?? 'Anggota Koperasi',
                    'role' => $item->user?->role ?? 'anggota',
                    'linkedAt' => $item->updated_at ? $item->updated_at->format('d M Y, H:i') : '',
                ];
            });

        return response()->json([
            'success' => true,
            'data' => $rows,
        ]);
    }

    /**
     * Otentikasi Login SSO (Google / Apple ID / Facebook) langsung via Database PostgreSQL
     * Tanpa perlu menyimpan password di perangkat lokal (menerbitkan Token Sanctum baru)
     */
    public function socialLogin(Request $request)
    {
        $validated = $request->validate([
            'provider' => 'required|string|in:google,apple,facebook',
            'provider_email' => 'required|email',
            'provider_id' => 'nullable|string',
        ]);

        $provider = strtolower(trim($validated['provider']));
        $email = strtolower(trim($validated['provider_email']));

        $socialLink = UserSocialAccount::with('user')
            ->where('provider', $provider)
            ->whereRaw('LOWER(provider_email) = ?', [$email])
            ->first();

        $user = $socialLink?->user;

        // Jika belum ada di tabel user_social_accounts namun email sama persis dengan email utama di tabel users
        if (!$user) {
            $directUser = User::whereRaw('LOWER(email) = ?', [$email])->first();
            if ($directUser) {
                $user = $directUser;
                UserSocialAccount::firstOrCreate(
                    ['user_id' => $user->id, 'provider' => $provider],
                    [
                        'provider_id' => $validated['provider_id'] ?? ('sso_' . $provider . '_' . $user->id),
                        'provider_email' => $email,
                        'provider_name' => $user->name,
                        'avatar_url' => $user->avatar_url,
                    ]
                );
            }
        }

        if (!$user) {
            $providerLabel = $provider === 'apple' ? 'Apple ID' : ($provider === 'facebook' ? 'Facebook' : 'Google');
            return response()->json([
                'success' => false,
                'message' => "Akun {$providerLabel} ({$email}) belum ditautkan ke akun Koperasi mana pun di database. Silakan login dengan Email/NIK terlebih dahulu lalu hubungkan di Pengaturan Akun.",
            ], 404);
        }

        if (!$user->is_active) {
            return response()->json([
                'success' => false,
                'message' => 'Akun Koperasi Anda sedang dinonaktifkan. Silakan hubungi pengurus.',
            ], 403);
        }

        // Terbitkan token Sanctum baru (tanpa menghapus sesi aktif di perangkat lain)
        $token = $user->createToken('auth-token-sso-' . $provider)->plainTextToken;

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'LOGIN',
            'module' => 'PENGATURAN',
            'entity_id' => (string) $user->id,
            'description' => "Pengguna {$user->name} ({$user->role}) login via SSO " . strtoupper($provider) . " ({$email}).",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Login SSO berhasil.',
            'token' => $token,
            'user' => [
                'id' => $user->id,
                'name' => $user->name,
                'username' => $user->username,
                'email' => $user->email,
                'phone' => $user->phone,
                'role' => $user->role,
                'avatar_url' => $user->avatar_url ? (str_starts_with($user->avatar_url, 'http') ? $user->avatar_url : url($user->avatar_url)) : null,
                'must_change_password' => $user->must_change_password,
                'officer' => $user->officer,
                'member' => $user->member,
                'social_accounts' => $user->socialAccounts,
            ],
        ]);
    }

    /**
     * Fallback jembatan pengembangan lokal (Hot-Reload USB) untuk membuka Intent
     * WhatsApp / Browser atau menyimpan & memindai dokumen PNG ke Galeri/Download perangkat.
     */
    public function deviceHelper(Request $request)
    {
        $action = $request->input('action');
        $adbCandidates = [
            getenv('LOCALAPPDATA') ? getenv('LOCALAPPDATA') . '\\Android\\Sdk\\platform-tools\\adb.exe' : null,
            'C:\\Users\\satri\\AppData\\Local\\Android\\Sdk\\platform-tools\\adb.exe',
            'adb',
        ];

        $adbBin = 'adb';
        foreach ($adbCandidates as $candidate) {
            if ($candidate && file_exists($candidate)) {
                $adbBin = '"' . $candidate . '"';
                break;
            }
        }

        if ($action === 'open_url') {
            $url = trim((string) $request->input('url', ''));
            if ($url === '') {
                return response()->json(['success' => false, 'message' => 'URL kosong.'], 422);
            }

            // Jika tautan wa.me, utamakan skema whatsapp://send agar langsung masuk ke aplikasi WhatsApp
            $targetUri = $url;
            if (str_contains($url, 'wa.me/')) {
                $parsed = parse_url($url);
                $phone = isset($parsed['path']) ? preg_replace('/[^0-9]/', '', $parsed['path']) : '';
                $query = [];
                if (!empty($parsed['query'])) {
                    parse_str($parsed['query'], $query);
                }
                $text = $query['text'] ?? '';
                if ($phone !== '') {
                    $waUri = 'whatsapp://send?phone=' . $phone . '&text=' . rawurlencode($text);
                    $cmdWa = $adbBin . ' shell am start -a android.intent.action.VIEW -d ' . escapeshellarg($waUri) . ' 2>&1';
                    $outWa = shell_exec($cmdWa);
                    if ($outWa && !str_contains($outWa, 'Error:')) {
                        return response()->json(['success' => true, 'mode' => 'whatsapp_app', 'output' => $outWa]);
                    }
                }
            }

            $cmd = $adbBin . ' shell am start -a android.intent.action.VIEW -d ' . escapeshellarg($targetUri) . ' 2>&1';
            $out = shell_exec($cmd);
            return response()->json([
                'success' => $out && !str_contains($out, 'Error:'),
                'mode' => 'browser_intent',
                'output' => $out,
            ]);
        }

        if ($action === 'save_file') {
            $base64 = (string) $request->input('bytes_base64', '');
            $fileName = preg_replace('/[^A-Za-z0-9._-]/', '_', (string) $request->input('file_name', 'Dokumen_Koperasi.png'));
            if ($base64 === '') {
                return response()->json(['success' => false, 'message' => 'Data file kosong.'], 422);
            }

            $binary = base64_decode($base64, true);
            if ($binary === false) {
                return response()->json(['success' => false, 'message' => 'Format base64 tidak valid.'], 422);
            }

            $tmpPath = storage_path('app/' . $fileName);
            file_put_contents($tmpPath, $binary);

            $deviceDownloadPath = '/sdcard/Download/' . $fileName;
            $devicePicturesDir = '/sdcard/Pictures/MigrantCare';
            $devicePicturesPath = $devicePicturesDir . '/' . $fileName;

            shell_exec($adbBin . ' shell mkdir -p ' . escapeshellarg($devicePicturesDir) . ' 2>&1');
            $outDl = shell_exec($adbBin . ' push ' . escapeshellarg($tmpPath) . ' ' . escapeshellarg($deviceDownloadPath) . ' 2>&1');
            $outPic = shell_exec($adbBin . ' push ' . escapeshellarg($tmpPath) . ' ' . escapeshellarg($devicePicturesPath) . ' 2>&1');

            shell_exec($adbBin . ' shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d ' . escapeshellarg('file:///storage/emulated/0/Download/' . $fileName) . ' 2>&1');
            shell_exec($adbBin . ' shell am broadcast -a android.intent.action.MEDIA_SCANNER_SCAN_FILE -d ' . escapeshellarg('file:///storage/emulated/0/Pictures/MigrantCare/' . $fileName) . ' 2>&1');

            @unlink($tmpPath);

            return response()->json([
                'success' => true,
                'saved_download' => $deviceDownloadPath,
                'saved_gallery' => $devicePicturesPath,
                'output' => trim(($outDl ?? '') . ' ' . ($outPic ?? '')),
            ]);
        }

        return response()->json(['success' => false, 'message' => 'Action tidak dikenali.'], 400);
    }
}
