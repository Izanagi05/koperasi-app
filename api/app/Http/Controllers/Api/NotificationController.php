<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use App\Models\CmsContent;
use App\Models\AuditLog;
use Carbon\Carbon;

class NotificationController extends Controller
{
    /**
     * Dapatkan daftar notifikasi untuk pengguna (gabungan notifikasi personal/sistem & broadcast pengurus)
     */
    public function index(Request $request)
    {
        $user = $request->user();

        // 1. Ambil notifikasi siaran pengurus dari CmsContent
        $broadcastRecord = CmsContent::where('section_key', 'broadcast_notifications')->first();
        $broadcasts = $broadcastRecord ? ($broadcastRecord->content_payload ?? []) : [];

        // 2. Data default bawaan jika siaran masih kosong
        if (empty($broadcasts)) {
            $broadcasts = [
                [
                    'id' => 'notif-def-1',
                    'title' => 'Selamat Datang di Mobile Koperasi PMI',
                    'body' => 'Aplikasi Koperasi Simpan Pinjam & Pemberdayaan Usaha Buruh Migran Indramayu siap mendampingi kemandirian finansial Anda.',
                    'time' => 'Baru saja',
                    'category' => 'INFO & PROMO',
                    'category_code' => 'info',
                    'icon' => 'campaign',
                    'author_name' => 'Pengurus Koperasi',
                    'author_role' => 'ketua',
                    'created_at' => Carbon::now()->toIso8601String(),
                ],
                [
                    'id' => 'notif-def-2',
                    'title' => 'Jadwal Rapat Anggota Tahunan (RAT)',
                    'body' => 'Laporan Pertanggungjawaban Pengurus & Pengawas RAT Tahun Buku 2026 dapat diunduh melalui tab Profil > Laporan RAT.',
                    'time' => '1 hari yang lalu',
                    'category' => 'INFO & PROMO',
                    'category_code' => 'info',
                    'icon' => 'card_giftcard',
                    'author_name' => 'Sekretariat Koperasi',
                    'author_role' => 'sekretaris',
                    'created_at' => Carbon::now()->subDay()->toIso8601String(),
                ],
                [
                    'id' => 'notif-def-3',
                    'title' => 'Program Inkubasi Usaha Purna PMI',
                    'body' => 'Daftarkan usaha mikro Anda (kuliner, pertanian, perdagangan) untuk mendapatkan pendampingan sertifikasi halal dan NIB gratis.',
                    'time' => '3 hari yang lalu',
                    'category' => 'INFO & PROMO',
                    'category_code' => 'info',
                    'icon' => 'auto_awesome',
                    'author_name' => 'Divisi Pemberdayaan',
                    'author_role' => 'pengurus',
                    'created_at' => Carbon::now()->subDays(3)->toIso8601String(),
                ],
            ];
        }

        // Urutkan broadcast terbaru di atas
        usort($broadcasts, function ($a, $b) {
            $tA = isset($a['created_at']) ? strtotime($a['created_at']) : 0;
            $tB = isset($b['created_at']) ? strtotime($b['created_at']) : 0;
            return $tB <=> $tA;
        });

        return response()->json([
            'success' => true,
            'data' => $broadcasts,
        ]);
    }

    /**
     * Pengurus menyiarkan notifikasi baru ke seluruh anggota
     */
    public function store(Request $request)
    {
        $validated = $request->validate([
            'title' => 'required|string|max:150',
            'body' => 'required|string|max:1000',
            'category' => 'nullable|string|max:50',
            'icon' => 'nullable|string|max:50',
        ]);

        $user = $request->user();

        $category = $validated['category'] ?? 'INFO & PROMO';
        $categoryCode = 'info';
        if (stripos($category, 'transaksi') !== false) {
            $categoryCode = 'transaction';
        } elseif (stripos($category, 'pinjam') !== false) {
            $categoryCode = 'loan';
        }

        $newNotification = [
            'id' => 'notif-adm-' . uniqid(),
            'title' => $validated['title'],
            'body' => $validated['body'],
            'time' => 'Baru saja',
            'category' => $category,
            'category_code' => $categoryCode,
            'icon' => $validated['icon'] ?? 'campaign',
            'author_name' => $user->name,
            'author_role' => $user->role,
            'created_at' => Carbon::now()->toIso8601String(),
        ];

        $broadcastRecord = CmsContent::firstOrNew(['section_key' => 'broadcast_notifications']);
        $existing = $broadcastRecord->content_payload ?? [];
        if (!is_array($existing)) {
            $existing = [];
        }

        array_unshift($existing, $newNotification);
        // Batasi maksimal 50 riwayat notifikasi siaran
        if (count($existing) > 50) {
            $existing = array_slice($existing, 0, 50);
        }

        $broadcastRecord->content_payload = $existing;
        $broadcastRecord->updated_by_user_id = $user->id;
        $broadcastRecord->save();

        // Audit Trail
        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'CREATE',
            'module' => 'NOTIFIKASI',
            'entity_id' => $newNotification['id'],
            'description' => "Pengurus {$user->name} menyiarkan notifikasi: {$validated['title']}",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Notifikasi siaran berhasil dikirimkan ke seluruh anggota.',
            'data' => $newNotification,
        ]);
    }

    /**
     * Hapus notifikasi siaran
     */
    public function destroy(Request $request, $id)
    {
        $user = $request->user();
        $broadcastRecord = CmsContent::where('section_key', 'broadcast_notifications')->first();
        if (!$broadcastRecord) {
            return response()->json(['success' => true, 'message' => 'Notifikasi tidak ditemukan.']);
        }

        $existing = $broadcastRecord->content_payload ?? [];
        $filtered = array_values(array_filter($existing, function ($item) use ($id) {
            return ($item['id'] ?? '') !== $id;
        }));

        $broadcastRecord->content_payload = $filtered;
        $broadcastRecord->updated_by_user_id = $user->id;
        $broadcastRecord->save();

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'DELETE',
            'module' => 'NOTIFIKASI',
            'entity_id' => $id,
            'description' => "Pengurus {$user->name} menghapus notifikasi siaran ID {$id}.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        return response()->json([
            'success' => true,
            'message' => 'Notifikasi berhasil dihapus.',
        ]);
    }
}

