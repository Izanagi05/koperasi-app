<?php

namespace App\Http\Controllers\Pinjaman;

use App\Http\Controllers\Controller;
use App\Models\Pinjaman\PembayaranPinjaman;
use App\Models\Pinjaman\Pinjaman;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;
use Illuminate\Validation\Rule;
use Throwable;

class PembayaranPinjamanController extends Controller
{
    public function index(Request $request): JsonResponse
    {
        try {
            $perPage = $this->resolvePerPage($request, 200, 1000);
            $currentUser = auth('api')->user();
            $roleName = strtolower(trim($currentUser?->peran?->nama ?? ''));
            $isPengelola = in_array($roleName, ['admin', 'bendahara', 'ketua', 'pengawas'], true);

            $query = PembayaranPinjaman::query()
                ->with(['pinjaman.anggota', 'detail'])
                ->orderBy('id_pembayaran_pinjaman', 'desc');

            if (!$isPengelola && $currentUser) {
                $idAnggota = $currentUser->anggota?->id_anggota;
                $query->whereHas('pinjaman', function ($q) use ($idAnggota) {
                    $q->where('id_anggota', $idAnggota ?: 0);
                });
            } else {
                $rawLoanId = $request->input('id_pinjaman') ?? $request->input('loanId');
                if ($rawLoanId) {
                    $resolvedLoanId = $this->resolveEntityId($rawLoanId, 'pinjaman', 'id_pinjaman', ['nomor_pengajuan']);
                    $query->where('id_pinjaman', $resolvedLoanId);
                }
            }

            $items = $query->paginate($perPage);
            return $this->success('Data pembayaran pinjaman berhasil diambil.', $items);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal mengambil data pembayaran pinjaman.', $e);
        }
    }

    public function store(Request $request): JsonResponse
    {
        try {
            $user = auth('api')->user();

            // Normalisasi payload camelCase dari FE ke snake_case BE (mendukung public slug / kode unik)
            $mergeData = [];
            $rawLoanId = $request->input('id_pinjaman') ?? $request->input('loanId');
            if ($rawLoanId) {
                $mergeData['id_pinjaman'] = $this->resolveEntityId($rawLoanId, 'pinjaman', 'id_pinjaman', ['nomor_pengajuan']);
            }
            $rawInstId = $request->input('id_angsuran') ?? $request->input('installmentId');
            if ($rawInstId) {
                $mergeData['id_angsuran'] = $this->resolveEntityId($rawInstId, 'angsuran_pinjaman', 'id_angsuran');
            }
            if (!$request->filled('nominal') && $request->filled('amount')) {
                $mergeData['nominal'] = $request->input('amount');
            } elseif (!$request->filled('nominal') && !empty($mergeData['id_angsuran'])) {
                $targetAngsuran = DB::table('angsuran_pinjaman')->where('id_angsuran', $mergeData['id_angsuran'])->first();
                if ($targetAngsuran) {
                    $mergeData['nominal'] = (float) ($targetAngsuran->sisa_tagihan ?? $targetAngsuran->total_tagihan ?? 0);
                }
            }
            if (!$request->filled('tanggal_pembayaran') && ($request->filled('date') || $request->filled('paymentDate'))) {
                $mergeData['tanggal_pembayaran'] = $request->input('date') ?? $request->input('paymentDate');
            } elseif (!$request->filled('tanggal_pembayaran')) {
                $mergeData['tanggal_pembayaran'] = now()->toDateString();
            }
            if (!$request->filled('metode_pembayaran') && ($request->filled('method') || $request->filled('paymentMethod'))) {
                $mergeData['metode_pembayaran'] = $request->input('method') ?? $request->input('paymentMethod');
            } elseif (!$request->filled('metode_pembayaran')) {
                $mergeData['metode_pembayaran'] = 'TUNAI';
            }
            if (!$request->filled('catatan') && $request->filled('notes')) {
                $mergeData['catatan'] = $request->input('notes');
            }

            // Tangani upload bukti_pembayaran (file multipart atau base64 data:image) dengan auto-kompresi <= 5MB
            $buktiPath = null;
            if ($request->hasFile('bukti_pembayaran')) {
                $buktiPath = \App\Services\ImageCompressionService::compressAndSave(
                    $request->file('bukti_pembayaran'),
                    'bukti_pinjaman',
                    1600,
                    1600,
                    82,
                    'public'
                );
            } else {
                $rawBukti = $request->input('bukti_pembayaran') ?? $request->input('proofImage');
                if (is_string($rawBukti) && trim($rawBukti) !== '') {
                    $rawBukti = trim($rawBukti);
                    if (str_starts_with($rawBukti, 'data:image')) {
                        $buktiPath = \App\Services\ImageCompressionService::compressAndSave(
                            $rawBukti,
                            'bukti_pinjaman',
                            1200,
                            1200,
                            80,
                            'public'
                        );
                    } else {
                        $buktiPath = substr($rawBukti, 0, 255);
                    }
                }
            }
            if ($buktiPath) {
                $existingNotes = trim((string) ($mergeData['catatan'] ?? $request->input('catatan') ?? ''));
                if (!str_contains($existingNotes, $buktiPath)) {
                    $mergeData['catatan'] = trim($existingNotes . ' [Bukti: ' . $buktiPath . ']');
                }
            }
            if (!$request->filled('nomor_kwitansi')) {
                $mergeData['nomor_kwitansi'] = \App\Services\NomorUnikService::generateNomorKwitansiPembayaranPinjaman();
            }
            if (!empty($mergeData)) {
                $request->merge($mergeData);
            }

            $validated = $request->validate([
                'id_pinjaman' => ['required', 'integer', 'exists:pinjaman,id_pinjaman'],
                'id_angsuran' => ['nullable', 'integer', 'exists:angsuran_pinjaman,id_angsuran'],
                'nominal' => ['required', 'numeric', 'gt:0'],
                'tanggal_pembayaran' => ['required', 'date'],
                'metode_pembayaran' => ['required', 'string'],
                'nomor_kwitansi' => ['required', 'string', Rule::unique('pembayaran_pinjaman', 'nomor_kwitansi')],
                'status' => ['sometimes', 'string'],
                'id_transaksi_keuangan' => ['nullable', 'integer', 'exists:transaksi_keuangan,id_transaksi_keuangan', Rule::unique('pembayaran_pinjaman', 'id_transaksi_keuangan')],
                'dicatat_oleh' => ['sometimes', 'integer', 'exists:users,id'],
                'diverifikasi_oleh' => ['nullable', 'integer', 'exists:users,id'],
                'diverifikasi_pada' => ['nullable', 'date'],
                'catatan' => ['nullable', 'string'],
            ]);

            // Validasi id_angsuran harus milik id_pinjaman terkait (BUG-018)
            if (!empty($validated['id_angsuran'])) {
                $angsuranCocok = DB::table('angsuran_pinjaman')
                    ->join('periode_pinjaman', 'angsuran_pinjaman.id_periode_pinjaman', '=', 'periode_pinjaman.id_periode_pinjaman')
                    ->where('periode_pinjaman.id_pinjaman', $validated['id_pinjaman'])
                    ->where('angsuran_pinjaman.id_angsuran', $validated['id_angsuran'])
                    ->exists();

                if (!$angsuranCocok) {
                    throw ValidationException::withMessages([
                        'id_angsuran' => ['Angsuran yang dipilih tidak sesuai dengan pinjaman ini.'],
                    ]);
                }
            }

            // Guard hak akses: anggota hanya boleh membayar pinjamannya sendiri
            $roleName = strtolower(trim($user?->peran?->nama ?? ''));
            $isPengelola = in_array($roleName, ['admin', 'bendahara', 'ketua', 'pengawas'], true);
            if (!$isPengelola && $user) {
                $idAnggota = $user->anggota?->id_anggota;
                $isMine = Pinjaman::query()
                    ->where('id_pinjaman', $validated['id_pinjaman'])
                    ->where('id_anggota', $idAnggota ?: 0)
                    ->exists();

                if (!$isMine) {
                    throw ValidationException::withMessages([
                        'id_pinjaman' => ['Anda hanya dapat melakukan pembayaran untuk pinjaman milik Anda sendiri.'],
                    ]);
                }
            }

            // Gunakan user login sebagai pencatat asli (BUG-018)
            $validated['dicatat_oleh'] = $user ? $user->id : ($validated['dicatat_oleh'] ?? 1);

            $item = self::recordSettledPayment($validated, $user);

            return $this->success('Data pembayaran pinjaman berhasil ditambahkan dan sisa pinjaman berhasil diperbarui.', $item->fresh(), 201);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal menambahkan data pembayaran pinjaman.', $e);
        }
    }

    public function show(int|string $id_pembayaran_pinjaman): JsonResponse
    {
        try {
            $id_pembayaran_pinjaman = $this->resolveEntityId($id_pembayaran_pinjaman, 'pembayaran_pinjaman', 'id_pembayaran_pinjaman', ['nomor_kwitansi']);
            $currentUser = auth('api')->user();
            $roleName = strtolower(trim($currentUser?->peran?->nama ?? ''));
            $isPengelola = in_array($roleName, ['admin', 'bendahara', 'ketua', 'pengawas'], true);

            $item = PembayaranPinjaman::query()
                ->with(['pinjaman.anggota'])
                ->find($id_pembayaran_pinjaman);

            if (!$item) {
                return $this->failure('Data pembayaran pinjaman tidak ditemukan.', null, 404);
            }

            if (!$isPengelola && $currentUser) {
                $idAnggota = $currentUser->anggota?->id_anggota;
                if ((int) ($item->pinjaman?->id_anggota) !== (int) $idAnggota) {
                    return $this->failure('Anda tidak memiliki akses untuk melihat rincian pembayaran ini.', null, 403);
                }
            }

            return $this->success('Data pembayaran pinjaman berhasil diambil.', $item);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal mengambil detail pembayaran pinjaman.', $e);
        }
    }

    public function update(Request $request, int|string $id_pembayaran_pinjaman): JsonResponse
    {
        try {
            $id_pembayaran_pinjaman = $this->resolveEntityId($id_pembayaran_pinjaman, 'pembayaran_pinjaman', 'id_pembayaran_pinjaman', ['nomor_kwitansi']);
            $user = auth('api')->user();
            $roleName = strtolower(trim($user?->peran?->nama ?? ''));
            if (!in_array($roleName, ['admin', 'ketua', 'bendahara'], true)) {
                return $this->failure('Hanya Admin, Ketua, atau Bendahara yang berhak memperbarui pembayaran pinjaman.', null, 403);
            }

            $item = PembayaranPinjaman::query()->find($id_pembayaran_pinjaman);
            if (!$item) {
                return $this->failure('Data pembayaran pinjaman tidak ditemukan.', null, 404);
            }

            $validated = $request->validate([
                'id_pinjaman' => ['sometimes', 'integer', 'exists:pinjaman,id_pinjaman'],
                'id_angsuran' => ['nullable', 'integer', 'exists:angsuran_pinjaman,id_angsuran'],
                'nominal' => ['sometimes', 'numeric', 'gt:0'],
                'tanggal_pembayaran' => ['sometimes', 'date'],
                'metode_pembayaran' => ['sometimes', 'string'],
                'nomor_kwitansi' => ['sometimes', 'string', Rule::unique('pembayaran_pinjaman', 'nomor_kwitansi')->ignore($id_pembayaran_pinjaman, 'id_pembayaran_pinjaman')],
                'status' => ['sometimes', 'string'],
                'id_transaksi_keuangan' => ['nullable', 'integer', 'exists:transaksi_keuangan,id_transaksi_keuangan', Rule::unique('pembayaran_pinjaman', 'id_transaksi_keuangan')->ignore($id_pembayaran_pinjaman, 'id_pembayaran_pinjaman')],
                'dicatat_oleh' => ['sometimes', 'integer', 'exists:users,id'],
                'diverifikasi_oleh' => ['nullable', 'integer', 'exists:users,id'],
                'diverifikasi_pada' => ['nullable', 'date'],
                'catatan' => ['nullable', 'string'],
            ]);

            // Jika transaksi kas sudah tercatat, tolak modifikasi nominal sepihak
            if ($item->id_transaksi_keuangan && isset($validated['nominal']) && (float) $validated['nominal'] !== (float) $item->nominal) {
                return $this->failure('Nominal tidak dapat diubah pada pembayaran pinjaman yang sudah dibukukan ke kas.', null, 422);
            }

            $item->fill($validated);
            $item->save();

            if (!$item->id_transaksi_keuangan) {
                \App\Services\KeuanganService::recordPembayaranPinjaman($item, $item->dicatat_oleh);
            }

            return $this->success('Data pembayaran pinjaman berhasil diperbarui.', $item->fresh());
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal memperbarui data pembayaran pinjaman.', $e);
        }
    }

    public function destroy(int|string $id_pembayaran_pinjaman): JsonResponse
    {
        try {
            $id_pembayaran_pinjaman = $this->resolveEntityId($id_pembayaran_pinjaman, 'pembayaran_pinjaman', 'id_pembayaran_pinjaman', ['nomor_kwitansi']);
            $item = PembayaranPinjaman::query()->find($id_pembayaran_pinjaman);
            if (!$item) {
                return $this->failure('Data pembayaran pinjaman tidak ditemukan.', null, 404);
            }
            return $this->failure('Pembayaran pinjaman merupakan riwayat pelunasan piutang. Hard delete dinonaktifkan; koreksi harus melalui pembatalan dan jurnal pembalik.', ['id_pembayaran_pinjaman' => $id_pembayaran_pinjaman], 422);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal menghapus data pembayaran pinjaman.', $e);
        }
    }
}
