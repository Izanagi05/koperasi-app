<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\SavingsTransaction;
use App\Models\Member;
use App\Models\CashTransaction;
use App\Models\AuditLog;
use App\Services\ImageCompressionService;

class SavingsController extends Controller
{
    /**
     * Riwayat Seluruh Transaksi Simpanan
     */
    public function index(Request $request)
    {
        $user = $request->user();
        $query = SavingsTransaction::with(['member', 'recordedBy']);

        // OWASP A01: Batasi anggota biasa hanya dapat melihat simpanan milik sendiri
        if ($user && !$user->isOfficer()) {
            if ($user->member) {
                $query->where('member_id', $user->member->id);
            } else {
                return response()->json(['success' => true, 'data' => []]);
            }
        } elseif ($request->has('member_id')) {
            $query->where('member_id', $request->member_id);
        }

        if ($request->has('type') && $request->type !== 'ALL') {
            $query->where('type', $request->type);
        }

        $savings = $query->orderBy('transaction_date', 'desc')->orderBy('id', 'desc')->get();

        return response()->json([
            'success' => true,
            'data' => $savings->map(function ($s) {
                return [
                    'id' => (string) $s->id,
                    'referenceNumber' => $s->reference_number,
                    'memberId' => (string) $s->member_id,
                    'memberName' => $s->member ? $s->member->full_name : 'Anggota',
                    'memberNumber' => $s->member ? $s->member->member_number : '-',
                    'type' => $s->type,
                    'amount' => (float) $s->amount,
                    'status' => $s->status ?? 'CONFIRMED',
                    'source' => $s->source,
                    'paymentMethod' => $s->payment_method ?? 'KAS_TUNAI',
                    'proofImageUrl' => $s->proof_image_url,
                    'transactionDate' => $s->transaction_date ? $s->transaction_date->format('Y-m-d') : null,
                    'verifiedAt' => $s->verified_at ? $s->verified_at->format('Y-m-d H:i') : null,
                    'rejectionReason' => $s->rejection_reason,
                    'notes' => $s->notes,
                    'recordedBy' => $s->recordedBy ? $s->recordedBy->name : 'Bendahara',
                ];
            }),
        ]);
    }

    /**
     * Setor Simpanan Baru (Pokok atau Wajib) oleh Bendahara
     */
    public function store(Request $request)
    {
        $validated = $request->validate([
            'member_id' => 'required|exists:members,id',
            'type' => 'required|in:POKOK,WAJIB',
            'amount' => 'required|numeric|min:10000',
            'source' => 'required|in:KAS_TUNAI,BANK',
            'transaction_date' => 'nullable|date',
            'notes' => 'nullable|string',
        ]);

        $member = Member::findOrFail($validated['member_id']);
        $currentUser = $request->user();
        $date = $validated['transaction_date'] ?? now()->toDateString();
        $amount = (float) $validated['amount'];

        $refNumber = 'SAV-' . date('Ymd') . '-' . rand(1000, 9999);

        // 1. Simpan Mutasi Simpanan
        $saving = SavingsTransaction::create([
            'reference_number' => $refNumber,
            'member_id' => $member->id,
            'type' => $validated['type'],
            'amount' => $amount,
            'source' => $validated['source'],
            'transaction_date' => $date,
            'notes' => $validated['notes'] ?: "Penyetoran Simpanan {$validated['type']} oleh {$member->full_name}",
            'recorded_by_user_id' => $currentUser->id,
        ]);

        // 2. Jika tipe POKOK, mutakhirkan status simpanan pokok anggota
        if ($validated['type'] === 'POKOK') {
            $newPokok = (float) $member->simpanan_pokok_paid_amount + $amount;
            $member->simpanan_pokok_paid = true;
            $member->simpanan_pokok_paid_amount = $newPokok;
            $member->simpanan_pokok_status = $newPokok >= 1000000 ? 'PAID_FULL' : 'PARTIAL_500K';
            $member->is_loan_feature_unlocked = true;
            $member->save();
        }

        // 3. Catat Buku Kas Masuk Koperasi
        CashTransaction::create([
            'reference_number' => 'CSH-IN-' . date('Ymd') . '-' . rand(100, 999),
            'type' => 'INCOME',
            'category' => $validated['type'] === 'POKOK' ? 'SIMPANAN_POKOK' : 'SIMPANAN_WAJIB',
            'amount' => $amount,
            'date' => $date,
            'description' => "Setoran Simpanan {$validated['type']} dari {$member->full_name} ({$member->member_number})",
            'source' => $validated['source'],
            'recipient_or_vendor' => $member->full_name,
            'recorded_by_user_id' => $currentUser->id,
        ]);

        // 4. Audit Log
        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => 'CREATE',
            'module' => 'SIMPANAN',
            'entity_id' => (string) $saving->id,
            'description' => "Pencatatan setoran Simpanan {$validated['type']} Rp" . number_format($amount, 0, ',', '.') . " untuk {$member->full_name}.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => "Simpanan {$validated['type']} berhasil dibukukan.",
            'data' => $saving,
        ], 201);
    }

    /**
     * Ringkasan Saldo Simpanan Anggota
     */
    public function memberSummary(Request $request, $memberId)
    {
        $user = $request->user();
        if ($user && !$user->isOfficer() && (!$user->member || (int)$user->member->id !== (int)$memberId)) {
            return response()->json([
                'success' => false,
                'message' => 'Akses ditolak. Anda tidak berhak melihat ringkasan simpanan ini.',
            ], 403);
        }

        $member = Member::findOrFail($memberId);

        $pokokTx = (float) SavingsTransaction::where('member_id', $memberId)
            ->where('type', 'POKOK')
            ->where(function ($q) {
                $q->whereNull('status')->orWhere('status', 'CONFIRMED');
            })
            ->sum('amount');

        $pokok = max($pokokTx, (float) $member->simpanan_pokok_paid_amount);

        $wajib = (float) SavingsTransaction::where('member_id', $memberId)
            ->where('type', 'WAJIB')
            ->where(function ($q) {
                $q->whereNull('status')->orWhere('status', 'CONFIRMED');
            })
            ->sum('amount');

        $sukarelaIn = (float) SavingsTransaction::where('member_id', $memberId)
            ->where('type', 'SUKARELA')
            ->where(function ($q) {
                $q->whereNull('status')->orWhere('status', 'CONFIRMED');
            })
            ->sum('amount');

        $sukarelaOut = (float) SavingsTransaction::where('member_id', $memberId)
            ->where('type', 'PENARIKAN')
            ->where(function ($q) {
                $q->whereNull('status')->orWhere('status', 'CONFIRMED');
            })
            ->sum('amount');

        $sukarela = max(0.0, $sukarelaIn - $sukarelaOut);

        return response()->json([
            'success' => true,
            'data' => [
                'memberId' => (string) $member->id,
                'memberName' => $member->full_name,
                'pokok' => (float) $pokok,
                'wajib' => (float) $wajib,
                'sukarela' => (float) $sukarela,
                'total' => (float) ($pokok + $wajib + $sukarela),
            ],
        ]);
    }

    /**
     * Anggota Mengajukan Setoran Simpanan (Wajib / Sukarela / Pokok) dengan Upload Bukti Transfer
     */
    public function deposit(Request $request)
    {
        $user = $request->user();
        $member = $user->member;
        if (!$member && $request->has('member_id')) {
            if ($user->isOfficer()) {
                $member = Member::findOrFail($request->member_id);
            } else {
                return response()->json(['success' => false, 'message' => 'Profil anggota tidak ditemukan.'], 403);
            }
        }

        if (!$member) {
            return response()->json(['success' => false, 'message' => 'Akun Anda belum terhubung dengan data anggota.'], 422);
        }

        $validated = $request->validate([
            'type' => 'required|in:POKOK,WAJIB,SUKARELA',
            'amount' => 'required|numeric|min:5000',
            'payment_method' => 'required|in:TRANSFER_BANK,QRIS,TUNAI',
            'proof_image_url' => 'nullable|string',
            'notes' => 'nullable|string',
        ]);

        if ($validated['payment_method'] !== 'TUNAI' && empty($validated['proof_image_url'])) {
            return response()->json([
                'success' => false,
                'message' => 'Mohon unggah foto / bukti struk transfer pembayaran terlebih dahulu.',
            ], 422);
        }

        // Auto-compress bukti transfer simpanan
        if (!empty($validated['proof_image_url'])) {
            $compressedProof = ImageCompressionService::compressAndSave($validated['proof_image_url'], 'proofs/savings', 1200, 1600, 80);
            if ($compressedProof) {
                $validated['proof_image_url'] = $compressedProof;
            }
        }

        $refNumber = 'DEP-' . date('Ymd') . '-' . rand(1000, 9999);

        $saving = SavingsTransaction::create([
            'reference_number' => $refNumber,
            'member_id' => $member->id,
            'type' => $validated['type'],
            'amount' => (float) $validated['amount'],
            'status' => 'PENDING_VERIFIKASI',
            'source' => $validated['payment_method'] === 'TUNAI' ? 'KAS_TUNAI' : 'BANK',
            'payment_method' => $validated['payment_method'],
            'proof_image_url' => $validated['proof_image_url'] ?? null,
            'transaction_date' => now()->toDateString(),
            'notes' => $validated['notes'] ?: "Setoran {$validated['type']} mandiri via {$validated['payment_method']}",
            'recorded_by_user_id' => $user->id,
        ]);

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'SUBMIT',
            'module' => 'SIMPANAN',
            'entity_id' => (string) $saving->id,
            'description' => "Anggota {$member->full_name} mengajukan setoran {$saving->type} Rp" . number_format($saving->amount, 0, ',', '.') . " via {$saving->payment_method}. Menunggu verifikasi Bendahara.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Pengajuan setoran simpanan dan bukti transfer berhasil dikirim. Menunggu verifikasi Bendahara.',
            'data' => $saving,
        ], 201);
    }

    /**
     * Bendahara Memverifikasi / Menolak Bukti Transfer Setoran Simpanan Anggota
     */
    public function verify(Request $request, $id)
    {
        $saving = SavingsTransaction::with('member')->findOrFail($id);
        $currentUser = $request->user();

        $validated = $request->validate([
            'is_approved' => 'required|boolean',
            'rejection_reason' => 'nullable|string',
        ]);

        if ($validated['is_approved']) {
            $saving->status = 'CONFIRMED';
            $saving->verified_at = now();
            $saving->verified_by_user_id = $currentUser->id;
            $saving->save();

            $member = $saving->member;

            // Jika Simpanan Pokok, mutakhirkan status anggota
            if ($saving->type === 'POKOK') {
                $newPokok = (float) $member->simpanan_pokok_paid_amount + (float) $saving->amount;
                $member->simpanan_pokok_paid = true;
                $member->simpanan_pokok_paid_amount = $newPokok;
                $member->simpanan_pokok_status = $newPokok >= 1000000 ? 'PAID_FULL' : 'PARTIAL_500K';
                $member->is_loan_feature_unlocked = true;
                if ($member->status === 'REGISTERED' || $member->status === 'PAYMENT_PENDING') {
                    $member->status = 'ACTIVE';
                    $member->activated_at = now();
                }
                $member->save();
            }

            // Catat ke Buku Kas Masuk
            CashTransaction::create([
                'reference_number' => 'CSH-IN-SAV-' . date('Ymd') . '-' . rand(100, 999),
                'type' => 'INCOME',
                'category' => $saving->type === 'POKOK' ? 'SIMPANAN_POKOK' : ($saving->type === 'WAJIB' ? 'SIMPANAN_WAJIB' : 'SIMPANAN_SUKARELA'),
                'amount' => $saving->amount,
                'date' => now()->toDateString(),
                'description' => "Penerimaan setoran {$saving->type} {$saving->reference_number} dari {$member->full_name} ({$member->member_number}) via {$saving->payment_method}",
                'source' => $saving->source,
                'recipient_or_vendor' => $member->full_name,
                'recorded_by_user_id' => $currentUser->id,
            ]);

            $desc = "Bendahara menyetujui setoran simpanan {$saving->type} Rp" . number_format($saving->amount, 0, ',', '.') . " ({$saving->reference_number}) milik {$member->full_name}.";
        } else {
            $saving->status = 'DITOLAK';
            $saving->rejection_reason = $validated['rejection_reason'] ?: 'Bukti transfer tidak valid atau dana tidak masuk.';
            $saving->verified_at = now();
            $saving->verified_by_user_id = $currentUser->id;
            $saving->save();

            $desc = "Bendahara menolak setoran simpanan {$saving->reference_number}. Alasan: {$saving->rejection_reason}.";
        }

        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => 'VERIFY',
            'module' => 'SIMPANAN',
            'entity_id' => (string) $saving->id,
            'description' => $desc,
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => $validated['is_approved'] ? 'Setoran simpanan berhasil diverifikasi dan masuk ke kas koperasi.' : 'Setoran simpanan ditolak.',
            'data' => $saving,
        ]);
    }
}
