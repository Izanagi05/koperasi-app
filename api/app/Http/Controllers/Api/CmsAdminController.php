<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use App\Models\CmsBranding;
use App\Models\CmsHero;
use App\Models\CmsAbout;
use App\Models\CmsAboutMission;
use App\Models\CmsService;
use App\Models\CmsGalleryActivity;
use App\Models\CmsContactInfo;
use App\Models\CmsFaq;
use App\Models\AuditLog;
use App\Models\Officer;
use App\Models\User;
use App\Services\ImageCompressionService;
use App\Http\Controllers\Api\CmsPublicController;

class CmsAdminController extends Controller
{
    /**
     * Bulk Update CMS Sections (Branding, Hero, About, Contact, FAQs)
     * Memungkinkan penyimpanan multi-tab sekaligus dalam 1 transaksi atomik.
     */
    public function bulkUpdate(Request $request)
    {
        $savedSections = [];
        $user = $request->user();

        DB::beginTransaction();
        try {
            // 1. Branding
            if ($request->has('branding')) {
                $bData = $request->input('branding');
                if (!empty($bData['logo_url'])) {
                    $compressedLogo = ImageCompressionService::compressAndSave($bData['logo_url'], 'branding', 600, 600, 85);
                    if ($compressedLogo) {
                        $bData['logo_url'] = $compressedLogo;
                    }
                    $branding = CmsBranding::first() ?: new CmsBranding();
                    $branding->logo_url = $bData['logo_url'];
                    if (isset($bData['site_title'])) $branding->site_title = $bData['site_title'];
                    if (isset($bData['tagline'])) $branding->tagline = $bData['tagline'];
                    $branding->updated_by_user_id = $user->id;
                    $branding->save();
                    $savedSections[] = 'Logo & Navbar';
                }
            }

            // 2. Hero
            if ($request->has('hero')) {
                $hData = $request->input('hero');
                if (!empty($hData['title_line1']) || !empty($hData['image_url'])) {
                    if (!empty($hData['image_url'])) {
                        $compressedHero = ImageCompressionService::compressAndSave($hData['image_url'], 'hero', 1920, 1080, 80);
                        if ($compressedHero) {
                            $hData['image_url'] = $compressedHero;
                        }
                    }
                    $hero = CmsHero::first() ?: new CmsHero();
                    $hero->fill([
                        'badge' => $hData['badge'] ?? 'KOPERASI KONSUMEN BERBADAN HUKUM RESMI',
                        'title_line1' => $hData['title_line1'] ?? '',
                        'title_highlight' => $hData['title_highlight'] ?? '',
                        'title_line2' => $hData['title_line2'] ?? '',
                        'description' => $hData['description'] ?? '',
                        'cta_text' => $hData['cta_text'] ?? 'Pelajari Layanan',
                        'image_url' => $hData['image_url'] ?? '',
                        'member_count_badge' => $hData['member_count_badge'] ?? null,
                        'tagline_badge' => $hData['tagline_badge'] ?? null,
                    ]);
                    $hero->updated_by_user_id = $user->id;
                    $hero->save();
                    $savedSections[] = 'Hero & Banner';
                }
            }

            // 3. About
            if ($request->has('about')) {
                $aData = $request->input('about');
                if (!empty($aData['headline']) || !empty($aData['description'])) {
                    if (!empty($aData['image_url'])) {
                        $compressedAbout = ImageCompressionService::compressAndSave($aData['image_url'], 'about', 1200, 900, 80);
                        if ($compressedAbout) {
                            $aData['image_url'] = $compressedAbout;
                        }
                    }
                    $about = CmsAbout::first() ?: new CmsAbout();
                    $about->fill([
                        'badge' => $aData['badge'] ?? 'TENTANG KOPERASI KAMI',
                        'headline' => $aData['headline'] ?? ($aData['title'] ?? 'Wadah Gotong Royong'),
                        'description' => $aData['description'] ?? '',
                        'image_url' => $aData['image_url'] ?? '',
                        'image_caption' => $aData['image_caption'] ?? 'Dokumentasi Resmi',
                        'legal_number' => $aData['legal_number'] ?? 'AHU-0001234.AH.01.26.TAHUN 2021',
                        'legal_date' => $aData['legal_date'] ?? '12 Januari 2021',
                        'jurisdiction' => $aData['jurisdiction'] ?? 'Kemenkop dan UKM Republik Indonesia',
                        'foundation_principle' => $aData['foundation_principle'] ?? 'Pancasila & UUD 1945',
                        'vision' => $aData['vision'] ?? '',
                    ]);
                    $about->updated_by_user_id = $user->id;
                    $about->save();
                    $savedSections[] = 'Tentang & Legalitas';
                }
            }

            // 4. Contact
            if ($request->has('contact')) {
                $cData = $request->input('contact');
                if (!empty($cData['address']) || !empty($cData['phone']) || !empty($cData['email']) || !empty($cData['map_address']) || !empty($cData['map_title']) || isset($cData['latitude'])) {
                    $contact = CmsContactInfo::first() ?: new CmsContactInfo();
                    $contact->fill([
                        'address' => $cData['address'] ?? '',
                        'phone' => $cData['phone'] ?? '',
                        'whatsapp' => $cData['whatsapp'] ?? ($cData['phone'] ?? ''),
                        'email' => $cData['email'] ?? '',
                        'operating_hours' => $cData['operating_hours'] ?? ($cData['hours'] ?? 'Senin - Jumat: 08.00 - 16.00 WIB'),
                        'google_maps_url' => $cData['google_maps_url'] ?? null,
                        'latitude' => isset($cData['latitude']) ? (float) $cData['latitude'] : null,
                        'longitude' => isset($cData['longitude']) ? (float) $cData['longitude'] : null,
                        'zoom' => isset($cData['zoom']) ? (int) $cData['zoom'] : 16,
                        'map_title' => $cData['map_title'] ?? null,
                        'map_address' => $cData['map_address'] ?? null,
                    ]);
                    $contact->updated_by_user_id = $user->id;
                    $contact->save();
                    $savedSections[] = 'Informasi Kontak';
                }
            }

            // 5. FAQs
            if ($request->has('faqs')) {
                $faqs = $request->input('faqs', []);
                if (is_array($faqs)) {
                    CmsFaq::truncate();
                    foreach ($faqs as $idx => $f) {
                        if (!empty($f['question']) && !empty($f['answer'])) {
                            CmsFaq::create([
                                'question' => $f['question'],
                                'answer' => $f['answer'],
                                'order_index' => $idx + 1,
                                'is_active' => true,
                            ]);
                        }
                    }
                    $savedSections[] = 'FAQ';
                }
            }

            DB::commit();

            CmsPublicController::clearCache();

            if (!empty($savedSections)) {
                AuditLog::create([
                    'user_id' => $user->id,
                    'user_name' => $user->name,
                    'user_role' => $user->role,
                    'action' => 'UPDATE',
                    'module' => 'CMS',
                    'entity_id' => 'bulk',
                    'description' => "Menyimpan perubahan serentak pada menu CMS: " . implode(', ', $savedSections),
                    'ip_address' => $request->ip(),
                    'user_agent' => $request->userAgent(),
                    'created_at' => now(),
                ]);
            }

            return response()->json([
                'success' => true,
                'message' => !empty($savedSections)
                    ? 'Perubahan menu (' . implode(', ', $savedSections) . ') berhasil disimpan dan dipublikasikan.'
                    : 'Tidak ada perubahan yang perlu disimpan.',
                'saved_sections' => $savedSections,
            ]);
        } catch (\Throwable $e) {
            DB::rollBack();
            return response()->json([
                'success' => false,
                'message' => 'Gagal menyimpan konfigurasi CMS: ' . $e->getMessage(),
            ], 422);
        }
    }
    /**
     * Upload & Auto-Compress Gambar CMS (Mendukung Multipart File & Base64 String)
     */
    public function uploadImage(Request $request)
    {
        $hasFile = $request->hasFile('image');
        $hasBase64 = $request->filled('image_base64') || $request->filled('image');

        if (!$hasFile && !$hasBase64) {
            return response()->json([
                'success' => false,
                'message' => 'File gambar atau base64 gambar wajib dilampirkan.',
            ], 422);
        }

        $folder = $request->input('folder', 'cms');
        if (!in_array($folder, ['cms', 'branding', 'hero', 'about', 'gallery', 'officers'])) {
            $folder = 'cms';
        }
        $maxWidth = (int) $request->input('max_width', 1920);
        $quality = (int) $request->input('quality', 80);

        $input = $hasFile ? $request->file('image') : ($request->input('image_base64') ?: $request->input('image'));
        $url = ImageCompressionService::compressAndSave($input, $folder, $maxWidth, 1080, $quality);

        if (!$url) {
            return response()->json([
                'success' => false,
                'message' => 'Gagal memproses dan mengompresi gambar.',
            ], 422);
        }

        return response()->json([
            'success' => true,
            'message' => 'Gambar berhasil diunggah dan dikompresi otomatis.',
            'url' => $url,
            'data' => [
                'url' => $url,
            ],
        ]);
    }

    /**
     * Update Branding (Logo & Site Identity)
     */
    public function updateBranding(Request $request)
    {
        $validated = $request->validate([
            'logo_url' => 'required|string',
            'site_title' => 'nullable|string|max:150',
            'tagline' => 'nullable|string|max:255',
        ]);

        // Auto-compress jika format base64
        $compressedLogo = ImageCompressionService::compressAndSave($validated['logo_url'], 'branding', 600, 600, 85);
        if ($compressedLogo) {
            $validated['logo_url'] = $compressedLogo;
        }

        $user = $request->user();
        $branding = CmsBranding::first() ?: new CmsBranding();
        $branding->logo_url = $validated['logo_url'];
        if (isset($validated['site_title'])) $branding->site_title = $validated['site_title'];
        if (isset($validated['tagline'])) $branding->tagline = $validated['tagline'];
        $branding->updated_by_user_id = $user->id;
        $branding->save();

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'UPDATE',
            'module' => 'CMS',
            'entity_id' => 'branding',
            'description' => "Memperbarui branding & logo navbar koperasi.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json([
            'success' => true,
            'message' => 'Branding berhasil diperbarui.',
            'data' => $branding,
        ]);
    }

    /**
     * Update Hero Section
     */
    public function updateHero(Request $request)
    {
        $validated = $request->validate([
            'badge' => 'required|string|max:100',
            'title_line1' => 'required|string|max:200',
            'title_highlight' => 'required|string|max:200',
            'title_line2' => 'required|string|max:200',
            'description' => 'required|string',
            'cta_text' => 'required|string|max:100',
            'image_url' => 'required|string',
            'member_count_badge' => 'nullable|string|max:100',
            'tagline_badge' => 'nullable|string|max:100',
        ]);

        // Auto-compress gambar banner hero
        $compressedHero = ImageCompressionService::compressAndSave($validated['image_url'], 'hero', 1920, 1080, 80);
        if ($compressedHero) {
            $validated['image_url'] = $compressedHero;
        }

        $user = $request->user();
        $hero = CmsHero::first() ?: new CmsHero();
        $hero->fill($validated);
        $hero->updated_by_user_id = $user->id;
        $hero->save();

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'UPDATE',
            'module' => 'CMS',
            'entity_id' => 'hero',
            'description' => "Memperbarui konten Hero Section & Foto Banner.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json([
            'success' => true,
            'message' => 'Hero section berhasil diperbarui.',
            'data' => $hero,
        ]);
    }

    /**
     * Update Section Tentang
     */
    public function updateAbout(Request $request)
    {
        $validated = $request->validate([
            'badge' => 'nullable|string|max:100',
            'headline' => 'required|string|max:255',
            'description' => 'required|string',
            'image_url' => 'required|string',
            'image_caption' => 'required|string|max:255',
            'legal_number' => 'required|string|max:150',
            'legal_date' => 'required|string|max:100',
            'jurisdiction' => 'required|string|max:150',
            'foundation_principle' => 'required|string|max:150',
            'vision' => 'required|string',
        ]);

        // Auto-compress foto profil tentang
        $compressedAbout = ImageCompressionService::compressAndSave($validated['image_url'], 'about', 1200, 900, 80);
        if ($compressedAbout) {
            $validated['image_url'] = $compressedAbout;
        }

        $user = $request->user();
        $about = CmsAbout::first() ?: new CmsAbout();
        $about->fill($validated);
        $about->updated_by_user_id = $user->id;
        $about->save();

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'UPDATE',
            'module' => 'CMS',
            'entity_id' => 'about',
            'description' => "Memperbarui data Section Tentang (Profil, Legalitas, Foto & Visi).",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json([
            'success' => true,
            'message' => 'Section Tentang berhasil diperbarui.',
            'data' => $about,
        ]);
    }

    /**
     * Update Informasi Kontak
     */
    public function updateContact(Request $request)
    {
        $validated = $request->validate([
            'address' => 'required|string|max:500',
            'phone' => 'required|string|max:50',
            'whatsapp' => 'required|string|max:50',
            'email' => 'required|email|max:100',
            'operating_hours' => 'required|string|max:255',
            'google_maps_url' => 'nullable|string',
            'latitude' => 'nullable|numeric',
            'longitude' => 'nullable|numeric',
            'zoom' => 'nullable|integer',
            'map_title' => 'nullable|string|max:255',
            'map_address' => 'nullable|string',
        ]);

        $user = $request->user();
        $contact = CmsContactInfo::first() ?: new CmsContactInfo();
        $contact->fill($validated);
        $contact->updated_by_user_id = $user->id;
        $contact->save();

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'UPDATE',
            'module' => 'CMS',
            'entity_id' => 'contact',
            'description' => "Memperbarui informasi kontak & operasional kantor.",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json([
            'success' => true,
            'message' => 'Informasi kontak berhasil diperbarui.',
            'data' => $contact,
        ]);
    }

    /**
     * CRUD Layanan
     */
    public function storeService(Request $request)
    {
        $validated = $request->validate([
            'code' => 'required|string|max:50',
            'tag' => 'required|string|max:100',
            'title' => 'required|string|max:200',
            'description' => 'required|string',
            'points' => 'nullable|array',
            'footer_note' => 'required|string',
            'order_index' => 'nullable|integer',
        ]);

        $user = $request->user();
        $service = CmsService::where('code', $validated['code'])->first() ?: new CmsService();
        $isNew = !$service->exists;
        $service->fill($validated);

        if (empty($validated['order_index'])) {
            $codeNum = (int) preg_replace('/\D/', '', $validated['code']);
            if ($codeNum > 0) {
                $service->order_index = $codeNum;
            } else {
                $maxOrder = CmsService::max('order_index') ?: 0;
                $service->order_index = $maxOrder + 1;
            }
        }

        $service->updated_by_user_id = $user->id;
        $service->is_active = true;
        $service->save();

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => $isNew ? 'CREATE' : 'UPDATE',
            'module' => 'CMS',
            'entity_id' => (string) $service->id,
            'description' => ($isNew ? 'Menambahkan' : 'Memperbarui') . " layanan: {$service->title}",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json([
            'success' => true,
            'message' => 'Layanan berhasil disimpan.',
            'data' => $service,
        ]);
    }

    public function updateService(Request $request, $id)
    {
        $numericId = (int) preg_replace('/[^0-9]/', '', (string)$id);
        $service = ($numericId > 0 ? CmsService::find($numericId) : null)
            ?: CmsService::where('code', $request->input('code'))->first()
            ?: new CmsService();

        $validated = $request->validate([
            'code' => 'required|string|max:50|unique:cms_services,code,' . ($service->id ?? 'NULL'),
            'tag' => 'required|string|max:100',
            'title' => 'required|string|max:200',
            'description' => 'required|string',
            'points' => 'nullable|array',
            'footer_note' => 'required|string',
            'order_index' => 'nullable|integer',
        ]);

        $user = $request->user();
        $service->fill($validated);

        if (empty($validated['order_index'])) {
            $codeNum = (int) preg_replace('/\D/', '', $validated['code']);
            if ($codeNum > 0) {
                $service->order_index = $codeNum;
            }
        }

        $service->updated_by_user_id = $user->id;
        $service->is_active = true;
        $service->save();

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'UPDATE',
            'module' => 'CMS',
            'entity_id' => (string) $service->id,
            'description' => "Memperbarui layanan: {$service->title}",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json([
            'success' => true,
            'message' => 'Layanan berhasil diperbarui.',
            'data' => $service,
        ]);
    }

    public function deleteService(Request $request, $id)
    {
        $numericId = (int) preg_replace('/[^0-9]/', '', (string)$id);
        $service = $numericId > 0 ? CmsService::find($numericId) : null;
        if (!$service) {
            $service = CmsService::where('code', (string)$id)->first();
        }

        if (!$service) {
            return response()->json(['success' => true, 'message' => 'Layanan berhasil dihapus.']);
        }

        $title = $service->title;
        $service->delete();

        $user = $request->user();
        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'DELETE',
            'module' => 'CMS',
            'entity_id' => (string) $id,
            'description' => "Menghapus layanan: {$title}",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json(['success' => true, 'message' => 'Layanan berhasil dihapus.']);
    }

    /**
     * CRUD Galeri
     */
    public function storeGallery(Request $request)
    {
        $validated = $request->validate([
            'title' => 'required|string|max:200',
            'category' => 'nullable|string|max:100',
            'date' => 'required|string|max:100',
            'location' => 'nullable|string|max:200',
            'image_url' => 'required|string',
            'description' => 'nullable|string',
            'is_featured' => 'nullable|boolean',
        ]);

        // Auto-compress foto kegiatan
        $compressedGallery = ImageCompressionService::compressAndSave($validated['image_url'], 'gallery', 1600, 1000, 80);
        if ($compressedGallery) {
            $validated['image_url'] = $compressedGallery;
        }

        $user = $request->user();
        $gallery = new CmsGalleryActivity();
        $gallery->fill($validated);
        $gallery->created_by_user_id = $user->id;
        $gallery->save();

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'CREATE',
            'module' => 'CMS',
            'entity_id' => (string) $gallery->id,
            'description' => "Menambahkan foto galeri kegiatan: {$gallery->title}",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json([
            'success' => true,
            'message' => 'Galeri berhasil ditambahkan.',
            'data' => $gallery,
        ]);
    }

    public function updateGallery(Request $request, $id)
    {
        $numericId = (int) preg_replace('/[^0-9]/', '', (string)$id);
        $gallery = $numericId > 0 ? CmsGalleryActivity::find($numericId) : null;
        if (!$gallery) {
            $gallery = new CmsGalleryActivity();
        }

        $validated = $request->validate([
            'title' => 'required|string|max:200',
            'category' => 'nullable|string|max:100',
            'date' => 'required|string|max:100',
            'location' => 'nullable|string|max:200',
            'image_url' => 'required|string',
            'description' => 'nullable|string',
            'is_featured' => 'nullable|boolean',
        ]);

        // Auto-compress foto kegiatan jika diedit
        $compressedGallery = ImageCompressionService::compressAndSave($validated['image_url'], 'gallery', 1600, 1000, 80);
        if ($compressedGallery) {
            $validated['image_url'] = $compressedGallery;
        }

        $user = $request->user();
        $gallery->fill($validated);
        $gallery->save();

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'UPDATE',
            'module' => 'CMS',
            'entity_id' => (string) $gallery->id,
            'description' => "Memperbarui foto galeri kegiatan: {$gallery->title}",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json([
            'success' => true,
            'message' => 'Galeri berhasil diperbarui.',
            'data' => $gallery,
        ]);
    }

    public function deleteGallery(Request $request, $id)
    {
        $numericId = (int) preg_replace('/[^0-9]/', '', (string)$id);
        $gallery = $numericId > 0 ? CmsGalleryActivity::find($numericId) : null;
        if (!$gallery) {
            return response()->json(['success' => true, 'message' => 'Galeri berhasil dihapus.']);
        }

        $title = $gallery->title;
        $gallery->delete();

        $user = $request->user();
        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'DELETE',
            'module' => 'CMS',
            'entity_id' => (string) $id,
            'description' => "Menghapus foto galeri: {$title}",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json(['success' => true, 'message' => 'Galeri berhasil dihapus.']);
    }

    /**
     * CRUD Butir Misi
     */
    public function storeMission(Request $request)
    {
        $about = CmsAbout::first();
        if (!$about) {
            return response()->json(['success' => false, 'message' => 'Data Section Tentang belum dibuat.'], 400);
        }

        $validated = $request->validate([
            'num_label' => 'required|string|max:10',
            'title' => 'required|string|max:200',
            'description' => 'required|string',
            'tag' => 'required|string|max:100',
            'mission_order' => 'nullable|integer',
        ]);

        $mission = new CmsAboutMission();
        $mission->about_id = $about->id;
        $mission->fill($validated);
        $mission->save();

        $user = $request->user();
        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'CREATE',
            'module' => 'CMS',
            'entity_id' => (string) $mission->id,
            'description' => "Menambahkan butir misi baru: {$mission->title}",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json([
            'success' => true,
            'message' => 'Butir misi berhasil ditambahkan.',
            'data' => $mission,
        ]);
    }

    public function updateMission(Request $request, $id)
    {
        $numericId = (int) preg_replace('/[^0-9]/', '', (string)$id);
        $mission = $numericId > 0 ? CmsAboutMission::find($numericId) : null;
        if (!$mission) {
            $about = CmsAbout::first();
            $mission = new CmsAboutMission();
            $mission->about_id = $about ? $about->id : 1;
        }

        $validated = $request->validate([
            'num_label' => 'required|string|max:10',
            'title' => 'required|string|max:200',
            'description' => 'required|string',
            'tag' => 'required|string|max:100',
            'mission_order' => 'nullable|integer',
        ]);

        $mission->fill($validated);
        $mission->save();

        $user = $request->user();
        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'UPDATE',
            'module' => 'CMS',
            'entity_id' => (string) $mission->id,
            'description' => "Memperbarui butir misi: {$mission->title}",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json([
            'success' => true,
            'message' => 'Butir misi berhasil diperbarui.',
            'data' => $mission,
        ]);
    }

    public function deleteMission(Request $request, $id)
    {
        $numericId = (int) preg_replace('/[^0-9]/', '', (string)$id);
        $mission = $numericId > 0 ? CmsAboutMission::find($numericId) : null;
        if (!$mission) {
            return response()->json(['success' => true, 'message' => 'Butir misi berhasil dihapus.']);
        }

        $title = $mission->title;
        $mission->delete();

        $user = $request->user();
        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'DELETE',
            'module' => 'CMS',
            'entity_id' => (string) $id,
            'description' => "Menghapus butir misi: {$title}",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json(['success' => true, 'message' => 'Butir misi berhasil dihapus.']);
    }

    /**
     * CRUD Struktur Pengurus CMS
     */
    public function storeOfficer(Request $request)
    {
        $validated = $request->validate([
            'fullName' => 'required|string|max:255',
            'positionTitle' => 'required|string|max:100',
            'role' => 'required|string|in:ketua,sekretaris,bendahara,pengawas,pengurus',
            'roleTag' => 'nullable|string|max:100',
            'avatarUrl' => 'nullable|string',
            'duty' => 'nullable|string',
            'skNumber' => 'nullable|string|max:100',
            'termStartYear' => 'nullable|integer|min:2000|max:2100',
            'termEndYear' => 'nullable|integer|min:2000|max:2100',
            'badgeColor' => 'nullable|string|max:100',
            'displayOrder' => 'nullable|integer',
        ]);

        // Auto-compress avatar foto pengurus
        if (!empty($validated['avatarUrl'])) {
            $compressedAvatar = ImageCompressionService::compressAndSave($validated['avatarUrl'], 'officers', 600, 600, 85);
            if ($compressedAvatar) {
                $validated['avatarUrl'] = $compressedAvatar;
            }
        }

        $user = $request->user();

        $officerUser = new User();
        $cleanUsername = 'pengurus_' . strtolower(preg_replace('/[^a-zA-Z0-9]/', '', $validated['fullName'])) . '_' . rand(100, 999);
        $cleanEmail = $cleanUsername . '@koperasi.local';
        $officerUser->name = $validated['fullName'];
        $officerUser->username = substr($cleanUsername, 0, 50);
        $officerUser->email = substr($cleanEmail, 0, 100);
        $officerUser->phone = '08' . rand(100000000, 999999999);
        $officerUser->role = in_array($validated['role'], ['ketua', 'sekretaris', 'bendahara', 'pengawas']) ? $validated['role'] : 'pengurus';
        $officerUser->password = \Illuminate\Support\Facades\Hash::make('Pengurus' . rand(1000, 9999));
        $officerUser->save();

        $officer = new Officer();
        $officer->user_id = $officerUser->id;
        $officer->position_title = $validated['positionTitle'];
        $officer->role = $validated['role'];
        $officer->role_tag = $validated['roleTag'] ?? 'Pengurus Operasional';
        $officer->duty = $validated['duty'] ?? '';
        $officer->sk_number = $validated['skNumber'] ?? ('SK-' . rand(10, 99) . '/KOP-PMI/V/2023');
        $officer->term_start_year = $validated['termStartYear'] ?? 2023;
        $officer->term_end_year = $validated['termEndYear'] ?? 2028;
        $officer->badge_color = $validated['badgeColor'] ?? 'bg-emerald-50 text-emerald-800 border-emerald-300';
        $officer->avatar_url = $validated['avatarUrl'] ?? null;
        $officer->display_order = $validated['displayOrder'] ?? ((Officer::max('display_order') ?? 0) + 1);
        $officer->is_public_displayed = true;
        $officer->status = 'ACTIVE';
        $officer->appointed_by_user_id = $user->id;
        $officer->appointed_at = now();
        $officer->save();

        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'CREATE',
            'module' => 'CMS',
            'entity_id' => (string) $officer->id,
            'description' => "Menambahkan pengurus ke struktur organisasi: {$validated['fullName']}",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json([
            'success' => true,
            'message' => 'Pengurus berhasil ditambahkan ke struktur CMS.',
            'data' => [
                'id' => (string) $officer->id,
                'fullName' => $officerUser->name,
                'positionTitle' => $officer->position_title,
                'role' => $officer->role,
                'roleTag' => $officer->role_tag,
                'avatarUrl' => $officer->avatar_url,
                'duty' => $officer->duty,
                'skNumber' => $officer->sk_number,
                'termStartYear' => $officer->term_start_year,
                'termEndYear' => $officer->term_end_year,
                'badgeColor' => $officer->badge_color,
                'displayOrder' => $officer->display_order,
            ],
        ]);
    }

    public function updateOfficer(Request $request, $id)
    {
        $numericId = (int) preg_replace('/[^0-9]/', '', (string)$id);
        $officer = $numericId > 0 ? Officer::with('user')->find($numericId) : null;
        if (!$officer) {
            return response()->json(['success' => false, 'message' => 'Pengurus tidak ditemukan.'], 404);
        }

        $validated = $request->validate([
            'fullName' => 'nullable|string|max:255',
            'positionTitle' => 'nullable|string|max:100',
            'role' => 'nullable|string|in:ketua,sekretaris,bendahara,pengawas,pengurus',
            'roleTag' => 'nullable|string|max:100',
            'avatarUrl' => 'nullable|string',
            'duty' => 'nullable|string',
            'skNumber' => 'nullable|string|max:100',
            'termStartYear' => 'nullable|integer|min:2000|max:2100',
            'termEndYear' => 'nullable|integer|min:2000|max:2100',
            'badgeColor' => 'nullable|string|max:100',
            'displayOrder' => 'nullable|integer',
        ]);

        // Auto-compress avatar foto pengurus jika diperbarui
        if (!empty($validated['avatarUrl'])) {
            $compressedAvatar = ImageCompressionService::compressAndSave($validated['avatarUrl'], 'officers', 600, 600, 85);
            if ($compressedAvatar) {
                $validated['avatarUrl'] = $compressedAvatar;
            }
        }

        if (isset($validated['fullName']) && $officer->user) {
            $officer->user->name = $validated['fullName'];
            $officer->user->save();
        }

        if (isset($validated['positionTitle'])) $officer->position_title = $validated['positionTitle'];
        if (isset($validated['role'])) $officer->role = $validated['role'];
        if (isset($validated['roleTag'])) $officer->role_tag = $validated['roleTag'];
        if (isset($validated['duty'])) $officer->duty = $validated['duty'];
        if (isset($validated['skNumber'])) $officer->sk_number = $validated['skNumber'];
        if (isset($validated['termStartYear'])) $officer->term_start_year = $validated['termStartYear'];
        if (isset($validated['termEndYear'])) $officer->term_end_year = $validated['termEndYear'];
        if (isset($validated['badgeColor'])) $officer->badge_color = $validated['badgeColor'];
        if (isset($validated['avatarUrl'])) $officer->avatar_url = $validated['avatarUrl'];
        if (isset($validated['displayOrder'])) $officer->display_order = $validated['displayOrder'];
        $officer->save();

        $user = $request->user();
        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'UPDATE',
            'module' => 'CMS',
            'entity_id' => (string) $officer->id,
            'description' => "Memperbarui profil pengurus: " . ($officer->user ? $officer->user->name : $officer->position_title),
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json([
            'success' => true,
            'message' => 'Data pengurus berhasil diperbarui.',
            'data' => [
                'id' => (string) $officer->id,
                'fullName' => $officer->user ? $officer->user->name : ($validated['fullName'] ?? ''),
                'positionTitle' => $officer->position_title,
                'role' => $officer->role,
                'roleTag' => $officer->role_tag,
                'avatarUrl' => $officer->avatar_url,
                'duty' => $officer->duty,
                'skNumber' => $officer->sk_number,
                'termStartYear' => $officer->term_start_year,
                'termEndYear' => $officer->term_end_year,
                'badgeColor' => $officer->badge_color,
                'displayOrder' => $officer->display_order,
            ],
        ]);
    }

    public function deleteOfficer(Request $request, $id)
    {
        $numericId = (int) preg_replace('/[^0-9]/', '', (string)$id);
        $officer = $numericId > 0 ? Officer::with('user')->find($numericId) : null;
        if (!$officer) {
            return response()->json(['success' => true, 'message' => 'Pengurus berhasil dihapus dari struktur CMS.']);
        }

        $name = $officer->user ? $officer->user->name : $officer->position_title;
        $officer->delete();

        $user = $request->user();
        AuditLog::create([
            'user_id' => $user->id,
            'user_name' => $user->name,
            'user_role' => $user->role,
            'action' => 'DELETE',
            'module' => 'CMS',
            'entity_id' => (string) $id,
            'description' => "Menghapus pengurus dari struktur organisasi: {$name}",
            'ip_address' => $request->ip(),
            'user_agent' => $request->userAgent(),
            'created_at' => now(),
        ]);

        CmsPublicController::clearCache();

        return response()->json(['success' => true, 'message' => 'Pengurus berhasil dihapus dari struktur CMS.']);
    }

    /**
     * CRUD Tanya-Jawab (FAQ)
     */
    public function storeFaq(Request $request)
    {
        $validated = $request->validate([
            'question' => 'required|string',
            'answer' => 'required|string',
            'order_index' => 'nullable|integer',
        ]);

        $faq = new CmsFaq();
        $faq->fill($validated);
        $faq->is_active = true;
        $faq->save();

        CmsPublicController::clearCache();

        return response()->json(['success' => true, 'message' => 'Tanya-jawab berhasil ditambahkan.', 'data' => $faq]);
    }

    public function updateFaq(Request $request, $id)
    {
        $numericId = (int) preg_replace('/[^0-9]/', '', (string)$id);
        $faq = $numericId > 0 ? CmsFaq::find($numericId) : null;
        if (!$faq) {
            $faq = new CmsFaq();
        }

        $validated = $request->validate([
            'question' => 'required|string',
            'answer' => 'required|string',
            'order_index' => 'nullable|integer',
        ]);

        $faq->fill($validated);
        $faq->is_active = true;
        $faq->save();

        CmsPublicController::clearCache();

        return response()->json(['success' => true, 'message' => 'Tanya-jawab berhasil diperbarui.', 'data' => $faq]);
    }

    public function deleteFaq(Request $request, $id)
    {
        $numericId = (int) preg_replace('/[^0-9]/', '', (string)$id);
        $faq = $numericId > 0 ? CmsFaq::find($numericId) : null;
        if ($faq) {
            $faq->delete();
        }

        CmsPublicController::clearCache();

        return response()->json(['success' => true, 'message' => 'Tanya-jawab berhasil dihapus.']);
    }

    public function syncFaqs(Request $request)
    {
        $faqs = $request->input('faqs', []);
        if (is_array($faqs)) {
            CmsFaq::truncate();
            foreach ($faqs as $idx => $f) {
                if (!empty($f['question']) && !empty($f['answer'])) {
                    CmsFaq::create([
                        'question' => $f['question'],
                        'answer' => $f['answer'],
                        'order_index' => $idx + 1,
                        'is_active' => true,
                    ]);
                }
            }
        }

        CmsPublicController::clearCache();

        return response()->json([
            'success' => true,
            'message' => 'Daftar tanya-jawab berhasil disinkronkan.',
            'data' => CmsFaq::where('is_active', true)->orderBy('order_index', 'asc')->get()
        ]);
    }
}
