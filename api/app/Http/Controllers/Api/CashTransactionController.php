<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\CashTransaction;
use App\Models\SavingsTransaction;
use App\Models\Loan;
use App\Models\Member;
use App\Models\AuditLog;

class CashTransactionController extends Controller
{
    /**
     * Buku Kas & Bank Koperasi
     */
    public function index(Request $request)
    {
        $query = CashTransaction::with('recordedBy');

        if ($request->has('type') && $request->type !== 'ALL') {
            $query->where('type', $request->type);
        }

        if ($request->has('source') && $request->source !== 'ALL') {
            $query->where('source', $request->source);
        }

        $transactions = $query->orderBy('date', 'desc')->orderBy('id', 'desc')->get();

        return response()->json([
            'success' => true,
            'data' => $transactions->map(function ($t) {
                return [
                    'id' => (string) $t->id,
                    'referenceNumber' => $t->reference_number,
                    'type' => $t->type,
                    'category' => $t->category,
                    'amount' => (float) $t->amount,
                    'date' => $t->date ? $t->date->format('Y-m-d') : null,
                    'description' => $t->description,
                    'source' => $t->source,
                    'recipientOrVendor' => $t->recipient_or_vendor,
                    'recordedBy' => $t->recordedBy ? $t->recordedBy->name : 'Bendahara',
                ];
            }),
        ]);
    }

    /**
     * Catat Mutasi Kas Masuk / Keluar Manual
     */
    public function store(Request $request)
    {
        $validated = $request->validate([
            'type' => 'required|in:INCOME,EXPENSE',
            'category' => 'required|string',
            'amount' => 'required|numeric|min:1000',
            'date' => 'nullable|date',
            'description' => 'required|string',
            'source' => 'required|in:KAS_TUNAI,BANK',
            'recipient_or_vendor' => 'nullable|string',
        ]);

        $currentUser = $request->user();
        $date = $validated['date'] ?? now()->toDateString();
        $refPrefix = $validated['type'] === 'INCOME' ? 'CSH-IN-' : 'CSH-OUT-';
        $refNumber = $refPrefix . date('Ymd') . '-' . rand(100, 999);

        $cash = CashTransaction::create([
            'reference_number' => $refNumber,
            'type' => $validated['type'],
            'category' => $validated['category'],
            'amount' => $validated['amount'],
            'date' => $date,
            'description' => $validated['description'],
            'source' => $validated['source'],
            'recipient_or_vendor' => $validated['recipient_or_vendor'] ?? null,
            'recorded_by_user_id' => $currentUser->id,
        ]);

        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => 'CREATE',
            'module' => 'KAS',
            'entity_id' => (string) $cash->id,
            'description' => "Pencatatan mutasi kas {$cash->type} ({$cash->category}) Rp" . number_format($cash->amount, 0, ',', '.') . ": {$cash->description}.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Transaksi kas berhasil dicatat ke buku kas koperasi.',
            'data' => $cash,
        ], 201);
    }

    /**
     * Ikhtisar Keuangan Real-Time (Financial Overview)
     */
    public function overview()
    {
        // Kas Masuk & Kas Keluar
        $income = CashTransaction::where('type', 'INCOME')->sum('amount');
        $expense = CashTransaction::where('type', 'EXPENSE')->sum('amount');
        $saldoKas = (float) ($income - $expense);

        // Kas Tunai vs Kas Bank
        $kasTunaiIncome = CashTransaction::where('source', 'KAS_TUNAI')->where('type', 'INCOME')->sum('amount');
        $kasTunaiExpense = CashTransaction::where('source', 'KAS_TUNAI')->where('type', 'EXPENSE')->sum('amount');
        $kasTunai = (float) ($kasTunaiIncome - $kasTunaiExpense);

        $kasBankIncome = CashTransaction::where('source', 'BANK')->where('type', 'INCOME')->sum('amount');
        $kasBankExpense = CashTransaction::where('source', 'BANK')->where('type', 'EXPENSE')->sum('amount');
        $kasBank = (float) ($kasBankIncome - $kasBankExpense);

        // Total Simpanan
        $totalSimpanan = (float) SavingsTransaction::sum('amount');

        // Total Piutang Pinjaman Aktif
        $totalPiutang = (float) Loan::whereIn('status', ['ACTIVE', 'EXTENDED'])->sum('remaining_balance');

        // Pendapatan Admin
        $pendapatanAdmin = (float) CashTransaction::where('category', 'BIAYA_ADMINISTRASI')->sum('amount');

        // Anggota Aktif & Pinjaman Aktif
        $activeMembersCount = Member::where('status', 'ACTIVE')->count();
        $activeLoansCount = Loan::whereIn('status', ['ACTIVE', 'EXTENDED'])->count();

        // Total Aset = Saldo Kas + Piutang Pinjaman
        $totalAset = $saldoKas + $totalPiutang;

        return response()->json([
            'success' => true,
            'data' => [
                'totalAset' => $totalAset,
                'totalSimpanan' => $totalSimpanan,
                'totalPiutang' => $totalPiutang,
                'saldoKas' => $saldoKas,
                'kasTunai' => $kasTunai,
                'kasBank' => $kasBank,
                'pendapatanAdmin' => $pendapatanAdmin,
                'activeMembersCount' => $activeMembersCount,
                'activeLoansCount' => $activeLoansCount,
            ],
        ]);
    }
}
