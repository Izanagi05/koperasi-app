<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Auth;
use App\Models\User;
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

        // Hapus token lama jika ada
        $user->tokens()->delete();

        // Buat token baru Sanctum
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
            ],
        ]);
    }

    /**
     * Dapatkan profil pengguna saat ini
     */
    public function me(Request $request)
    {
        $user = $request->user();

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
            ],
        ]);
    }
}
