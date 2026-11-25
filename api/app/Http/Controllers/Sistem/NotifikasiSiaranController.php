<?php

namespace App\Http\Controllers\Sistem;

use App\Http\Controllers\Controller;
use App\Models\Sistem\NotifikasiSiaran;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Throwable;

class NotifikasiSiaranController extends Controller
{
    private function formatItem(NotifikasiSiaran $item): array
    {
        return [
            'id' => 'notif-adm-' . $item->id_notifikasi,
            'id_notifikasi' => $item->id_notifikasi,
            'title' => $item->judul,
            'body' => $item->isi,
            'category' => $item->kategori,
            'icon' => $item->ikon,
            'time' => $item->created_at ? $item->created_at->diffForHumans() : 'Baru saja',
            'author_name' => $item->pembuat?->name ?? 'Pengurus Koperasi',
            'created_at' => $item->created_at?->toIso8601String(),
        ];
    }

    /**
     * Daftar siaran notifikasi aktif untuk anggota & pengurus.
     */
    public function index(Request $request): JsonResponse
    {
        try {
            $perPage = min(max((int) $request->query('per_page', 50), 1), 100);
            $items = NotifikasiSiaran::query()
                ->with('pembuat:id,name')
                ->where('aktif', true)
                ->orderByDesc('id_notifikasi')
                ->limit($perPage)
                ->get()
                ->map(fn (NotifikasiSiaran $item) => $this->formatItem($item))
                ->values();

            return $this->success('Daftar notifikasi berhasil diambil.', $items);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal mengambil daftar notifikasi.', $e);
        }
    }

    /**
     * Membuat siaran notifikasi baru oleh pengurus berwenang.
     */
    public function store(Request $request): JsonResponse
    {
        try {
            $user = auth('api')->user();
            if (!$user) {
                return $this->failure('Pengguna belum terautentikasi.', null, 401);
            }

            $validated = $request->validate([
                'title' => ['required', 'string', 'max:200'],
                'body' => ['required', 'string', 'max:3000'],
                'category' => ['nullable', 'string', 'max:50'],
                'icon' => ['nullable', 'string', 'max:50'],
            ]);

            $created = DB::transaction(function () use ($validated, $user, $request) {
                $item = NotifikasiSiaran::query()->create([
                    'judul' => trim($validated['title']),
                    'isi' => trim($validated['body']),
                    'kategori' => strtoupper(trim($validated['category'] ?? 'INFO & PROMO')),
                    'ikon' => trim($validated['icon'] ?? 'campaign'),
                    'dibuat_oleh' => $user->getKey(),
                    'aktif' => true,
                ]);

                AuditLogService::record(
                    'CREATE',
                    'notifikasi',
                    'notifikasi_siaran',
                    $item->id_notifikasi,
                    "Menyiarkan notifikasi: {$item->judul}",
                    [],
                    ['judul' => $item->judul, 'kategori' => $item->kategori],
                    $user,
                    $request
                );

                return $item->fresh('pembuat:id,name');
            });

            return $this->success(
                'Notifikasi berhasil disiarkan ke seluruh anggota.',
                $this->formatItem($created),
                201
            );
        } catch (ValidationException $e) {
            return $this->failure('Validasi siaran notifikasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal menyiarkan notifikasi.', $e);
        }
    }

    /**
     * Mengarsipkan (menonaktifkan) siaran notifikasi tertentu.
     */
    public function destroy(Request $request, string $id): JsonResponse
    {
        try {
            $user = auth('api')->user();
            if (!$user) {
                return $this->failure('Pengguna belum terautentikasi.', null, 401);
            }

            $numericId = preg_replace('/^notif-adm-/', '', trim($id));
            if (!ctype_digit((string) $numericId)) {
                return $this->failure('ID notifikasi tidak valid.', null, 404);
            }

            $item = NotifikasiSiaran::query()
                ->where('id_notifikasi', (int) $numericId)
                ->where('aktif', true)
                ->first();

            if (!$item) {
                return $this->failure('Notifikasi tidak ditemukan atau sudah diarsipkan.', null, 404);
            }

            DB::transaction(function () use ($item, $user, $request) {
                $item->aktif = false;
                $item->save();

                AuditLogService::record(
                    'ARCHIVE',
                    'notifikasi',
                    'notifikasi_siaran',
                    $item->id_notifikasi,
                    "Mengarsipkan siaran notifikasi: {$item->judul}",
                    ['aktif' => true],
                    ['aktif' => false],
                    $user,
                    $request
                );
            });

            return $this->success('Notifikasi berhasil diarsipkan.', ['id' => 'notif-adm-' . $item->id_notifikasi]);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal menghapus notifikasi.', $e);
        }
    }
}
