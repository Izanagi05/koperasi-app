<?php

namespace App\Http\Controllers\Sistem;

use App\Http\Controllers\Controller;
use App\Models\Keanggotaan\Anggota;
use App\Models\Sistem\Peran;
use App\Models\User;
use App\Services\AuditLogService;
use App\Services\NomorUnikService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use Throwable;

class PenggunaController extends Controller
{
    /**
     * Helper formatting respons pengguna untuk frontend.
     */
    private function formatPengguna(User $user): array
    {
        $roleName = $user->peran?->nama ?? 'anggota';
        $emailPrefix = strstr((string) $user->email, '@', true) ?: ($user->email ?: strtolower(preg_replace('/\s+/', '', $user->name)));

        return [
            'id' => (string) $user->id,
            'public_id' => $this->encodePublicId($user->id, 'usr'),
            'name' => $user->name,
            'username' => $emailPrefix,
            'email' => $user->email ?? '-',
            'role' => $roleName,
            'id_peran' => $user->id_peran,
            'isActive' => $user->status === 'aktif',
            'status' => $user->status,
            'memberId' => $user->anggota ? (string) $user->anggota->id_anggota : null,
            'memberNumber' => $user->anggota?->nomor_anggota,
            'memberStatus' => $user->anggota?->status_keanggotaan,
            'phone' => $user->anggota?->nomor_telepon,
            'source' => 'REGISTERED',
            'created_at' => $user->created_at?->toIso8601String(),
        ];
    }

    /**
     * Menampilkan daftar seluruh pengguna untuk panel admin (Ketua, Sekretaris, Admin).
     */
    public function index(Request $request): JsonResponse
    {
        try {
            $query = User::query()->with(['peran', 'anggota']);

            if ($request->filled('role')) {
                $role = strtolower(trim((string) $request->input('role')));
                $query->whereHas('peran', fn ($q) => $q->whereRaw('LOWER(nama) = ?', [$role]));
            }

            if ($request->filled('status')) {
                $status = strtolower(trim((string) $request->input('status')));
                if (in_array($status, ['aktif', 'non-aktif'], true)) {
                    $query->where('status', $status);
                }
            }

            if ($request->filled('search')) {
                $search = trim((string) $request->input('search'));
                $query->where(function ($q) use ($search) {
                    $q->where('name', 'ILIKE', "%{$search}%")
                      ->orWhere('email', 'ILIKE', "%{$search}%");
                });
            }

            $users = $query->orderBy('id', 'asc')->get();

            $data = $users->map(fn (User $u) => $this->formatPengguna($u))->values();

            return $this->success('Data pengguna berhasil diambil.', $data);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal mengambil data pengguna.', $e);
        }
    }

    /**
     * Menampilkan detail satu pengguna.
     */
    public function show(Request $request, int|string $id): JsonResponse
    {
        try {
            $id = $this->resolveEntityId($id, 'users', 'id', ['email']);
            $user = User::query()->with(['peran', 'anggota'])->find($id);

            if (!$user) {
                return $this->failure('Pengguna tidak ditemukan.', null, 404);
            }

            return $this->success('Detail pengguna berhasil diambil.', $this->formatPengguna($user));
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal mengambil detail pengguna.', $e);
        }
    }

    /**
     * Membuat akun pengguna baru secara manual dari panel admin (CRUD: Create).
     */
    public function store(Request $request): JsonResponse
    {
        try {
            $currentUser = auth('api')->user();

            $validated = $request->validate([
                'name' => ['required', 'string', 'max:255'],
                'email' => ['required', 'string', 'email', 'max:255', Rule::unique('users', 'email')],
                'password' => ['nullable', 'string', 'min:6'],
                'role' => ['sometimes', 'string', Rule::in(['admin', 'ketua', 'sekretaris', 'bendahara', 'pengawas', 'anggota', 'calon_anggota'])],
                'id_peran' => ['sometimes', 'integer', 'exists:peran,id_peran'],
                'status' => ['sometimes', 'string', Rule::in(['aktif', 'non-aktif'])],
                'id_anggota' => ['nullable', 'integer', 'exists:anggota,id_anggota'],
            ]);

            $idPeran = $validated['id_peran'] ?? null;
            if (!$idPeran && !empty($validated['role'])) {
                $idPeran = Peran::idByName($validated['role']);
            }
            if (!$idPeran) {
                $idPeran = Peran::idByName('anggota');
            }

            $passwordPlain = !empty($validated['password']) ? $validated['password'] : 'koperasi123';

            $user = DB::transaction(function () use ($validated, $idPeran, $passwordPlain, $currentUser, $request) {
                try {
                    $newUser = User::create([
                        'name' => $validated['name'],
                        'email' => $validated['email'],
                        'password' => Hash::make($passwordPlain),
                        'id_peran' => $idPeran,
                        'status' => $validated['status'] ?? 'aktif',
                    ]);
                } catch (\Illuminate\Database\QueryException $e) {
                    if ($e->getCode() === '23505' && str_contains($e->getMessage(), 'users_pkey')) {
                        NomorUnikService::syncSequence('users', 'id');
                        $newUser = User::create([
                            'name' => $validated['name'],
                            'email' => $validated['email'],
                            'password' => Hash::make($passwordPlain),
                            'id_peran' => $idPeran,
                            'status' => $validated['status'] ?? 'aktif',
                        ]);
                    } else {
                        throw $e;
                    }
                }

                if (!empty($validated['id_anggota'])) {
                    $anggota = Anggota::find($validated['id_anggota']);
                    if ($anggota) {
                        $anggota->id_pengguna = $newUser->id;
                        $anggota->save();
                    }
                }

                AuditLogService::record(
                    'TAMBAH_PENGGUNA',
                    'sistem',
                    'users',
                    $newUser->id,
                    "Akun pengguna baru {$newUser->name} ({$newUser->email}) berhasil dibuat dengan peran ID {$idPeran}.",
                    [],
                    ['id' => $newUser->id, 'name' => $newUser->name, 'email' => $newUser->email, 'id_peran' => $idPeran],
                    $currentUser,
                    $request
                );

                return $newUser;
            });

            $user->load(['peran', 'anggota']);

            return $this->success('Akun pengguna berhasil dibuat.', $this->formatPengguna($user), 201);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal membuat akun pengguna.', $e);
        }
    }

    /**
     * Memperbarui profil atau kata sandi pengguna (CRUD: Update).
     */
    public function update(Request $request, int|string $id): JsonResponse
    {
        try {
            $id = $this->resolveEntityId($id, 'users', 'id', ['email']);
            $currentUser = auth('api')->user();
            $user = User::query()->with(['peran', 'anggota'])->find($id);

            if (!$user) {
                return $this->failure('Pengguna tidak ditemukan.', null, 404);
            }

            $validated = $request->validate([
                'name' => ['sometimes', 'string', 'max:255'],
                'email' => ['sometimes', 'string', 'email', 'max:255', Rule::unique('users', 'email')->ignore($user->id, 'id')],
                'password' => ['nullable', 'string', 'min:6'],
                'role' => ['sometimes', 'string', Rule::in(['admin', 'ketua', 'sekretaris', 'bendahara', 'pengawas', 'anggota', 'calon_anggota'])],
                'id_peran' => ['sometimes', 'integer', 'exists:peran,id_peran'],
                'status' => ['sometimes', 'string', Rule::in(['aktif', 'non-aktif'])],
                'isActive' => ['sometimes', 'boolean'],
            ]);

            $oldData = [
                'name' => $user->name,
                'email' => $user->email,
                'id_peran' => $user->id_peran,
                'status' => $user->status,
            ];

            if (isset($validated['name'])) {
                $user->name = $validated['name'];
            }
            if (isset($validated['email'])) {
                $user->email = $validated['email'];
            }
            if (!empty($validated['password'])) {
                $user->password = Hash::make($validated['password']);
            }
            if (isset($validated['role'])) {
                $user->id_peran = Peran::idByName($validated['role']);
            } elseif (isset($validated['id_peran'])) {
                $user->id_peran = $validated['id_peran'];
            }
            if (isset($validated['isActive'])) {
                $user->status = $validated['isActive'] ? 'aktif' : 'non-aktif';
            } elseif (isset($validated['status'])) {
                $user->status = $validated['status'];
            }

            $user->save();
            $user->load(['peran', 'anggota']);

            AuditLogService::record(
                'UPDATE_PENGGUNA',
                'sistem',
                'users',
                $user->id,
                "Informasi akun pengguna #{$user->id} ({$user->name}) berhasil diperbarui.",
                $oldData,
                [
                    'name' => $user->name,
                    'email' => $user->email,
                    'id_peran' => $user->id_peran,
                    'status' => $user->status,
                ],
                $currentUser,
                $request
            );

            return $this->success('Akun pengguna berhasil diperbarui.', $this->formatPengguna($user));
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal memperbarui akun pengguna.', $e);
        }
    }

    /**
     * Mengaktifkan atau menonaktifkan pengguna.
     */
    public function updateStatus(Request $request, int|string $id): JsonResponse
    {
        try {
            $id = $this->resolveEntityId($id, 'users', 'id', ['email']);
            $currentUser = auth('api')->user();
            $user = User::query()->with(['peran', 'anggota'])->find($id);

            if (!$user) {
                return $this->failure('Pengguna tidak ditemukan.', null, 404);
            }

            if ($currentUser && (string) $currentUser->id === (string) $user->id) {
                return $this->failure('Anda tidak dapat menonaktifkan akun sendiri yang sedang aktif.', null, 422);
            }

            $oldStatus = $user->status;
            $isActive = $request->boolean('isActive');
            $user->status = $isActive ? 'aktif' : 'non-aktif';
            $user->save();
            $user->load(['peran', 'anggota']);

            AuditLogService::record(
                'UBAH_STATUS_PENGGUNA',
                'sistem',
                'users',
                $user->id,
                "Status akun pengguna #{$user->id} ({$user->name}) diubah dari {$oldStatus} menjadi: {$user->status}.",
                ['status' => $oldStatus],
                ['status' => $user->status],
                $currentUser,
                $request
            );

            return $this->success('Status pengguna berhasil diperbarui.', $this->formatPengguna($user));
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
            $id = $this->resolveEntityId($id, 'users', 'id', ['email']);
            $currentUser = auth('api')->user();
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
            $user->load(['peran', 'anggota']);

            AuditLogService::record(
                'UPDATE_PERAN_PENGGUNA',
                'sistem',
                'users',
                $user->id,
                "Mengubah peran akun {$user->name} dari {$oldRole} menjadi {$validated['role']}.",
                ['role' => $oldRole],
                ['role' => $validated['role']],
                $currentUser,
                $request
            );

            return $this->success('Peran pengguna berhasil diperbarui.', $this->formatPengguna($user));
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal memperbarui peran pengguna.', $e);
        }
    }

    /**
     * Menghapus akun pengguna (CRUD: Delete).
     */
    public function destroy(Request $request, int|string $id): JsonResponse
    {
        try {
            $id = $this->resolveEntityId($id, 'users', 'id', ['email']);
            $currentUser = auth('api')->user();
            $user = User::query()->with(['peran', 'anggota'])->find($id);

            if (!$user) {
                return $this->failure('Pengguna tidak ditemukan.', null, 404);
            }

            if ($currentUser && (string) $currentUser->id === (string) $user->id) {
                return $this->failure('Anda tidak dapat menghapus akun Anda sendiri.', null, 422);
            }

            // Proteksi: jangan hapus pengguna jika terikat ke anggota yang masih aktif
            $anggota = Anggota::where('id_pengguna', $user->id)->first();
            if ($anggota && in_array($anggota->status_keanggotaan, ['aktif', 'menunggu_verifikasi', 'menunggu_sp'], true)) {
                return $this->failure(
                    "Akun pengguna ini terikat dengan data anggota aktif ({$anggota->nama_lengkap} - No: {$anggota->nomor_anggota}). Keluarkan atau nonaktifkan anggota terlebih dahulu sebelum menghapus akun.",
                    null,
                    422
                );
            }

            $userName = $user->name;
            $userEmail = $user->email;

            DB::transaction(function () use ($user, $anggota, $currentUser, $request) {
                if ($anggota) {
                    $anggota->id_pengguna = null;
                    $anggota->save();
                }

                $user->delete();

                AuditLogService::record(
                    'HAPUS_PENGGUNA',
                    'sistem',
                    'users',
                    $user->id,
                    "Akun pengguna {$user->name} ({$user->email}) berhasil dihapus.",
                    [],
                    ['id' => $user->id, 'name' => $user->name, 'email' => $user->email],
                    $currentUser,
                    $request
                );
            });

            return $this->success("Akun pengguna {$userName} ({$userEmail}) berhasil dihapus.", [
                'id' => (string) $id,
            ]);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal menghapus pengguna.', $e);
        }
    }
}
