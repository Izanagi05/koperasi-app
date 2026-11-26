<?php

namespace App\Http\Controllers\Sistem;

use App\Http\Controllers\Controller;
use App\Models\Sistem\Peran;
use App\Services\AuditLogService;
use App\Services\NomorUnikService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use Throwable;

class PeranController extends Controller
{
    /**
     * Daftar peran sistem inti yang dilindungi dari penghapusan atau perubahan nama.
     */
    public const CORE_ROLES = [
        'admin',
        'ketua',
        'bendahara',
        'sekretaris',
        'pengawas',
        'anggota',
        'calon_anggota',
    ];

    public function index(Request $request): JsonResponse
    {
        try {
            $query = Peran::query()->withCount('users')->orderBy('id_peran', 'asc');

            if ($request->boolean('all')) {
                return $this->success('Data peran berhasil diambil.', $query->get());
            }

            $perPage = min(max((int) $request->query('per_page', 50), 1), 100);
            $items = $query->paginate($perPage);

            return $this->success('Data peran berhasil diambil.', $items);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal mengambil data peran.', $e);
        }
    }

    public function store(Request $request): JsonResponse
    {
        try {
            $currentUser = auth('api')->user();

            $validated = $request->validate([
                'nama' => ['required', 'string', 'max:50', Rule::unique('peran', 'nama')],
                'deskripsi' => ['nullable', 'string', 'max:255'],
            ]);

            $validated['nama'] = strtolower(trim($validated['nama']));

            $item = DB::transaction(function () use ($validated, $currentUser, $request) {
                NomorUnikService::syncSequence('peran', 'id_peran');
                $role = Peran::query()->create($validated);

                AuditLogService::record(
                    'TAMBAH_PERAN',
                    'sistem',
                    'peran',
                    $role->id_peran,
                    "Menambahkan peran pengguna baru: {$role->nama}.",
                    [],
                    ['id_peran' => $role->id_peran, 'nama' => $role->nama, 'deskripsi' => $role->deskripsi],
                    $currentUser,
                    $request
                );

                return $role;
            });

            $item->loadCount('users');

            return $this->success('Data peran berhasil ditambahkan.', $item, 201);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal menambahkan data peran.', $e);
        }
    }

    public function show(int $id_peran): JsonResponse
    {
        try {
            $item = Peran::query()->withCount('users')->find($id_peran);
            if (!$item) {
                return $this->failure('Data peran tidak ditemukan.', null, 404);
            }
            return $this->success('Data peran berhasil diambil.', $item);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal mengambil detail peran.', $e);
        }
    }

    public function update(Request $request, int $id_peran): JsonResponse
    {
        try {
            $currentUser = auth('api')->user();
            $item = Peran::query()->find($id_peran);

            if (!$item) {
                return $this->failure('Data peran tidak ditemukan.', null, 404);
            }

            $isCoreRole = in_array(strtolower(trim($item->nama)), self::CORE_ROLES, true);

            $rules = [
                'deskripsi' => ['nullable', 'string', 'max:255'],
            ];

            if (!$isCoreRole) {
                $rules['nama'] = ['sometimes', 'required', 'string', 'max:50', Rule::unique('peran', 'nama')->ignore($id_peran, 'id_peran')];
            }

            $validated = $request->validate($rules);

            if (isset($validated['nama']) && !$isCoreRole) {
                $item->nama = strtolower(trim($validated['nama']));
            }
            if (array_key_exists('deskripsi', $validated)) {
                $item->deskripsi = $validated['deskripsi'];
            }

            $item->save();
            $item->loadCount('users');

            AuditLogService::record(
                'UBAH_PERAN',
                'sistem',
                'peran',
                $item->id_peran,
                "Memperbarui peran #{$item->id_peran} ({$item->nama}).",
                [],
                ['id_peran' => $item->id_peran, 'nama' => $item->nama, 'deskripsi' => $item->deskripsi],
                $currentUser,
                $request
            );

            return $this->success('Data peran berhasil diperbarui.', $item);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal memperbarui data peran.', $e);
        }
    }

    public function destroy(int $id_peran): JsonResponse
    {
        try {
            $currentUser = auth('api')->user();
            $item = Peran::query()->withCount('users')->find($id_peran);

            if (!$item) {
                return $this->failure('Data peran tidak ditemukan.', null, 404);
            }

            if (in_array(strtolower(trim($item->nama)), self::CORE_ROLES, true)) {
                return $this->failure("Peran sistem inti '{$item->nama}' dilindungi dan tidak dapat dihapus.", null, 422);
            }

            if ($item->users_count > 0) {
                return $this->failure("Peran '{$item->nama}' masih digunakan oleh {$item->users_count} akun pengguna. Pindahkan peran pengguna tersebut terlebih dahulu sebelum menghapus.", null, 422);
            }

            $roleName = $item->nama;
            $item->delete();

            AuditLogService::record(
                'HAPUS_PERAN',
                'sistem',
                'peran',
                $id_peran,
                "Peran {$roleName} (#{$id_peran}) berhasil dihapus.",
                [],
                ['id_peran' => $id_peran, 'nama' => $roleName],
                $currentUser,
                request()
            );

            return $this->success("Peran '{$roleName}' berhasil dihapus.", ['id_peran' => $id_peran]);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal menghapus data peran.', $e);
        }
    }
}

