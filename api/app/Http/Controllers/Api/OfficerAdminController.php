<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Str;
use App\Models\Officer;
use App\Models\User;
use App\Models\AuditLog;

class OfficerAdminController extends Controller
{
    /**
     * Tampilkan seluruh data pengurus
     */
    public function index()
    {
        $officers = Officer::with(['user', 'member'])
            ->orderBy('display_order', 'asc')
            ->get();

        return response()->json([
            'success' => true,
            'data' => $officers->map(function ($o) {
                return [
                    'id' => $o->id,
                    'user_id' => $o->user_id,
                    'name' => $o->user ? $o->user->name : '',
                    'username' => $o->user ? $o->user->username : '',
                    'email' => $o->user ? $o->user->email : '',
                    'phone' => $o->user ? $o->user->phone : '',
                    'position_title' => $o->position_title,
                    'role' => $o->role,
                    'role_tag' => $o->role_tag,
                    'duty' => $o->duty,
                    'sk_number' => $o->sk_number,
                    'term_start_year' => $o->term_start_year,
                    'term_end_year' => $o->term_end_year,
                    'badge_color' => $o->badge_color,
                    'avatar_url' => $o->avatar_url ?: ($o->user ? $o->user->avatar_url : null),
                    'display_order' => $o->display_order,
                    'is_public_displayed' => $o->is_public_displayed,
                    'status' => $o->status,
                    'must_change_password' => $o->user ? $o->user->must_change_password : false,
                    'initial_password_hint' => $o->user ? $o->user->initial_password_hint : null,
                    'appointed_at' => $o->appointed_at ? $o->appointed_at->format('Y-m-d') : null,
                    'member_id' => $o->member_id,
                ];
            }),
        ]);
    }

    /**
     * Tambah Akun Pengurus Baru (Ketua / Superadmin Only)
     */
    public function store(Request $request)
    {
        if (empty($request->input('member_id'))) {
            $request->merge(['member_id' => null]);
        }

        $memberUserId = null;
        if (!empty($request->input('member_id'))) {
            $m = \App\Models\Member::find($request->input('member_id'));
            if ($m && $m->user_id) {
                $memberUserId = $m->user_id;
            }
        }

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'username' => 'required|string|max:100|unique:users,username' . ($memberUserId ? ",{$memberUserId}" : ''),
            'email' => 'required|email|max:255|unique:users,email' . ($memberUserId ? ",{$memberUserId}" : ''),
            'phone' => 'required|string|max:30|unique:users,phone' . ($memberUserId ? ",{$memberUserId}" : ''),
            'position_title' => 'required|string|max:100',
            'role' => 'required|in:ketua,sekretaris,bendahara,pengawas',
            'role_tag' => 'nullable|string|max:100',
            'duty' => 'nullable|string',
            'sk_number' => 'nullable|string|max:100',
            'term_start_year' => 'required|integer',
            'term_end_year' => 'required|integer',
            'badge_color' => 'nullable|string|max:50',
            'initial_password' => 'nullable|string|min:6',
            'member_id' => 'nullable|exists:members,id',
            'display_order' => 'nullable|integer',
        ]);

        $currentUser = $request->user();
        $initialPassword = $validated['initial_password'] ?: 'KopPMI' . rand(1000, 9999);

        // 1. Buat User Account Baru atau Update jika promosi dari Member
        if ($memberUserId) {
            $newUser = User::findOrFail($memberUserId);
            $newUser->update([
                'name' => $validated['name'],
                'username' => $validated['username'],
                'email' => $validated['email'],
                'phone' => $validated['phone'],
                'role' => $validated['role'],
                'password' => Hash::make($initialPassword),
                'initial_password_hint' => $initialPassword,
                'is_active' => true,
            ]);
        } else {
            $newUser = User::create([
                'name' => $validated['name'],
                'username' => $validated['username'],
                'email' => $validated['email'],
                'phone' => $validated['phone'],
                'password' => Hash::make($initialPassword),
                'role' => $validated['role'],
                'is_active' => true,
                'must_change_password' => true,
                'initial_password_hint' => $initialPassword,
            ]);
        }

        // 2. Buat Officer Record
        $officer = Officer::create([
            'user_id' => $newUser->id,
            'member_id' => $validated['member_id'] ?? null,
            'position_title' => $validated['position_title'],
            'role' => $validated['role'],
            'role_tag' => $validated['role_tag'] ?? 'Pengurus Harian',
            'duty' => $validated['duty'] ?? null,
            'sk_number' => $validated['sk_number'] ?? null,
            'term_start_year' => $validated['term_start_year'],
            'term_end_year' => $validated['term_end_year'],
            'badge_color' => $validated['badge_color'] ?? 'emerald',
            'avatar_url' => null,
            'display_order' => $validated['display_order'] ?? 0,
            'is_public_displayed' => true,
            'status' => 'ACTIVE',
            'appointed_by_user_id' => $currentUser->id,
            'appointed_at' => now(),
        ]);

        // 3. Catat Audit Trail
        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => 'CREATE',
            'module' => 'PENGURUS',
            'entity_id' => (string) $officer->id,
            'description' => "Ketua menerbitkan akun pengurus baru {$newUser->name} ({$officer->position_title}) dengan No. SK {$officer->sk_number}.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Akun pengurus berhasil diterbitkan.',
            'data' => [
                'officer_id' => $officer->id,
                'user_id' => $newUser->id,
                'username' => $newUser->username,
                'initial_password' => $initialPassword,
            ],
        ]);
    }

    /**
     * Reset Password Awal Pengurus
     */
    public function resetPassword(Request $request, $id)
    {
        $officer = Officer::with('user')->findOrFail($id);
        $user = $officer->user;

        $newPassword = 'Reset' . rand(10000, 99999);
        $user->password = Hash::make($newPassword);
        $user->must_change_password = true;
        $user->initial_password_hint = $newPassword;
        $user->save();

        $currentUser = $request->user();
        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => 'UPDATE',
            'module' => 'PENGURUS',
            'entity_id' => (string) $officer->id,
            'description' => "Ketua mereset kata sandi awal untuk pengurus {$user->name}.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Password pengurus berhasil direset.',
            'new_password' => $newPassword,
        ]);
    }

    /**
     * Update Data Pengurus
     */
    public function update(Request $request, $id)
    {
        $officer = Officer::with('user')->findOrFail($id);
        $user = $officer->user;

        $validated = $request->validate([
            'name' => 'required|string|max:255',
            'position_title' => 'required|string|max:100',
            'role_tag' => 'nullable|string|max:100',
            'duty' => 'nullable|string',
            'sk_number' => 'nullable|string|max:100',
            'term_start_year' => 'required|integer',
            'term_end_year' => 'required|integer',
            'badge_color' => 'nullable|string|max:50',
            'status' => 'required|in:ACTIVE,INACTIVE,DEMISIONER',
            'display_order' => 'nullable|integer',
            'is_public_displayed' => 'nullable|boolean',
        ]);

        $user->name = $validated['name'];
        $user->save();

        $officer->fill($validated);
        $officer->save();

        $currentUser = $request->user();
        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => 'UPDATE',
            'module' => 'PENGURUS',
            'entity_id' => (string) $officer->id,
            'description' => "Memperbarui profil data kepengurusan {$user->name}.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Data pengurus berhasil diperbarui.',
            'data' => $officer,
        ]);
    }
}
