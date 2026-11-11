<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\Api\AuthController;
use App\Http\Controllers\Api\CmsPublicController;
use App\Http\Controllers\Api\CmsAdminController;
use App\Http\Controllers\Api\OfficerAdminController;
use App\Http\Controllers\Api\MemberController;
use App\Http\Controllers\Api\SavingsController;
use App\Http\Controllers\Api\LoanController;
use App\Http\Controllers\Api\CashTransactionController;
use App\Http\Controllers\Api\InventoryController;
use App\Http\Controllers\Api\AuditLogController;
use App\Http\Controllers\Api\AiConsultantController;
use App\Http\Controllers\Api\NotificationController;

/*
|--------------------------------------------------------------------------
| API Routes - Koperasi Peduli Buruh Migran Indramayu
|--------------------------------------------------------------------------
*/

// --- 1. ROUTE PUBLIK & AI KONSULTAN ---
Route::post('/auth/login', [AuthController::class, 'login'])->middleware('throttle:login');
Route::post('/auth/social-login', [AuthController::class, 'socialLogin'])->middleware('throttle:login');
Route::get('/auth/social-accounts/public', [AuthController::class, 'getPublicLinkedAccounts']);
Route::get('/auth/social-accounts', [AuthController::class, 'getSocialAccounts']);
Route::post('/auth/social-accounts/link', [AuthController::class, 'linkSocialAccount']);
Route::delete('/auth/social-accounts/{provider}', [AuthController::class, 'unlinkSocialAccount']);
Route::post('/auth/device-helper', [AuthController::class, 'deviceHelper']);
Route::post('/auth/register', [MemberController::class, 'register'])->middleware('throttle:register');
Route::get('/public/cms', [CmsPublicController::class, 'getContent'])->middleware('throttle:public-cms');

// Sahabat AI (Konsultan Finansial & Usaha Mikro - Mendukung Auth Sanctum & Guest Demo)
Route::prefix('ai')->group(function () {
    Route::post('/chat', [AiConsultantController::class, 'chat']);
    Route::post('/analyze-business', [AiConsultantController::class, 'analyzeBusiness']);
});

// --- 2. ROUTE TERAUTENTIKASI (Sanctum) ---
Route::middleware('auth:sanctum')->group(function () {
    // Profil & Autentikasi
    Route::get('/auth/me', [AuthController::class, 'me']);
    Route::put('/auth/profile', [AuthController::class, 'updateProfile']);
    Route::post('/auth/logout', [AuthController::class, 'logout']);
    Route::post('/auth/change-password', [AuthController::class, 'changePassword']);

    // Notifikasi & Siaran Pengumuman
    Route::get('/notifications', [NotificationController::class, 'index']);
    Route::prefix('admin/notifications')->middleware('role:ketua,sekretaris,bendahara,pengawas,admin')->group(function () {
        Route::post('/', [NotificationController::class, 'store']);
        Route::delete('/{id}', [NotificationController::class, 'destroy']);
    });

    // Manajemen CMS (Pengurus: Ketua, Sekretaris, Bendahara, Pengawas)
    Route::prefix('admin/cms')->middleware(['role:ketua,sekretaris,bendahara,pengawas,admin', 'throttle:cms-write'])->group(function () {
        Route::get('/', [CmsPublicController::class, 'getContent']);
        Route::get('/content', [CmsPublicController::class, 'getContent']);
        Route::post('/upload-image', [CmsAdminController::class, 'uploadImage'])->middleware('throttle:upload');
        Route::match(['put', 'post'], '/bulk-update', [CmsAdminController::class, 'bulkUpdate']);
        Route::match(['get', 'put', 'post'], '/branding', [CmsAdminController::class, 'updateBranding']);
        Route::match(['get', 'put', 'post'], '/hero', [CmsAdminController::class, 'updateHero']);
        Route::match(['get', 'put', 'post'], '/about', [CmsAdminController::class, 'updateAbout']);
        Route::match(['get', 'put', 'post'], '/contact', [CmsAdminController::class, 'updateContact']);

        // Layanan
        Route::get('/services', [CmsPublicController::class, 'getContent']);
        Route::post('/services', [CmsAdminController::class, 'storeService']);
        Route::match(['put', 'post'], '/services/{id}', [CmsAdminController::class, 'updateService']);
        Route::delete('/services/{id}', [CmsAdminController::class, 'deleteService']);

        // Butir Misi
        Route::get('/missions', [CmsPublicController::class, 'getContent']);
        Route::post('/missions', [CmsAdminController::class, 'storeMission']);
        Route::match(['put', 'post'], '/missions/{id}', [CmsAdminController::class, 'updateMission']);
        Route::delete('/missions/{id}', [CmsAdminController::class, 'deleteMission']);

        // Galeri
        Route::get('/gallery', [CmsPublicController::class, 'getContent']);
        Route::post('/gallery', [CmsAdminController::class, 'storeGallery']);
        Route::match(['put', 'post'], '/gallery/{id}', [CmsAdminController::class, 'updateGallery']);
        Route::delete('/gallery/{id}', [CmsAdminController::class, 'deleteGallery']);

        // Struktur Pengurus CMS
        Route::get('/officers', [CmsPublicController::class, 'getContent']);
        Route::post('/officers', [CmsAdminController::class, 'storeOfficer']);
        Route::match(['put', 'post'], '/officers/{id}', [CmsAdminController::class, 'updateOfficer']);
        Route::delete('/officers/{id}', [CmsAdminController::class, 'deleteOfficer']);

        // Tanya-Jawab (FAQ)
        Route::get('/faqs', [CmsPublicController::class, 'getContent']);
        Route::post('/faqs', [CmsAdminController::class, 'storeFaq']);
        Route::match(['put', 'post'], '/faqs/{id}', [CmsAdminController::class, 'updateFaq']);
        Route::delete('/faqs/{id}', [CmsAdminController::class, 'deleteFaq']);
        Route::post('/faqs/sync', [CmsAdminController::class, 'syncFaqs']);
    });

    // Manajemen Pengurus (Khusus Ketua / Superadmin)
    Route::prefix('admin/officers')->middleware('role:ketua')->group(function () {
        Route::get('/', [OfficerAdminController::class, 'index']);
        Route::post('/', [OfficerAdminController::class, 'store']);
        Route::put('/{id}', [OfficerAdminController::class, 'update']);
        Route::post('/{id}/reset-password', [OfficerAdminController::class, 'resetPassword']);
    });

    // Manajemen Keanggotaan (Sekretaris, Bendahara, Ketua)
    Route::prefix('members')->group(function () {
        Route::get('/', [MemberController::class, 'index']);
        Route::get('/{id}', [MemberController::class, 'show']);
        Route::patch('/{id}/verify', [MemberController::class, 'verify'])->middleware('role:ketua,sekretaris');
        Route::post('/{id}/simpanan-pokok', [MemberController::class, 'paySimpananPokok'])->middleware('role:ketua,bendahara');
        Route::get('/{id}/savings-summary', [SavingsController::class, 'memberSummary']);
    });

    // Transaksi Simpanan
    Route::prefix('savings')->group(function () {
        Route::get('/', [SavingsController::class, 'index']);
        Route::post('/deposit', [SavingsController::class, 'deposit'])->middleware('throttle:financial'); // Anggota setor simpanan dengan bukti transfer
        Route::post('/', [SavingsController::class, 'store'])->middleware(['role:ketua,bendahara', 'throttle:financial']);
        Route::patch('/{id}/verify', [SavingsController::class, 'verify'])->middleware(['role:ketua,bendahara', 'throttle:financial']); // Bendahara verifikasi setoran
    });

    // Fasilitas Pinjaman & Angsuran
    Route::prefix('loans')->group(function () {
        Route::get('/', [LoanController::class, 'index']);
        Route::get('/{id}', [LoanController::class, 'show']);
        Route::post('/', [LoanController::class, 'apply'])->middleware('throttle:financial');
        Route::patch('/{id}/verify', [LoanController::class, 'verifyBendahara'])->middleware(['role:ketua,bendahara', 'throttle:financial']);
        Route::patch('/{id}/approve', [LoanController::class, 'approveKetua'])->middleware(['role:ketua', 'throttle:financial']);
        Route::patch('/{id}/disburse', [LoanController::class, 'disburse'])->middleware(['role:ketua,bendahara', 'throttle:financial']);
        Route::post('/{id}/payments', [LoanController::class, 'submitPayment'])->middleware('throttle:financial');
    });
    Route::get('/payments', [LoanController::class, 'allPayments']);
    Route::patch('/payments/{id}/verify', [LoanController::class, 'verifyPayment'])->middleware(['role:ketua,bendahara', 'throttle:financial']);

    // Arus Kas & Ikhtisar Keuangan Koperasi
    Route::prefix('cash')->middleware('role:ketua,sekretaris,bendahara,pengawas,admin')->group(function () {
        Route::get('/', [CashTransactionController::class, 'index']);
        Route::post('/', [CashTransactionController::class, 'store']);
    });
    Route::get('/financial-overview', [CashTransactionController::class, 'overview'])->middleware('role:ketua,sekretaris,bendahara,pengawas,admin');

    // Inventaris Aset Kantor
    Route::prefix('inventory')->group(function () {
        Route::get('/', [InventoryController::class, 'index']);
        Route::post('/', [InventoryController::class, 'store'])->middleware('role:ketua,sekretaris,bendahara');
        Route::put('/{id}', [InventoryController::class, 'update'])->middleware('role:ketua,sekretaris,bendahara');
        Route::delete('/{id}', [InventoryController::class, 'destroy'])->middleware('role:ketua,sekretaris,bendahara');
    });

    // Jejak Rekam Audit Trail (Pengurus & Pengawas)
    Route::get('/audit-logs', [AuditLogController::class, 'index'])->middleware('role:ketua,pengawas,sekretaris,bendahara');
});
