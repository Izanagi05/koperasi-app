<?php

namespace App\Http\Controllers\Keuangan;

use App\Http\Controllers\Controller;
use App\Http\Controllers\Pinjaman\PembayaranPinjamanController;
use App\Http\Controllers\Simpanan\TransaksiSimpananController;
use App\Models\Pinjaman\PembayaranPinjaman;
use App\Models\Pinjaman\Pinjaman;
use App\Models\Simpanan\TransaksiSimpanan;
use App\Models\User;
use App\Services\DokuService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Illuminate\Support\Str;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use Throwable;

class DokuPaymentController extends Controller
{
    /**
     * Membuat sesi pembayaran DOKU Checkout (/checkout/v1/payment) untuk setoran simpanan atau angsuran pinjaman.
     */
    public function create(Request $request): JsonResponse
    {
        try {
            $user = auth('api')->user() ?? $request->user('api');
            $roleName = strtolower(trim($user?->peran?->nama ?? ''));
            $isPengurus = in_array($roleName, ['admin', 'bendahara', 'ketua', 'sekretaris'], true);

            $validated = $request->validate([
                'purpose_type' => ['required', 'string', Rule::in(['simpanan', 'pinjaman'])],
                'nominal' => ['required', 'numeric', 'min:500', 'max:50000000'],
                'id_anggota' => ['nullable', 'integer', 'exists:anggota,id_anggota'],
                'id_jenis_simpanan' => ['nullable', 'integer', 'exists:jenis_simpanan,id_jenis_simpanan'],
                'tipe' => ['nullable', 'string', 'max:40'],
                'periode' => ['nullable', 'string', 'max:7'],
                'id_pinjaman' => ['nullable', 'integer', 'exists:pinjaman,id_pinjaman'],
                'id_angsuran' => ['nullable', 'integer', 'exists:angsuran_pinjaman,id_angsuran'],
                'catatan' => ['nullable', 'string', 'max:300'],
            ]);

            $anggota = $user?->anggota;
            $idAnggota = ($isPengurus && !empty($validated['id_anggota']))
                ? (int) $validated['id_anggota']
                : ($anggota?->id_anggota);

            if (!$idAnggota) {
                return $this->failure('Profil keanggotaan Anda belum terdaftar.', null, 403);
            }

            $purposeType = strtolower($validated['purpose_type']);
            $amount = (int) round((float) $validated['nominal']);

            if ($purposeType === 'simpanan') {
                $tipeInput = trim((string) ($validated['tipe'] ?? ''));
                $idJenisSimpanan = $validated['id_jenis_simpanan'] ?? null;
                if ($tipeInput === '' && empty($idJenisSimpanan)) {
                    throw ValidationException::withMessages([
                        'tipe' => ['Jenis simpanan wajib dipilih sebelum membuat pembayaran DOKU.'],
                    ]);
                }

                [, , , $resolved] = TransaksiSimpananController::validateAndResolveSimpanan(
                    [
                        'id_anggota' => $idAnggota,
                        'nominal' => $amount,
                        'jenis_transaksi' => 'setor',
                        'periode' => $validated['periode'] ?? null,
                    ],
                    [
                        'id_jenis_simpanan' => $idJenisSimpanan,
                        'tipe' => $tipeInput,
                    ],
                    false
                );

                $amount = (int) round((float) $resolved['nominal']);
            } else {
                if (empty($validated['id_pinjaman'])) {
                    throw ValidationException::withMessages([
                        'id_pinjaman' => ['ID Pinjaman wajib diisi untuk pembayaran angsuran via DOKU.'],
                    ]);
                }

                $pinjaman = Pinjaman::query()->findOrFail((int) $validated['id_pinjaman']);
                if (!$isPengurus && (int) $pinjaman->id_anggota !== (int) $idAnggota) {
                    return $this->failure('Anda tidak berhak membayar pinjaman anggota lain.', null, 403);
                }

                if ($pinjaman->status !== 'aktif') {
                    throw ValidationException::withMessages([
                        'id_pinjaman' => ["Pembayaran tidak dapat diproses karena pinjaman berstatus '{$pinjaman->status}'."],
                    ]);
                }

                if (!empty($validated['id_angsuran'])) {
                    $cocok = DB::table('angsuran_pinjaman')
                        ->join('periode_pinjaman', 'angsuran_pinjaman.id_periode_pinjaman', '=', 'periode_pinjaman.id_periode_pinjaman')
                        ->where('periode_pinjaman.id_pinjaman', $pinjaman->id_pinjaman)
                        ->where('angsuran_pinjaman.id_angsuran', (int) $validated['id_angsuran'])
                        ->exists();

                    if (!$cocok) {
                        throw ValidationException::withMessages([
                            'id_angsuran' => ['Angsuran yang dipilih tidak sesuai dengan pinjaman ini.'],
                        ]);
                    }
                }
            }

            $prefix = $purposeType === 'simpanan' ? 'INV-SMP' : 'INV-PINJ';
            $invoiceNumber = $prefix . '-' . now()->format('YmdHis') . '-' . strtoupper(Str::random(4));

            $checkout = DokuService::createCheckout(
                $invoiceNumber,
                $amount,
                [
                    'id' => (string) ($anggota?->nomor_anggota ?? ('USR-' . ($user?->id ?? 1))),
                    'name' => (string) ($anggota?->nama_lengkap ?? $user?->name ?? 'Anggota Koperasi'),
                    'email' => (string) ($user?->email ?? 'anggota@koperasi.id'),
                    'phone' => (string) ($anggota?->nomor_telepon ?? $anggota?->no_hp ?? '081234567890'),
                ],
                60
            );

            $orderMeta = [
                'invoice_number' => $checkout['invoice_number'],
                'user_id' => $user?->id,
                'id_anggota' => $idAnggota,
                'purpose_type' => $purposeType,
                'amount' => $amount,
                'id_jenis_simpanan' => $validated['id_jenis_simpanan'] ?? null,
                'tipe' => $validated['tipe'] ?? null,
                'periode' => $validated['periode'] ?? null,
                'id_pinjaman' => $validated['id_pinjaman'] ?? null,
                'id_angsuran' => $validated['id_angsuran'] ?? null,
                'catatan' => $validated['catatan'] ?? null,
                'checkout_url' => $checkout['checkout_url'],
                'session_id' => $checkout['session_id'],
                'token_id' => $checkout['token_id'],
                'expired_datetime' => $checkout['expired_datetime'],
                'payment_methods' => $checkout['payment_methods'],
                'status' => 'PENDING',
                'channel' => null,
                'settled_at' => null,
                'settled_record_id' => null,
                'created_at' => now()->toIso8601String(),
            ];

            Cache::put("doku_order:{$checkout['invoice_number']}", $orderMeta, now()->addHours(48));

            return $this->success('Link pembayaran DOKU Checkout berhasil dibuat.', $orderMeta, 201);
        } catch (ValidationException $e) {
            return $this->failure('Validasi gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal membuat sesi pembayaran DOKU.', $e);
        }
    }

    /**
     * Memeriksa status pembayaran DOKU secara realtime dan membukukan ke ledger jika sudah SUCCESS.
     */
    public function status(Request $request, string $invoice): JsonResponse
    {
        try {
            $user = auth('api')->user() ?? $request->user('api');
            $roleName = strtolower(trim($user?->peran?->nama ?? ''));
            $isPengelola = in_array($roleName, ['admin', 'bendahara', 'ketua', 'sekretaris', 'pengawas'], true);

            $order = Cache::get("doku_order:{$invoice}");
            if ($order && !$isPengelola && (int) ($order['user_id'] ?? 0) !== (int) ($user?->id ?? -1)) {
                return $this->failure('Anda tidak berhak memeriksa status invoice ini.', null, 403);
            }

            if ($order && !empty($order['settled_at'])) {
                return $this->success('Pembayaran DOKU sudah lunas dan dibukukan.', [
                    'invoice_number' => $invoice,
                    'gateway_status' => 'SUCCESS',
                    'local_status' => 'PAID',
                    'paid' => true,
                    'channel' => $order['channel'] ?? 'DOKU_GATEWAY',
                    'settled_at' => $order['settled_at'],
                    'settled_record_id' => $order['settled_record_id'],
                    'purpose_type' => $order['purpose_type'],
                    'amount' => $order['amount'],
                ]);
            }

            $dokuJson = DokuService::checkStatus($invoice);
            $txStatus = strtoupper((string) ($dokuJson['transaction']['status'] ?? 'PENDING'));
            $channelId = (string) ($dokuJson['channel']['id'] ?? ($dokuJson['service']['id'] ?? 'DOKU_GATEWAY'));

            if ($txStatus === 'SUCCESS' && $order) {
                $order = $this->settleOrderIdempotently($invoice, $order, $channelId, $request);
            } elseif ($order && in_array($txStatus, ['FAILED', 'EXPIRED'], true)) {
                $order['status'] = $txStatus;
                Cache::put("doku_order:{$invoice}", $order, now()->addHours(48));
            }

            $paid = $txStatus === 'SUCCESS';
            return $this->success('Status pembayaran DOKU berhasil diperiksa.', [
                'invoice_number' => $invoice,
                'gateway_status' => $txStatus,
                'local_status' => $order['status'] ?? $txStatus,
                'paid' => $paid,
                'channel' => $channelId,
                'settled_at' => $order['settled_at'] ?? null,
                'settled_record_id' => $order['settled_record_id'] ?? null,
                'purpose_type' => $order['purpose_type'] ?? null,
                'amount' => $order['amount'] ?? ($dokuJson['order']['amount'] ?? null),
            ]);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal memeriksa status pembayaran DOKU.', $e);
        }
    }

    /**
     * Endpoint Webhook HTTP Notifications dari server DOKU.
     */
    public function webhook(Request $request): JsonResponse
    {
        try {
            $rawBody = $request->getContent();
            $targetPath = '/' . ltrim($request->path(), '/');

            if (!DokuService::verifyWebhookSignature($request->headers->all(), $rawBody, $targetPath)) {
                Log::warning('DOKU webhook signature tidak valid.', [
                    'path' => $targetPath,
                    'ip' => $request->ip(),
                ]);
                return $this->failure('Signature webhook DOKU tidak valid.', null, 401);
            }

            $payload = json_decode($rawBody, true);
            $invoice = (string) ($payload['order']['invoice_number'] ?? '');
            $txStatus = strtoupper((string) ($payload['transaction']['status'] ?? ''));
            $channelId = (string) ($payload['channel']['id'] ?? ($payload['service']['id'] ?? 'DOKU_GATEWAY'));

            if ($invoice === '') {
                return $this->failure('Invoice number tidak ditemukan di payload webhook.', null, 422);
            }

            $order = Cache::get("doku_order:{$invoice}");
            if ($txStatus === 'SUCCESS' && $order) {
                $this->settleOrderIdempotently($invoice, $order, $channelId, $request);
            }

            return $this->success('Webhook DOKU diterima.', [
                'invoice_number' => $invoice,
                'gateway_status' => $txStatus,
            ]);
        } catch (Throwable $e) {
            Log::error('DOKU webhook exception: ' . $e->getMessage());
            return $this->exceptionResponse('Gagal memproses webhook DOKU.', $e);
        }
    }

    /**
     * Membukukan transaksi yang sudah berstatus SUCCESS di DOKU secara idempoten ke Ledger Koperasi.
     */
    private function settleOrderIdempotently(string $invoice, array $order, string $channelId, Request $request): array
    {
        return Cache::lock("doku_settle_lock:{$invoice}", 15)->block(10, function () use ($invoice, $order, $channelId, $request) {
            $fresh = Cache::get("doku_order:{$invoice}", $order);
            if (!empty($fresh['settled_at']) && !empty($fresh['settled_record_id'])) {
                return $fresh;
            }

            $tagPattern = "%[DOKU:{$invoice}]%";
            $purpose = strtolower((string) ($fresh['purpose_type'] ?? 'simpanan'));
            $actor = !empty($fresh['user_id']) ? User::query()->find((int) $fresh['user_id']) : null;
            $safeChannel = strtolower(preg_replace('/[^a-zA-Z0-9]+/', '_', $channelId) ?: 'gateway');
            $metodeLabel = 'doku_qris_' . trim($safeChannel, '_');
            $catatanTag = trim((!empty($fresh['catatan']) ? $fresh['catatan'] . ' ' : '') . "[DOKU:{$invoice}][{$channelId}]");

            if ($purpose === 'simpanan') {
                $existing = TransaksiSimpanan::query()->where('catatan', 'like', $tagPattern)->first();
                if ($existing) {
                    $recordId = $existing->id_transaksi_simpanan;
                } else {
                    $trx = TransaksiSimpananController::executeSimpananTransaction(
                        [
                            'id_anggota' => (int) $fresh['id_anggota'],
                            'nominal' => (float) $fresh['amount'],
                            'tanggal_pembayaran' => now()->toDateString(),
                            'metode_pembayaran' => $metodeLabel,
                            'jenis_transaksi' => 'setor',
                            'periode' => $fresh['periode'] ?? null,
                            'status' => 'diterima',
                            'catatan' => $catatanTag,
                        ],
                        [
                            'id_jenis_simpanan' => $fresh['id_jenis_simpanan'] ?? null,
                            'tipe' => (string) ($fresh['tipe'] ?? ''),
                            'pencatat_id' => $fresh['user_id'] ?? null,
                        ],
                        $actor,
                        $request
                    );
                    $recordId = $trx->id_transaksi_simpanan;
                }
            } else {
                $existing = PembayaranPinjaman::query()->where('catatan', 'like', $tagPattern)->first();
                if ($existing) {
                    $recordId = $existing->id_pembayaran_pinjaman;
                } else {
                    $pembayaran = PembayaranPinjamanController::recordSettledPayment(
                        [
                            'id_pinjaman' => (int) $fresh['id_pinjaman'],
                            'id_angsuran' => $fresh['id_angsuran'] ?? null,
                            'nominal' => (float) $fresh['amount'],
                            'tanggal_pembayaran' => now()->toDateString(),
                            'metode_pembayaran' => $metodeLabel,
                            'dicatat_oleh' => $fresh['user_id'] ?? 1,
                            'catatan' => $catatanTag,
                        ],
                        $actor
                    );
                    $recordId = $pembayaran->id_pembayaran_pinjaman;
                }
            }

            $fresh['status'] = 'PAID';
            $fresh['channel'] = $channelId;
            $fresh['settled_at'] = now()->toIso8601String();
            $fresh['settled_record_id'] = $recordId;
            Cache::put("doku_order:{$invoice}", $fresh, now()->addHours(48));

            return $fresh;
        });
    }
}
