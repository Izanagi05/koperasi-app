<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use App\Models\Member;
use App\Models\User;
use App\Models\SavingsTransaction;
use App\Models\CashTransaction;
use App\Models\AuditLog;
use App\Services\ImageCompressionService;

class MemberController extends Controller
{
    /**
     * Daftar Anggota & Calon Anggota (Sekretaris, Bendahara, Ketua, Pengawas)
     */
    public function index(Request $request)
    {
        $user = $request->user();
        if ($user && !$user->isOfficer()) {
            $member = Member::with('user')->where('user_id', $user->id)->first();
            if (!$member) {
                return response()->json(['success' => true, 'data' => []]);
            }
            return response()->json([
                'success' => true,
                'data' => [[
                    'id' => (string) $member->id,
                    'memberNumber' => $member->member_number,
                    'userId' => (string) $member->user_id,
                    'fullName' => $member->full_name,
                    'nik' => $member->nik,
                    'email' => $member->email,
                    'phone' => $member->phone,
                    'address' => $member->address,
                    'occupation' => $member->occupation,
                    'birthDate' => $member->birth_date ? $member->birth_date->format('Y-m-d') : null,
                    'birthPlace' => $member->birth_place,
                    'gender' => $member->gender,
                    'ktpImage' => $member->ktp_image_url,
                    'status' => $member->status,
                    'registrationDate' => $member->registration_date ? $member->registration_date->format('Y-m-d') : null,
                    'verifiedAt' => $member->verified_at ? $member->verified_at->format('Y-m-d H:i') : null,
                    'activatedAt' => $member->activated_at ? $member->activated_at->format('Y-m-d H:i') : null,
                    'simpananPokokPaid' => (bool) $member->simpanan_pokok_paid,
                    'simpananPokokPaidAmount' => (float) $member->simpanan_pokok_paid_amount,
                    'simpananPokokStatus' => $member->simpanan_pokok_status,
                    'simpananPokokPaidAt' => $member->simpanan_pokok_paid_at ? $member->simpanan_pokok_paid_at->format('Y-m-d H:i') : null,
                    'simpananPokokReceiptNumber' => $member->simpanan_pokok_receipt_number,
                    'isLoanFeatureUnlocked' => (bool) $member->is_loan_feature_unlocked,
                    'isLegacyMember' => (bool) $member->is_legacy_member,
                ]],
            ]);
        }

        $query = Member::with('user');

        if ($request->has('status') && $request->status !== 'ALL') {
            $query->where('status', $request->status);
        }

        if ($request->has('search') && !empty($request->search)) {
            $s = $request->search;
            $query->where(function ($q) use ($s) {
                $q->where('full_name', 'ilike', "%{$s}%")
                  ->orWhere('member_number', 'ilike', "%{$s}%")
                  ->orWhere('nik', 'ilike', "%{$s}%")
                  ->orWhere('phone', 'ilike', "%{$s}%");
            });
        }

        $members = $query->orderBy('id', 'desc')->get();

        return response()->json([
            'success' => true,
            'data' => $members->map(function ($m) {
                return [
                    'id' => (string) $m->id,
                    'memberNumber' => $m->member_number,
                    'userId' => (string) $m->user_id,
                    'fullName' => $m->full_name,
                    'nik' => $m->nik,
                    'email' => $m->email,
                    'phone' => $m->phone,
                    'address' => $m->address,
                    'occupation' => $m->occupation,
                    'birthDate' => $m->birth_date ? $m->birth_date->format('Y-m-d') : null,
                    'birthPlace' => $m->birth_place,
                    'gender' => $m->gender,
                    'ktpImage' => $m->ktp_image_url,
                    'status' => $m->status,
                    'registrationDate' => $m->registration_date ? $m->registration_date->format('Y-m-d') : null,
                    'verifiedAt' => $m->verified_at ? $m->verified_at->format('Y-m-d H:i') : null,
                    'activatedAt' => $m->activated_at ? $m->activated_at->format('Y-m-d H:i') : null,
                    'simpananPokokPaid' => (bool) $m->simpanan_pokok_paid,
                    'simpananPokokPaidAmount' => (float) $m->simpanan_pokok_paid_amount,
                    'simpananPokokStatus' => $m->simpanan_pokok_status,
                    'simpananPokokPaidAt' => $m->simpanan_pokok_paid_at ? $m->simpanan_pokok_paid_at->format('Y-m-d H:i') : null,
                    'simpananPokokReceiptNumber' => $m->simpanan_pokok_receipt_number,
                    'isLoanFeatureUnlocked' => (bool) $m->is_loan_feature_unlocked,
                    'isLegacyMember' => (bool) $m->is_legacy_member,
                ];
            }),
        ]);
    }

    /**
     * Detail Anggota
     */
    public function show(Request $request, $id)
    {
        $m = Member::with('user')->findOrFail($id);
        $user = $request->user();

        // OWASP A01: Cegah IDOR
        if ($user && !$user->isOfficer() && (int)$m->user_id !== (int)$user->id) {
            return response()->json([
                'success' => false,
                'message' => 'Akses ditolak. Anda tidak memiliki izin untuk melihat profil anggota ini.',
            ], 403);
        }

        return response()->json([
            'success' => true,
            'data' => [
                'id' => (string) $m->id,
                'memberNumber' => $m->member_number,
                'userId' => (string) $m->user_id,
                'fullName' => $m->full_name,
                'nik' => $m->nik,
                'email' => $m->email,
                'phone' => $m->phone,
                'address' => $m->address,
                'occupation' => $m->occupation,
                'birthDate' => $m->birth_date ? $m->birth_date->format('Y-m-d') : null,
                'birthPlace' => $m->birth_place,
                'gender' => $m->gender,
                'ktpImage' => $m->ktp_image_url,
                'status' => $m->status,
                'registrationDate' => $m->registration_date ? $m->registration_date->format('Y-m-d') : null,
                'verifiedAt' => $m->verified_at ? $m->verified_at->format('Y-m-d H:i') : null,
                'activatedAt' => $m->activated_at ? $m->activated_at->format('Y-m-d H:i') : null,
                'simpananPokokPaid' => (bool) $m->simpanan_pokok_paid,
                'simpananPokokPaidAmount' => (float) $m->simpanan_pokok_paid_amount,
                'simpananPokokStatus' => $m->simpanan_pokok_status,
                'isLoanFeatureUnlocked' => (bool) $m->is_loan_feature_unlocked,
                'isLegacyMember' => (bool) $m->is_legacy_member,
            ]
        ]);
    }

    /**
     * Pendaftaran Mandiri Calon Anggota (Publik)
     */
    public function register(Request $request)
    {
        $validated = $request->validate([
            'fullName' => 'required|string|max:255',
            'username' => 'nullable|string|min:3|max:100|unique:users,username',
            'nik' => 'required|string|size:16|unique:members,nik',
            'email' => 'required|email|max:255|unique:users,email',
            'phone' => 'required|string|max:30|unique:users,phone',
            'address' => 'required|string',
            'occupation' => 'required|string|max:100',
            'birthDate' => 'required|date',
            'birthPlace' => 'required|string|max:100',
            'gender' => 'required|string|in:Laki-laki,Perempuan',
            'ktpImage' => 'nullable|string',
            'password' => 'required|string|min:6',
        ]);

        $username = !empty($validated['username'])
            ? strtolower(trim($validated['username']))
            : ('calon_' . substr($validated['nik'], -6) . '_' . rand(10, 99));

        return DB::transaction(function () use ($validated, $username, $request) {
            // 1. Buat User Account
            $user = User::create([
                'name' => $validated['fullName'],
                'username' => $username,
                'email' => $validated['email'],
                'phone' => $validated['phone'],
                'password' => Hash::make($validated['password']),
                'role' => 'calon_anggota',
                'is_active' => true,
                'must_change_password' => false,
            ]);

            // 2. Buat Member Record
            $candidateCount = Member::count() + 1;
            $memberNumber = 'CALON-' . date('Y') . '-' . str_pad($candidateCount, 3, '0', STR_PAD_LEFT);

            $ktpUrl = null;
            if (!empty($validated['ktpImage'])) {
                $ktpUrl = ImageCompressionService::compressAndSave($validated['ktpImage'], 'members/ktp', 1200, 800, 80);
            }

            $member = Member::create([
                'user_id' => $user->id,
                'member_number' => $memberNumber,
                'full_name' => $validated['fullName'],
                'nik' => $validated['nik'],
                'email' => $validated['email'],
                'phone' => $validated['phone'],
                'address' => $validated['address'],
                'occupation' => $validated['occupation'],
                'birth_date' => $validated['birthDate'],
                'birth_place' => $validated['birthPlace'],
                'gender' => $validated['gender'],
                'ktp_image_url' => $ktpUrl,
                'status' => 'PENDING_VERIFICATION',
                'registration_date' => now()->toDateString(),
                'simpanan_pokok_paid' => false,
                'simpanan_pokok_paid_amount' => 0.00,
                'simpanan_pokok_status' => 'UNPAID',
                'is_loan_feature_unlocked' => false,
                'is_legacy_member' => false,
            ]);

            AuditLog::create([
                'user_id' => $user->id,
                'user_name' => $user->name,
                'user_role' => 'calon_anggota',
                'action' => 'CREATE',
                'module' => 'ANGGOTA',
                'entity_id' => (string) $member->id,
                'description' => "Pendaftaran calon anggota baru: {$member->full_name} (NIK: {$member->nik}). Menunggu verifikasi berkas Sekretaris.",
                'ip_address' => $request->ip(),
                'user_agent' => $request->userAgent(),
                'created_at' => now(),
            ]);

            return response()->json([
                'success' => true,
                'message' => 'Pendaftaran berhasil dikirim. Menunggu verifikasi berkas oleh Sekretaris.',
                'data' => [
                    'user_id' => $user->id,
                    'member_id' => $member->id,
                    'member_number' => $member->member_number,
                    'username' => $username,
                ],
            ], 201);
        });
    }

    /**
     * Verifikasi Berkas KTP oleh Sekretaris
     */
    public function verify(Request $request, $id)
    {
        $member = Member::findOrFail($id);
        $currentUser = $request->user();

        $member->status = 'PAYMENT_PENDING';
        $member->verified_at = now();
        $member->verified_by_user_id = $currentUser->id;
        $member->save();

        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => 'VERIFY',
            'module' => 'ANGGOTA',
            'entity_id' => (string) $member->id,
            'description' => "Sekretaris memverifikasi berkas KTP calon anggota: {$member->full_name} ({$member->member_number}). Status kini menunggu setoran Simpanan Pokok.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Berkas pendaftaran berhasil diverifikasi. Calon anggota dapat menyetor Simpanan Pokok.',
            'data' => $member,
        ]);
    }

    /**
     * Pencatatan Simpanan Pokok oleh Bendahara
     * Minimal Rp500.000 membuka akses pinjaman; Rp1.000.000 lunas penuh.
     */
    public function paySimpananPokok(Request $request, $id)
    {
        $member = Member::findOrFail($id);
        $currentUser = $request->user();

        $validated = $request->validate([
            'amount' => 'required|numeric|min:500000',
            'source' => 'required|string|in:KAS_TUNAI,BANK',
            'notes' => 'nullable|string',
        ]);

        $amount = (float) $validated['amount'];
        $receiptNumber = 'KW-SP-' . date('Ymd') . '-' . str_pad($member->id, 3, '0', STR_PAD_LEFT);
        $newTotal = (float) $member->simpanan_pokok_paid_amount + $amount;
        $statusPokok = $newTotal >= 1000000 ? 'PAID_FULL' : 'PARTIAL_500K';

        // 1. Update status member
        $member->simpanan_pokok_paid = true;
        $member->simpanan_pokok_paid_amount = $newTotal;
        $member->simpanan_pokok_status = $statusPokok;
        $member->simpanan_pokok_paid_at = now();
        $member->simpanan_pokok_receipt_number = $receiptNumber;
        $member->is_loan_feature_unlocked = true;
        $member->status = 'ACTIVE';
        if (!$member->activated_at) {
            $member->activated_at = now();
        }

        // Ubah nomor anggota resmi jika sebelumnya masih CALON-
        if (str_starts_with($member->member_number, 'CALON-')) {
            $activeCount = Member::where('status', 'ACTIVE')->count() + 1;
            $member->member_number = 'AGT-' . date('Y') . '-' . str_pad($activeCount, 3, '0', STR_PAD_LEFT);
        }
        $member->save();

        // Ubah role user menjadi 'anggota'
        $user = $member->user;
        if ($user && $user->role === 'calon_anggota') {
            $user->role = 'anggota';
            $user->save();
        }

        // 2. Catat Mutasi Simpanan
        $refSavings = 'SAV-SP-' . date('Ymd') . '-' . str_pad($member->id, 4, '0', STR_PAD_LEFT);
        SavingsTransaction::create([
            'reference_number' => $refSavings,
            'member_id' => $member->id,
            'type' => 'POKOK',
            'amount' => $amount,
            'source' => $validated['source'],
            'transaction_date' => now()->toDateString(),
            'notes' => $validated['notes'] ?: "Pembayaran Simpanan Pokok {$statusPokok} ({$receiptNumber})",
            'recorded_by_user_id' => $currentUser->id,
        ]);

        // 3. Catat Kas Masuk Koperasi
        $refCash = 'CSH-IN-' . date('Ymd') . '-' . rand(100, 999);
        CashTransaction::create([
            'reference_number' => $refCash,
            'type' => 'INCOME',
            'category' => 'SIMPANAN_POKOK',
            'amount' => $amount,
            'date' => now()->toDateString(),
            'description' => "Penerimaan Simpanan Pokok anggota {$member->full_name} ({$member->member_number}) - Kwitansi {$receiptNumber}",
            'source' => $validated['source'],
            'recipient_or_vendor' => $member->full_name,
            'recorded_by_user_id' => $currentUser->id,
        ]);

        // 4. Audit Log
        AuditLog::create([
            'user_id' => $currentUser->id,
            'user_name' => $currentUser->name,
            'user_role' => $currentUser->role,
            'action' => 'PAYMENT',
            'module' => 'SIMPANAN',
            'entity_id' => (string) $member->id,
            'description' => "Bendahara memverifikasi setoran Simpanan Pokok Rp" . number_format($amount, 0, ',', '.') . " untuk {$member->full_name}. Hak pinjaman resmi dibuka.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => "Simpanan Pokok berhasil diverifikasi. Status keanggotaan aktif dan fasilitas pinjaman terbuka.",
            'data' => [
                'member' => $member,
                'receiptNumber' => $receiptNumber,
            ],
        ]);
    }
}
