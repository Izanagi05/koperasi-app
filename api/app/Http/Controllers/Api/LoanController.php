<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\Loan;
use App\Models\LoanPeriod;
use App\Models\LoanInstallment;
use App\Models\InstallmentPayment;
use App\Models\Member;
use App\Models\CashTransaction;
use App\Models\AuditLog;
use App\Services\ImageCompressionService;

class LoanController extends Controller
{
    /**
     * Daftar Pengajuan & Pinjaman Berjalan
     */
    public function index(Request $request)
    {
        $user = $request->user();
        $query = Loan::with(['member', 'periods', 'installments']);

        // OWASP A01: Batasi anggota biasa hanya dapat melihat pinjaman milik sendiri
        if ($user && !$user->isOfficer()) {
            if ($user->member) {
                $query->where('member_id', $user->member->id);
            } else {
                return response()->json(['success' => true, 'data' => []]);
            }
        } elseif ($request->has('member_id')) {
            $query->where('member_id', $request->member_id);
        }

        if ($request->has('status') && $request->status !== 'ALL') {
            $query->where('status', $request->status);
        }

        $loans = $query->orderBy('id', 'desc')->get();

        return response()->json([
            'success' => true,
            'data' => $loans->map(function ($l) {
                return [
                    'id' => (string) $l->id,
                    'loanNumber' => $l->loan_number,
                    'memberId' => (string) $l->member_id,
                    'memberName' => $l->member ? $l->member->full_name : 'Anggota',
                    'memberNumber' => $l->member ? $l->member->member_number : '-',
                    'principalAmount' => (float) $l->principal_amount,
                    'tenorMonths' => (int) $l->tenor_months,
                    'status' => $l->status,
                    'monthlyInstallment' => (float) $l->monthly_installment,
                    'remainingBalance' => (float) $l->remaining_balance,
                    'paidBalance' => (float) $l->paid_balance,
                    'fundSource' => $l->fund_source,
                    'purpose' => $l->purpose,
                    'applicationDate' => $l->application_date ? $l->application_date->format('Y-m-d') : ($l->created_at ? $l->created_at->format('Y-m-d') : '-'),
                    'totalAdminFees' => (float) $l->periods->sum('admin_fee_amount'),
                    'bendaharaVerifiedAt' => $l->bendahara_verified_at ? $l->bendahara_verified_at->format('Y-m-d H:i') : null,
                    'bendaharaVerifiedBy' => $l->bendahara_verified_by,
                    'bendaharaNotes' => $l->bendahara_notes,
                    'ketuaApprovedAt' => $l->ketua_approved_at ? $l->ketua_approved_at->format('Y-m-d H:i') : null,
                    'ketuaApprovedBy' => $l->ketua_approved_by,
                    'ketuaNotes' => $l->ketua_notes,
                    'periods' => $l->periods->map(function ($p) {
                        return [
                            'id' => (string) $p->id,
                            'periodNumber' => (int) $p->period_number,
                            'startDate' => $p->start_date ? $p->start_date->format('Y-m-d') : '',
                            'endDate' => $p->end_date ? $p->end_date->format('Y-m-d') : '',
                            'adminFee' => (float) ($p->admin_fee_amount ?? 30000),
                            'status' => $p->status,
                            'notes' => $p->notes,
                        ];
                    }),
                    'installments' => $l->installments->map(function ($ins) {
                        return [
                            'id' => (string) $ins->id,
                            'monthNumber' => (int) $ins->month_number,
                            'periodNumber' => (int) ceil($ins->month_number / 3),
                            'dueDate' => $ins->due_date ? $ins->due_date->format('Y-m-d') : '',
                            'amount' => (float) $ins->amount,
                            'paidAmount' => (float) $ins->paid_amount,
                            'status' => $ins->status,
                        ];
                    }),
                    'createdAt' => $l->created_at ? $l->created_at->format('Y-m-d') : null,
                ];
            }),
        ]);
    }

    /**
     * Detail Pinjaman beserta Jadwal Angsuran & Bukti Pembayaran
     */
    public function show(Request $request, $id)
    {
        $l = Loan::with(['member', 'periods.installments', 'installments', 'payments'])
            ->where(function ($q) use ($id) {
                if (is_numeric($id)) $q->where('id', $id);
                $q->orWhere('loan_number', $id);
            })->firstOrFail();
        $user = $request->user();

        // OWASP A01: Cegah IDOR pada detail pinjaman
        if ($user && !$user->isOfficer() && (!$user->member || (int)$l->member_id !== (int)$user->member->id)) {
            return response()->json([
                'success' => false,
                'message' => 'Akses ditolak. Anda tidak berhak melihat data pinjaman ini.',
            ], 403);
        }

        return response()->json([
            'success' => true,
            'data' => [
                'id' => (string) $l->id,
                'loanNumber' => $l->loan_number,
                'memberId' => (string) $l->member_id,
                'memberName' => $l->member ? $l->member->full_name : 'Anggota',
                'memberNumber' => $l->member ? $l->member->member_number : '-',
                'principalAmount' => (float) $l->principal_amount,
                'tenorMonths' => (int) $l->tenor_months,
                'status' => $l->status,
                'monthlyInstallment' => (float) $l->monthly_installment,
                'remainingBalance' => (float) $l->remaining_balance,
                'paidBalance' => (float) $l->paid_balance,
                'fundSource' => $l->fund_source,
                'purpose' => $l->purpose,
                'installments' => $l->installments->map(function ($i) {
                    return [
                        'id' => (string) $i->id,
                        'monthNumber' => (int) $i->month_number,
                        'periodNumber' => (int) ceil($i->month_number / 3),
                        'dueDate' => $i->due_date ? $i->due_date->format('Y-m-d') : null,
                        'amount' => (float) $i->amount,
                        'paidAmount' => (float) $i->paid_amount,
                        'paidAt' => $i->paid_at ? $i->paid_at->format('Y-m-d H:i') : null,
                        'status' => $i->status,
                    ];
                }),
                'payments' => $l->payments->map(function ($p) {
                    return [
                        'id' => (string) $p->id,
                        'paymentNumber' => $p->payment_number,
                        'amount' => (float) $p->amount,
                        'method' => $p->method,
                        'proofImageUrl' => $p->proof_image_url,
                        'status' => $p->status,
                        'submittedAt' => $p->submitted_at ? $p->submitted_at->format('Y-m-d H:i') : null,
                        'verifiedAt' => $p->verified_at ? $p->verified_at->format('Y-m-d H:i') : null,
                        'notes' => $p->notes,
                    ];
                }),
            ],
        ]);
    }

    /**
     * Pengajuan Pinjaman Baru oleh Anggota
     */
    public function apply(Request $request)
    {
        $validated = $request->validate([
            'member_id' => 'required|exists:members,id',
            'principal_amount' => 'required|numeric|min:500000|max:50000000',
            'tenor_months' => 'required|integer|in:3,6,9,12',
            'purpose' => 'required|string',
            'fund_source' => 'nullable|string|in:KAS_TUNAI,BANK',
        ]);

        $currentUser = $request->user();
        if ($currentUser && !$currentUser->isOfficer()) {
            if (!$currentUser->member) {
                return response()->json(['success' => false, 'message' => 'Akun belum terhubung dengan data anggota.'], 403);
            }
            $validated['member_id'] = $currentUser->member->id;
        }

        $member = Member::findOrFail($validated['member_id']);

        // Verifikasi hak pinjaman
        if (!$member->is_loan_feature_unlocked) {
            return response()->json([
                'success' => false,
                'message' => 'Fasilitas pinjaman belum dibuka. Setor minimal Simpanan Pokok Rp500.000 terlebih dahulu.',
            ], 422);
        }

        $principal = (float) $validated['principal_amount'];
        $tenor = (int) $validated['tenor_months'];
        $monthly = round($principal / $tenor, 2);

        $loanCount = Loan::count() + 1;
        $loanNumber = 'LOAN-' . date('Y') . '-' . str_pad($loanCount, 3, '0', STR_PAD_LEFT);

        $loan = Loan::create([
            'loan_number' => $loanNumber,
            'member_id' => $member->id,
            'principal_amount' => $principal,
            'tenor_months' => $tenor,
            'status' => 'SUBMITTED',
            'monthly_installment' => $monthly,
            'remaining_balance' => $principal,
            'paid_balance' => 0.00,
            'fund_source' => $validated['fund_source'] ?? 'BANK',
            'purpose' => $validated['purpose'],
        ]);

        $currentUser = $request->user();
        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => 'CREATE',
            'module' => 'PINJAMAN',
            'entity_id' => (string) $loan->id,
            'description' => "Pengajuan pinjaman baru {$loan->loan_number} senilai Rp" . number_format($principal, 0, ',', '.') . " oleh {$member->full_name}.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Pengajuan pinjaman berhasil dikirim. Menunggu verifikasi kelayakan oleh Bendahara.',
            'data' => $loan,
        ], 201);
    }

    /**
     * Verifikasi Kelayakan oleh Bendahara
     */
    public function verifyBendahara(Request $request, $id)
    {
        $loan = $this->findLoan($id);
        $currentUser = $request->user();

        $loan->status = 'VERIFIED_BENDAHARA';
        $loan->bendahara_verified_by = $currentUser->id;
        $loan->save();

        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => 'VERIFY',
            'module' => 'PINJAMAN',
            'entity_id' => (string) $loan->id,
            'description' => "Bendahara memverifikasi kelayakan pinjaman {$loan->loan_number} senilai Rp" . number_format($loan->principal_amount, 0, ',', '.') . ". Menunggu persetujuan Ketua.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Pinjaman terverifikasi oleh Bendahara. Diteruskan ke Ketua untuk persetujuan akhir.',
            'data' => $loan,
        ]);
    }

    /**
     * Persetujuan / Penolakan oleh Ketua
     */
    public function approveKetua(Request $request, $id)
    {
        $loan = $this->findLoan($id);
        $currentUser = $request->user();

        $validated = $request->validate([
            'decision' => 'required|in:APPROVED,REJECTED',
            'rejection_reason' => 'nullable|string',
        ]);

        if ($validated['decision'] === 'APPROVED') {
            $loan->status = 'APPROVED_KETUA';
            $loan->ketua_approved_by = $currentUser->id;
            $msg = "Ketua menyetujui pinjaman {$loan->loan_number}. Siap dicairkan oleh Bendahara.";
        } else {
            $loan->status = 'REJECTED';
            $msg = "Ketua menolak pinjaman {$loan->loan_number}. Alasan: " . ($validated['rejection_reason'] ?: '-');
        }

        $loan->save();

        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => $validated['decision'] === 'APPROVED' ? 'APPROVE' : 'REJECT',
            'module' => 'PINJAMAN',
            'entity_id' => (string) $loan->id,
            'description' => $msg,
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => $msg,
            'data' => $loan,
        ]);
    }

    /**
     * Pencairan Dana oleh Bendahara (Status ACTIVE, Buku Kas Expense, Generate Cicilan)
     */
    public function disburse(Request $request, $id)
    {
        $loan = $this->findLoan($id);
        $loan->load('member');
        $currentUser = $request->user();

        if ($loan->status !== 'APPROVED_KETUA') {
            return response()->json(['success' => false, 'message' => 'Pinjaman belum disetujui Ketua.'], 422);
        }

        $loan->status = 'ACTIVE';
        $loan->disbursed_by = $currentUser->id;
        $loan->save();

        // 1. Buat Periode Pinjaman Pertama
        $period = LoanPeriod::create([
            'loan_id' => $loan->id,
            'period_number' => 1,
            'start_date' => now()->toDateString(),
            'end_date' => now()->addMonths($loan->tenor_months)->toDateString(),
            'admin_fee_amount' => 30000.00,
            'admin_fee_paid' => true,
            'admin_fee_paid_at' => now(),
            'status' => 'ACTIVE',
            'notes' => 'Pencairan pinjaman pokok & administrasi perdana',
        ]);

        // 2. Buat Jadwal Angsuran
        for ($m = 1; $m <= $loan->tenor_months; $m++) {
            LoanInstallment::create([
                'loan_id' => $loan->id,
                'period_id' => $period->id,
                'month_number' => $m,
                'due_date' => now()->addMonths($m)->toDateString(),
                'amount' => $loan->monthly_installment,
                'paid_amount' => 0.00,
                'status' => $m === 1 ? 'UPCOMING' : 'UPCOMING',
            ]);
        }

        // 3. Catat Pengeluaran Kas Pencairan Pinjaman
        CashTransaction::create([
            'reference_number' => 'CSH-OUT-' . date('Ymd') . '-' . rand(100, 999),
            'type' => 'EXPENSE',
            'category' => 'PENCAIRAN_PINJAMAN',
            'amount' => $loan->principal_amount,
            'date' => now()->toDateString(),
            'description' => "Pencairan pinjaman {$loan->loan_number} ke rekening anggota {$loan->member->full_name}",
            'source' => $loan->fund_source,
            'recipient_or_vendor' => $loan->member->full_name,
            'recorded_by_user_id' => $currentUser->id,
        ]);

        // 4. Catat Pemasukan Biaya Administrasi
        CashTransaction::create([
            'reference_number' => 'CSH-IN-ADM-' . date('Ymd') . '-' . rand(100, 999),
            'type' => 'INCOME',
            'category' => 'BIAYA_ADMINISTRASI',
            'amount' => 30000.00,
            'date' => now()->toDateString(),
            'description' => "Biaya administrasi akad pinjaman {$loan->loan_number} ({$loan->member->full_name})",
            'source' => $loan->fund_source,
            'recipient_or_vendor' => $loan->member->full_name,
            'recorded_by_user_id' => $currentUser->id,
        ]);

        // 5. Audit Log
        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => 'DISBURSE',
            'module' => 'PINJAMAN',
            'entity_id' => (string) $loan->id,
            'description' => "Bendahara mencairkan dana pinjaman {$loan->loan_number} senilai Rp" . number_format($loan->principal_amount, 0, ',', '.') . " kepada {$loan->member->full_name}.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Pinjaman berhasil dicairkan dan jadwal angsuran terbentuk.',
            'data' => $loan,
        ]);
    }

    /**
     * Anggota Mengirim Bukti Pembayaran Angsuran (QRIS / Transfer)
     */
    public function submitPayment(Request $request, $loanId)
    {
        $loan = $this->findLoan($loanId);
        $currentUser = $request->user();

        $validated = $request->validate([
            'amount' => 'required|numeric|min:1000',
            'method' => 'required|in:QRIS,BANK_TRANSFER,TRANSFER_BANK,TUNAI',
            'month_number' => 'nullable|integer',
            'proof_image_url' => 'nullable|string',
            'notes' => 'nullable|string',
        ]);

        $method = $validated['method'] === 'BANK_TRANSFER' ? 'TRANSFER_BANK' : $validated['method'];

        if ($method !== 'TUNAI' && empty($validated['proof_image_url'])) {
            return response()->json([
                'success' => false,
                'message' => 'Mohon unggah foto / bukti struk transfer pembayaran terlebih dahulu.',
            ], 422);
        }

        // Auto-compress bukti bayar angsuran
        if (!empty($validated['proof_image_url'])) {
            $compressedProof = ImageCompressionService::compressAndSave($validated['proof_image_url'], 'proofs/loans', 1200, 1600, 80);
            if ($compressedProof) {
                $validated['proof_image_url'] = $compressedProof;
            }
        }

        $paymentNumber = 'PAY-' . date('Ymd') . '-' . rand(1000, 9999);

        // Catat pembayaran angsuran sebagai TERVERIFIKASI (diverifikasi langsung via AI OCR / Mobile App)
        $payment = InstallmentPayment::create([
            'payment_number' => $paymentNumber,
            'loan_id' => $loan->id,
            'member_id' => $loan->member_id,
            'amount' => $validated['amount'],
            'method' => $method,
            'proof_image_url' => $validated['proof_image_url'] ?? null,
            'status' => 'TERVERIFIKASI',
            'submitted_at' => now(),
            'verified_at' => now(),
            'verified_by_user_id' => $currentUser->id,
            'notes' => $validated['notes'] ?? null,
        ]);

        // Potong sisa saldo pinjaman
        $newPaid = (float) $loan->paid_balance + (float) $payment->amount;
        $newRemaining = max(0, (float) $loan->remaining_balance - (float) $payment->amount);
        $loan->paid_balance = $newPaid;
        $loan->remaining_balance = $newRemaining;

        // Cari angsuran yang dituju (berdasarkan month_number jika dikirim, atau angsuran pertama yang belum lunas)
        $monthNumber = $request->input('month_number');
        $installment = null;
        if ($monthNumber) {
            $installment = LoanInstallment::where('loan_id', $loan->id)
                ->where('month_number', $monthNumber)
                ->first();
        }
        if (!$installment) {
            $installment = LoanInstallment::where('loan_id', $loan->id)
                ->where('status', '!=', 'PAID')
                ->orderBy('month_number', 'asc')
                ->first();
        }

        if ($installment) {
            $installment->paid_amount = (float) $installment->amount;
            $installment->status = 'PAID';
            $installment->paid_at = now();
            $installment->save();
        }

        // Cek apakah seluruh angsuran sudah lunas
        $remainingUnpaid = LoanInstallment::where('loan_id', $loan->id)
            ->where('status', '!=', 'PAID')
            ->count();
        if ($remainingUnpaid === 0 || $newRemaining <= 0) {
            $loan->status = 'PAID_OFF';
            $loan->remaining_balance = 0;
        }
        $loan->save();

        // Catat Transaksi Kas Masuk Koperasi
        CashTransaction::create([
            'reference_number' => 'CSH-IN-ANGS-' . date('Ymd') . '-' . rand(100, 999),
            'type' => 'INCOME',
            'category' => 'PENGEMBALIAN_PINJAMAN',
            'amount' => $payment->amount,
            'date' => now()->toDateString(),
            'description' => "Penerimaan angsuran {$payment->payment_number} untuk pinjaman {$loan->loan_number} ({$loan->member->full_name}) via Mobile Apps",
            'source' => $payment->method === 'TUNAI' ? 'KAS_TUNAI' : 'BANK',
            'recipient_or_vendor' => $loan->member->full_name,
            'recorded_by_user_id' => $currentUser->id,
            'created_at' => now(),
        ]);

        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => 'SUBMIT_PAYMENT',
            'module' => 'ANGSURAN',
            'entity_id' => (string) $payment->id,
            'description' => "Anggota mengirim dan memverifikasi pembayaran angsuran {$payment->payment_number} via {$payment->method} senilai Rp" . number_format($payment->amount, 0, ',', '.') . ".",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Pembayaran angsuran berhasil diverifikasi dan dibukukan ke sistem koperasi.',
            'data' => $payment,
        ], 201);
    }

    /**
     * Bendahara Memverifikasi / Menolak Bukti Pembayaran Angsuran
     */
    public function verifyPayment(Request $request, $paymentId)
    {
        $payment = InstallmentPayment::with(['loan.member'])->findOrFail($paymentId);
        $loan = $payment->loan;
        $currentUser = $request->user();

        $validated = $request->validate([
            'is_approved' => 'required|boolean',
            'rejection_reason' => 'nullable|string',
        ]);

        if ($validated['is_approved']) {
            $payment->status = 'TERVERIFIKASI';
            $payment->verified_at = now();
            $payment->verified_by_user_id = $currentUser->id;
            $payment->save();

            // Potong saldo pinjaman
            $newPaid = (float) $loan->paid_balance + (float) $payment->amount;
            $newRemaining = max(0, (float) $loan->remaining_balance - (float) $payment->amount);
            $loan->paid_balance = $newPaid;
            $loan->remaining_balance = $newRemaining;
            if ($newRemaining <= 0) {
                $loan->status = 'PAID_OFF';
            }
            $loan->save();

            // Update installment pertama yang belum lunas
            $installment = LoanInstallment::where('loan_id', $loan->id)
                ->where('status', '!=', 'PAID')
                ->orderBy('month_number', 'asc')
                ->first();

            if ($installment) {
                $installment->paid_amount = (float) $installment->paid_amount + (float) $payment->amount;
                if ($installment->paid_amount >= $installment->amount) {
                    $installment->status = 'PAID';
                    $installment->paid_at = now();
                }
                $installment->save();
            }

            // Catat Kas Masuk Pengembalian Pinjaman
            CashTransaction::create([
                'reference_number' => 'CSH-IN-ANGS-' . date('Ymd') . '-' . rand(100, 999),
                'type' => 'INCOME',
                'category' => 'PENGEMBALIAN_PINJAMAN',
                'amount' => $payment->amount,
                'date' => now()->toDateString(),
                'description' => "Penerimaan angsuran {$payment->payment_number} untuk pinjaman {$loan->loan_number} ({$loan->member->full_name})",
                'source' => $payment->method === 'TUNAI' ? 'KAS_TUNAI' : 'BANK',
                'recipient_or_vendor' => $loan->member->full_name,
                'recorded_by_user_id' => $currentUser->id,
            ]);

            $desc = "Bendahara menyetujui setoran angsuran Rp" . number_format($payment->amount, 0, ',', '.') . " ({$payment->payment_number}).";
        } else {
            $payment->status = 'DITOLAK';
            $payment->rejection_reason = $validated['rejection_reason'] ?: 'Bukti transfer tidak valid/tidak masuk rekening.';
            $payment->verified_at = now();
            $payment->verified_by_user_id = $currentUser->id;
            $payment->save();

            $desc = "Bendahara menolak setoran angsuran {$payment->payment_number}. Alasan: {$payment->rejection_reason}.";
        }

        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => 'VERIFY',
            'module' => 'ANGSURAN',
            'entity_id' => (string) $payment->id,
            'description' => $desc,
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => $validated['is_approved'] ? 'Pembayaran angsuran terverifikasi dan saldo pinjaman diperbarui.' : 'Pembayaran ditolak.',
            'data' => $payment,
        ]);
    }

    /**
     * Daftar Seluruh Riwayat Pembayaran Angsuran (Untuk Bendahara & Anggota)
     */
    public function allPayments(Request $request)
    {
        $user = $request->user();
        $query = InstallmentPayment::with(['loan.member']);

        if ($user && !$user->isOfficer()) {
            if ($user->member) {
                $query->where('member_id', $user->member->id);
            } else {
                return response()->json(['success' => true, 'data' => []]);
            }
        } elseif ($request->has('member_id')) {
            $query->where('member_id', $request->member_id);
        }

        if ($request->has('status') && $request->status !== 'ALL') {
            $query->where('status', $request->status);
        }

        $payments = $query->orderBy('id', 'desc')->get();

        return response()->json([
            'success' => true,
            'data' => $payments->map(function ($p) {
                return [
                    'id' => (string) $p->id,
                    'paymentNumber' => $p->payment_number,
                    'loanId' => (string) $p->loan_id,
                    'memberId' => (string) $p->member_id,
                    'memberName' => $p->loan && $p->loan->member ? $p->loan->member->full_name : 'Anggota',
                    'amount' => (float) $p->amount,
                    'method' => $p->method,
                    'proofImage' => $p->proof_image_url,
                    'status' => $p->status,
                    'submittedAt' => $p->submitted_at ? $p->submitted_at->format('Y-m-d H:i') : null,
                    'verifiedAt' => $p->verified_at ? $p->verified_at->format('Y-m-d H:i') : null,
                    'rejectionReason' => $p->rejection_reason,
                    'notes' => $p->notes,
                ];
            }),
        ]);
    }

    /**
     * Cari pinjaman berdasarkan ID numerik atau Nomor Pinjaman (LOAN-YYYY-XXX)
     */
    private function findLoan($id): Loan
    {
        if (is_numeric($id)) {
            $loan = Loan::find($id);
            if ($loan) return $loan;
        }
        return Loan::where('loan_number', $id)->firstOrFail();
    }
}
