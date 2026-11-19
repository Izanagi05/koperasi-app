<?php

namespace App\Http\Controllers\Simpanan;

use App\Http\Controllers\Controller;
use App\Models\Simpanan\Simpanan;
use App\Services\AuditLogService;
use App\Services\NomorUnikService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Illuminate\Validation\Rule;
use Throwable;

class SimpananController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        try {
            $query = Simpanan::query()
                ->orderBy('id_simpanan', 'desc')
                ->with(['anggota', 'jenisSimpanan', 'transaksi']);

            $currentUser = auth('api')->user() ?? $request->user('api');
            $role = $this->getUserRole($currentUser);
            $isPengelola = $this->isPengelola($role);

            // Jika role non-pengurus (anggota / calon_anggota), otomatis kunci hanya rekening miliknya
            if (!$isPengelola) {
                $idAnggota = $this->getIdAnggota($currentUser);
                if ($idAnggota) {
                    $query->where('id_anggota', $idAnggota);
                } else {
                    $query->whereRaw('1 = 0');
                }
            } else {
                if ($request->boolean('saya') || $request->boolean('my')) {
                    $myId = $this->getIdAnggota($currentUser);
                    $query->where('id_anggota', $myId ?: -1);
                } else {
                    $memberId = $request->input('memberId') ?? $request->input('id_anggota');
                    if ($memberId) {
                        $resolvedMemberId = $this->resolveEntityId($memberId, 'anggota', 'id_anggota', ['nomor_anggota', 'nik']);
                        $query->where('id_anggota', $resolvedMemberId);
                    }
                }
            }

            if ($request->filled('status')) {
                $query->where('status', (string) $request->input('status'));
            }

            if ($request->filled('id_jenis_simpanan')) {
                $query->where('id_jenis_simpanan', (int) $request->input('id_jenis_simpanan'));
            }

            if ($request->filled('jenis')) {
                $jenis = strtoupper(trim((string) $request->input('jenis')));
                $query->whereHas('jenisSimpanan', fn ($q) => $q->whereRaw('UPPER(kode) = ?', [$jenis]));
            }

            if ($request->filled('search')) {
                $search = trim((string) $request->input('search'));
                $query->where(function ($q) use ($search) {
                    $q->where('nomor_rekening_simpanan', 'ILIKE', "%{$search}%")
                      ->orWhereHas('anggota', function ($qa) use ($search) {
                          $qa->where('nama_lengkap', 'ILIKE', "%{$search}%")
                             ->orWhere('nomor_anggota', 'ILIKE', "%{$search}%")
                             ->orWhere('nik', 'ILIKE', "%{$search}%");
                      });
                });
            }

            if ($request->boolean('all')) {
                return $this->success('Data simpanan berhasil diambil.', $query->get());
            }

            $perPage = $this->resolvePerPage($request, 200, 1000);
            $items = $query->paginate($perPage);
            return $this->success('Data simpanan berhasil diambil.', $items);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal mengambil data simpanan.', $e);
        }
    }

    /**
     * Endpoint khusus rekening simpanan milik anggota yang login.
     */
    public function saya(Request $request): JsonResponse
    {
        $currentUser = auth('api')->user() ?? $request->user('api');
        $idAnggota = $this->getIdAnggota($currentUser);
        $request->merge(['id_anggota' => $idAnggota ?: -1]);
        return $this->index($request);
    }

    /**
     * Ringkasan saldo simpanan sah milik anggota tertentu via POST body (tanpa query string sensitif).
     */
    public function ringkasanAnggota(Request $request): JsonResponse
    {
        try {
            $currentUser = auth('api')->user() ?? $request->user('api');
            $role = $this->getUserRole($currentUser);
            $isPengelola = $this->isPengelola($role);

            $rawMemberId = $request->input('id_anggota') ?? $request->input('memberId');
            if (!$isPengelola || !$rawMemberId) {
                $idAnggota = $this->getIdAnggota($currentUser) ?: -1;
            } else {
                $idAnggota = $this->resolveEntityId($rawMemberId, 'anggota', 'id_anggota', ['nomor_anggota', 'nik']);
            }

            $rekeningList = Simpanan::query()
                ->with(['jenisSimpanan', 'transaksi'])
                ->where('id_anggota', $idAnggota)
                ->get();

            $pokok = 0.0;
            $wajib = 0.0;
            $sukarela = 0.0;

            foreach ($rekeningList as $rek) {
                $kode = strtoupper(trim((string) ($rek->jenisSimpanan?->kode ?? '')));
                $saldo = (float) ($rek->saldo ?? 0);
                if ($kode === 'POKOK') {
                    $pokok += $saldo;
                } elseif ($kode === 'WAJIB') {
                    $wajib += $saldo;
                } else {
                    $sukarela += $saldo;
                }
            }

            return $this->success('Ringkasan simpanan anggota berhasil diambil.', [
                'pokok' => $pokok,
                'wajib' => $wajib,
                'sukarela' => $sukarela,
                'total' => $pokok + $wajib + $sukarela,
            ]);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal mengambil ringkasan simpanan anggota.', $e);
        }
    }

    public function store(Request $request): JsonResponse
    {
        try {
            $currentUser = auth('api')->user();

            if (!$request->filled('nomor_rekening_simpanan') && $request->filled('id_anggota') && $request->filled('id_jenis_simpanan')) {
                $request->merge([
                    'nomor_rekening_simpanan' => NomorUnikService::generateNomorRekeningSimpanan(
                        $request->id_anggota,
                        $request->id_jenis_simpanan
                    ),
                ]);
            }

            $validated = $request->validate([
                'id_anggota' => ['required', 'integer', 'exists:anggota,id_anggota'],
                'id_jenis_simpanan' => ['required', 'integer', 'exists:jenis_simpanan,id_jenis_simpanan'],
                'nomor_rekening_simpanan' => ['sometimes', 'nullable', 'string', Rule::unique('simpanan', 'nomor_rekening_simpanan')],
                'target_simpanan' => ['nullable', 'numeric', 'min:0'],
                'tanggal_dibuka' => ['nullable', 'date'],
                'status' => ['sometimes', 'string', 'in:aktif,ditutup,dibekukan'],
            ]);

            if (empty($validated['nomor_rekening_simpanan'])) {
                $validated['nomor_rekening_simpanan'] = NomorUnikService::generateNomorRekeningSimpanan(
                    $validated['id_anggota'],
                    $validated['id_jenis_simpanan']
                );
            }

            $validated['status'] = $validated['status'] ?? 'aktif';
            $validated['tanggal_dibuka'] = $validated['tanggal_dibuka'] ?? now()->toDateString();

            $item = DB::transaction(function () use ($validated, $currentUser, $request) {
                NomorUnikService::syncSequence('simpanan', 'id_simpanan');
                $simpanan = Simpanan::query()->create($validated);
                $simpanan->load(['anggota', 'jenisSimpanan']);

                AuditLogService::record(
                    'BUKA_REKENING_SIMPANAN',
                    'simpanan',
                    'simpanan',
                    $simpanan->id_simpanan,
                    "Pembukaan rekening simpanan baru: {$simpanan->nomor_rekening_simpanan} untuk anggota {$simpanan->anggota?->nama_lengkap} ({$simpanan->jenisSimpanan?->nama}).",
                    [],
                    [
                        'id_simpanan' => $simpanan->id_simpanan,
                        'nomor_rekening_simpanan' => $simpanan->nomor_rekening_simpanan,
                        'id_anggota' => $simpanan->id_anggota,
                        'id_jenis_simpanan' => $simpanan->id_jenis_simpanan,
                    ],
                    $currentUser,
                    $request
                );

                return $simpanan;
            });

            return $this->success('Rekening simpanan berhasil dibuka.', $item, 201);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal menambahkan data simpanan.', $e);
        }
    }

    public function show(int|string $id_simpanan): JsonResponse
    {
        try {
            $id_simpanan = $this->resolveEntityId($id_simpanan, 'simpanan', 'id_simpanan', ['nomor_rekening_simpanan']);
            $item = Simpanan::query()->with(['anggota', 'jenisSimpanan', 'transaksi'])->find($id_simpanan);
            if (!$item) {
                return $this->failure('Data simpanan tidak ditemukan.', null, 404);
            }

            $currentUser = auth('api')->user() ?? request()->user('api');
            $role = $this->getUserRole($currentUser);
            if (!$this->isPengelola($role)) {
                $idAnggota = $this->getIdAnggota($currentUser);
                if ((int) $item->id_anggota !== (int) $idAnggota) {
                    return $this->failure('Anda tidak memiliki akses ke data rekening simpanan ini.', null, 403);
                }
            }

            return $this->success('Data simpanan berhasil diambil.', $item);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal mengambil detail simpanan.', $e);
        }
    }

    public function update(Request $request, int|string $id_simpanan): JsonResponse
    {
        try {
            $id_simpanan = $this->resolveEntityId($id_simpanan, 'simpanan', 'id_simpanan', ['nomor_rekening_simpanan']);
            $currentUser = auth('api')->user();
            $item = Simpanan::query()->with(['anggota', 'jenisSimpanan'])->find($id_simpanan);

            if (!$item) {
                return $this->failure('Data simpanan tidak ditemukan.', null, 404);
            }

            $validated = $request->validate([
                'id_anggota' => ['sometimes', 'integer', 'exists:anggota,id_anggota'],
                'id_jenis_simpanan' => ['sometimes', 'integer', 'exists:jenis_simpanan,id_jenis_simpanan'],
                'nomor_rekening_simpanan' => ['sometimes', 'string', Rule::unique('simpanan', 'nomor_rekening_simpanan')->ignore($id_simpanan, 'id_simpanan')],
                'target_simpanan' => ['nullable', 'numeric', 'min:0'],
                'tanggal_dibuka' => ['nullable', 'date'],
                'status' => ['sometimes', 'string', 'in:aktif,ditutup,dibekukan'],
            ]);

            $oldData = [
                'target_simpanan' => $item->target_simpanan,
                'status' => $item->status,
            ];

            $item->fill($validated);
            $item->save();
            $item->load(['anggota', 'jenisSimpanan', 'transaksi']);

            AuditLogService::record(
                'UBAH_REKENING_SIMPANAN',
                'simpanan',
                'simpanan',
                $item->id_simpanan,
                "Memperbarui rekening simpanan #{$item->id_simpanan} ({$item->nomor_rekening_simpanan}).",
                $oldData,
                [
                    'target_simpanan' => $item->target_simpanan,
                    'status' => $item->status,
                ],
                $currentUser,
                $request
            );

            return $this->success('Data simpanan berhasil diperbarui.', $item);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal memperbarui data simpanan.', $e);
        }
    }

    public function destroy(int|string $id_simpanan): JsonResponse
    {
        try {
            $id_simpanan = $this->resolveEntityId($id_simpanan, 'simpanan', 'id_simpanan', ['nomor_rekening_simpanan']);
            $currentUser = auth('api')->user();
            $item = Simpanan::query()->with('transaksi')->find($id_simpanan);

            if (!$item) {
                return $this->failure('Data rekening simpanan tidak ditemukan.', null, 404);
            }

            $noRek = $item->nomor_rekening_simpanan;

            // Jika rekening sudah memiliki mutasi, ubah status menjadi ditutup (jangan hard delete)
            if ($item->transaksi()->exists()) {
                $item->status = 'ditutup';
                $item->save();

                AuditLogService::record(
                    'TUTUP_REKENING_SIMPANAN',
                    'simpanan',
                    'simpanan',
                    $item->id_simpanan,
                    "Rekening simpanan #{$item->id_simpanan} ({$noRek}) ditutup karena memiliki riwayat transaksi.",
                    [],
                    ['status' => 'ditutup'],
                    $currentUser,
                    request()
                );

                return $this->success("Rekening simpanan {$noRek} berhasil ditutup (riwayat transaksi dipertahankan).", [
                    'id_simpanan' => $id_simpanan,
                    'status' => 'ditutup',
                ]);
            }

            $item->delete();

            AuditLogService::record(
                'HAPUS_REKENING_SIMPANAN',
                'simpanan',
                'simpanan',
                $id_simpanan,
                "Rekening simpanan #{$id_simpanan} ({$noRek}) berhasil dihapus.",
                [],
                ['id_simpanan' => $id_simpanan, 'nomor_rekening_simpanan' => $noRek],
                $currentUser,
                request()
            );

            return $this->success("Rekening simpanan {$noRek} berhasil dihapus.", ['id_simpanan' => $id_simpanan]);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal menghapus data simpanan.', $e);
        }
    }

    /**
     * Mengambil nama peran (role) dari user saat ini.
     */
    private function getUserRole($user): string
    {
        if (!$user) {
            return '';
        }

        $role = $user->peran?->nama;
        if (!$role && $user->id_peran) {
            $role = DB::table('peran')->where('id_peran', $user->id_peran)->value('nama');
        }

        return is_string($role) ? strtolower(trim($role)) : '';
    }

    /**
     * Memeriksa apakah peran termasuk pengelola/pengurus yang berhak mengakses seluruh data.
     */
    private function isPengelola(string $role): bool
    {
        return in_array($role, [
            'admin',
            'ketua',
            'bendahara',
            'sekretaris',
            'pengawas',
        ], true);
    }

    /**
     * Mengambil id_anggota yang terasosiasi dengan user login.
     */
    private function getIdAnggota($user): ?int
    {
        if (!$user) {
            return null;
        }

        $anggota = $user->anggota;
        if (!$anggota) {
            $anggota = DB::table('anggota')->where('id_pengguna', $user->id)->first();
        }

        return $anggota ? (int) $anggota->id_anggota : null;
    }
}
