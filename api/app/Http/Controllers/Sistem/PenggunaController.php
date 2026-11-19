<?php

namespace App\Http\Controllers\Sistem;

use App\Http\Controllers\Controller;
use App\Models\Sistem\Peran;
use App\Models\User;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Validation\Rule;
use Throwable;

class PenggunaController extends Controller
{
    private function formatUser(User $u): array
    {
        $rawRole = strtolower(trim($u->peran?->nama ?? 'anggota'));
        // Petakan role 'admin' ke 'ketua' pada kontrak UI atau pertahankan role kanonik
        $roleName = $rawRole === 'admin' ? 'ketua' : $rawRole;
        $emailPrefix = strstr((string) $u->email, '@', true) ?: ($u->email ?: strtolower(preg_replace('/\s+/', '', $u->name)));

        return [
            'id' => (string) $u->id,
            'name' => $u->name,
            'username' => $emailPrefix,
            'email' => $u->email ?? '-',
            'role' => $roleName,
            'rawRole' => $rawRole,
            'isActive' => $u->status === 'aktif',
            'memberId' => $u->anggota ? (string) $u->anggota->id_anggota : null,
            'memberNumber' => $u->anggota?->nomor_anggota,
            'phone' => $u->anggota?->nomor_telepon,
            'source' => 'REGISTERED',
        ];
    }

    /**
     * Menampilkan daftar seluruh pengguna untuk panel admin (Ketua, Sekretaris, Admin).
     */
    public function index(Request $request): JsonResponse
    {
        try {
            $users = User::query()
                ->with(['peran', 'anggota'])
                ->orderBy('id', 'asc')
                ->get();

            $data = $users->map(fn (User $u) => $this->formatUser($u))->values();

            return $this->success('Data pengguna berhasil diambil.', $data);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal mengambil data pengguna.', $e);
        }
    }

    /**
     * Mengubah status aktif/non-aktif akun pengguna.
     */
    public function updateStatus(Request $request, int|string $id): JsonResponse
    {
        try {
            $user = User::query()->with(['peran', 'anggota'])->find($id);

            if (!$user) {
                return $this->failure('Pengguna tidak ditemukan.', null, 404);
            }

            $oldStatus = $user->status;
            $isActive = $request->boolean('isActive');
            $user->status = $isActive ? 'aktif' : 'non-aktif';
            $user->save();

            AuditLogService::record(
                $request,
                'UPDATE',
                'pengguna',
                'users',
                $user->id,
                "Mengubah status akun {$user->name} dari {$oldStatus} menjadi {$user->status}.",
                ['status' => $oldStatus],
                ['status' => $user->status]
            );

            return $this->success('Status pengguna berhasil diperbarui.', $this->formatUser($user->fresh(['peran', 'anggota'])));
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal memperbarui status pengguna.', $e);
        }
    }

    /**
     * Mengubah peran (role) akun pengguna oleh Ketua / Admin.
     */
    public function updateRole(Request $request, int|string $id): JsonResponse
    {
        try {
            $user = User::query()->with(['peran', 'anggota'])->find($id);

            if (!$user) {
                return $this->failure('Pengguna tidak ditemukan.', null, 404);
            }

            $validated = $request->validate([
                'role' => [
                    'required',
                    'string',
                    Rule::in(['admin', 'ketua', 'sekretaris', 'bendahara', 'pengawas', 'anggota', 'calon_anggota']),
                ],
            ]);

            $oldRole = $user->peran?->nama;
            $idPeranBaru = Peran::idByName($validated['role']);
            $user->id_peran = $idPeranBaru;
            $user->save();

            AuditLogService::record(
                $request,
                'UPDATE',
                'pengguna',
                'users',
                $user->id,
                "Mengubah peran akun {$user->name} dari {$oldRole} menjadi {$validated['role']}.",
                ['role' => $oldRole],
                ['role' => $validated['role']]
            );

            return $this->success('Peran pengguna berhasil diperbarui.', $this->formatUser($user->fresh(['peran', 'anggota'])));
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal memperbarui peran pengguna.', $e);
        }
    }
}
