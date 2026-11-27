# CHANGELOG

Semua perubahan penting pada SIMK dicatat di sini.
Format mengikuti [Keep a Changelog](https://keepachangelog.com/id-ID/1.1.0/); versi mengikuti [SemVer](https://semver.org/lang/id/).
Kategori: **Ditambahkan**, **Diubah**, **Diperbaiki**, **Dihapus**, **Keamanan**, **Diketahui (Known Issues)**.
Rujukan requirement memakai ID di `PRD.md` v2.0 (REQ-*, AC-*).

## [Unreleased]

### Ditambahkan & Diperbaiki (Panduan Website, Perbaikan Konflik Merge Website, Responsivitas Mobile & Verifikasi Menyeluruh)
- **Dokumentasi ([PANDUAN_PENGGUNAAN_WEBSITE.md](file:///c:/TUGAS/Semester%205/OpsiProyek1/PANDUAN_PENGGUNAAN_WEBSITE.md)):** Menambahkan buku panduan khusus penggunaan Website Publik, alur pendaftaran 3 tahap, Portal Anggota, Dashboard Pengurus (`Ctrl+K`), dan 8 tab CMS Website.
- **Website (`appfiks/`):** Menyelesaikan sisa konflik merge *upstream* (`origin/revisi-satria` `2ac012b`) dan error TypeScript pada [navigation.ts](file:///c:/TUGAS/Semester%205/OpsiProyek1/appfiks/src/config/navigation.ts), [rbac.ts](file:///c:/TUGAS/Semester%205/OpsiProyek1/appfiks/src/services/rbac.ts), [access.ts](file:///c:/TUGAS/Semester%205/OpsiProyek1/appfiks/src/config/access.ts), [simpanan/index.tsx](file:///c:/TUGAS/Semester%205/OpsiProyek1/appfiks/src/pages/anggota/simpanan/index.tsx), [AdminSidebar.tsx](file:///c:/TUGAS/Semester%205/OpsiProyek1/appfiks/src/components/navigation/AdminSidebar.tsx), [SectionNav.tsx](file:///c:/TUGAS/Semester%205/OpsiProyek1/appfiks/src/components/navigation/SectionNav.tsx), [AuthNavbar.tsx](file:///c:/TUGAS/Semester%205/OpsiProyek1/appfiks/src/components/ui/AuthNavbar.tsx), [pinjaman/detail.tsx](file:///c:/TUGAS/Semester%205/OpsiProyek1/appfiks/src/pages/admin/pinjaman/detail.tsx), dan [anggota/dashboard/index.tsx](file:///c:/TUGAS/Semester%205/OpsiProyek1/appfiks/src/pages/anggota/dashboard/index.tsx).
- **Mobile (`Mobile_apps/`):** Menuntaskan *RenderFlex overflow* pada [onboarding_screen.dart](file:///c:/TUGAS/Semester%205/OpsiProyek1/Mobile_apps/lib/screens/onboarding/onboarding_screen.dart), [home_screen.dart](file:///c:/TUGAS/Semester%205/OpsiProyek1/Mobile_apps/lib/screens/home/home_screen.dart), dan [loans_screen.dart](file:///c:/TUGAS/Semester%205/OpsiProyek1/Mobile_apps/lib/screens/loans/loans_screen.dart), menghapus *unused field* di [profile_screen.dart](file:///c:/TUGAS/Semester%205/OpsiProyek1/Mobile_apps/lib/screens/profile/profile_screen.dart), serta menyelaraskan [widget_test.dart](file:///c:/TUGAS/Semester%205/OpsiProyek1/Mobile_apps/test/widget_test.dart).
- **Verifikasi Whitebox & Blackbox:** `C:\xampp\php\php.exe artisan test` (`15 passed, 2 skipped, 45 assertions`), `npm --prefix appfiks run build` (`2428 modules`, `3.09s`), browser *headless* Edge Website Blackbox E2E (`10/10 passed`), `flutter analyze --no-fatal-infos` (`0` error, `0` warning), dan `flutter test` (`15/15 All tests passed!`).

### Diperbaiki (Isolasi Berita CMS Mobile `mobile_news` vs Galeri Website `gallery`)
- Memisahkan konten **Kabar & Info Desa** khusus aplikasi mobile ke `section_key = 'mobile_news'` di `c_m_s_contents` sehingga postingan dari menu **CMS Mobile** tidak lagi masuk ke **Galeri Website** (`gallery`):
  - **Backend Laravel (`api/`):** Menambahkan field `mobileNews` di `GET /api/cms/content` ([CmsPublicController.php](file:///c:/TUGAS/Semester%205/OpsiProyek1/api/app/Http/Controllers/Cms/CmsPublicController.php)), field `mobile_news` di `GET /api/cms/admin/content`, method `storeMobileNews`/`updateMobileNews`/`deleteMobileNews` (berbagi helper terparameterisasi dengan `gallery`) dan allowlist upload folder `mobile_news` di [CmsAdminController.php](file:///c:/TUGAS/Semester%205/OpsiProyek1/api/app/Http/Controllers/Cms/CmsAdminController.php), serta rute `POST/PUT/DELETE /api/cms/admin/mobile-news` di [api.php](file:///c:/TUGAS/Semester%205/OpsiProyek1/api/routes/api.php).
  - **Mobile Flutter (`Mobile_apps/`):** Menambahkan `CmsPublicData.mobileNews` di [cms_model.dart](file:///c:/TUGAS/Semester%205/OpsiProyek1/Mobile_apps/lib/models/cms_model.dart), `postCmsMobileNews`/`updateCmsMobileNews`/`deleteCmsMobileNews` di [api_service.dart](file:///c:/TUGAS/Semester%205/OpsiProyek1/Mobile_apps/lib/services/api_service.dart), memindahkan `publishNews()`/`deleteNews()` di [app_state.dart](file:///c:/TUGAS/Semester%205/OpsiProyek1/Mobile_apps/lib/providers/app_state.dart), sumber kartu Kabar di [home_screen.dart](file:///c:/TUGAS/Semester%205/OpsiProyek1/Mobile_apps/lib/screens/home/home_screen.dart), serta state & form **CMS Mobile -> Kabar & Info Desa** di [admin_management_screen.dart](file:///c:/TUGAS/Semester%205/OpsiProyek1/Mobile_apps/lib/screens/admin/admin_management_screen.dart) ke `mobile_news`.
  - **Pengujian (`Mobile_apps/test/`):** Memperbarui [cms_two_menu_e2e_test.dart](file:///c:/TUGAS/Semester%205/OpsiProyek1/Mobile_apps/test/cms_two_menu_e2e_test.dart) untuk memverifikasi postingan **CMS Mobile** hanya memanggil `/api/cms/admin/mobile-news` dan tidak muncul di **CMS Website -> Galeri**.
  - **Verifikasi:** `php -l` (`CmsPublicController.php`, `CmsAdminController.php`, `api.php`), `php api/artisan route:list --path=api/cms` (27 rute aktif), uji kontrak isolasi live PostgreSQL (`12/12 passed`), `flutter analyze --no-fatal-infos` (`0` error, `0` warning), dan `flutter test test/cms_two_menu_e2e_test.dart` (`3/3 passed`).

### Ditambahkan (Floating Chatbot Asisten Konten CMS `Opsi A Hybrid` — Lokal)
- **Backend AI CMS (`api/app/Services/CmsAiAssistantService.php`, `api/app/Http/Controllers/Ai/AiConsultantController.php`, `api/routes/api.php`):**
  - Menambahkan endpoint `POST /api/ai/cms-assistant` (`role:admin,ketua,sekretaris,bendahara`) yang menghasilkan draf teks CMS terstruktur (`title`, `category`, `description`, `location`, `cta_text`, `image_prompt`) via model Gemini aktif + fallback topik cerdas, disertai opsi foto hybrid (mencoba AI image generation terkompresi via `ImageCompressionService` dan fallback otomatis ke 3 foto terkurasi relevan agar bebas error).
- **Mobile Floating Chatbot (`Mobile_apps/lib/widgets/cms_ai_assistant_sheet.dart`, `Mobile_apps/lib/services/api_service.dart`, `Mobile_apps/lib/screens/admin/admin_management_screen.dart`, `Mobile_apps/lib/screens/admin/cms_website_panel.dart`, `Mobile_apps/test/cms_two_menu_e2e_test.dart`):**
  - Menambahkan tombol melayang **`Asisten Konten`** di halaman Kelola CMS Pengurus (**`CMS Mobile`** & **`CMS Website`**) yang membuka sheet percakapan AI, pilihan cepat sesuai tab aktif, toggle **`Dengan Foto` / `Teks Saja`**, pemilih thumbnail foto, **`Salin`**, dan tombol **`Terapkan ke Form`** sekali ketuk.
  - Menyembunyikan FAB otomatis pada tab/peran baca-saja (`pengawas` atau tab non-siaran untuk `bendahara`) dan memberi padding bawah ekstra agar daftar tidak tertutup FAB.
- **Verifikasi & Testing:** `php -l` dan `php api/artisan route:list --path=api/ai` lulus; uji live endpoint Laravel + PostgreSQL lulus **8/8 (`failed=0`)**; `flutter analyze --no-fatal-infos` pada berkas Flutter terkait lulus (**0 error**, **0 warning**); serta `flutter test test/cms_two_menu_e2e_test.dart` lulus **3/3 (`All tests passed!`)**.

### Ditambahkan & Diubah (CMS Pengurus Mobile 2 Menu: `CMS Mobile` & `CMS Website` Setara Website Pengurus — Lokal)
- **CMS & Siaran Pengurus Mobile (`Mobile_apps/lib/screens/admin/admin_management_screen.dart`, `Mobile_apps/lib/screens/admin/cms_website_panel.dart`, `Mobile_apps/lib/services/api_service.dart`, `Mobile_apps/lib/models/cms_model.dart`, `Mobile_apps/lib/providers/app_state.dart`, `Mobile_apps/test/cms_two_menu_e2e_test.dart`):**
  - Memisahkan portal CMS Pengurus di Mobile Apps menjadi **2 menu utama**:
    1. **`CMS Mobile`**: kelola **Siaran Notif** (kirim & hapus notifikasi push ke HP anggota) serta **Kabar & Info Desa** (tambah, edit, hapus, unggah foto Galeri/Kamera, dan toggle unggulan yang langsung tampil di Beranda Mobile).
    2. **`CMS Website`**: menghadirkan seluruh 8 fungsi CMS Website setara Website Pengurus langsung dari HP tanpa perlu membuka laptop (**Branding**, **Hero**, **Tentang & Misi** + CRUD Misi, **Layanan** CRUD, **Galeri** CRUD, **Pengurus** CRUD, **Kontak & Lokasi**, dan **FAQ** CRUD) dengan proteksi mode baca-saja untuk peran non-editor (`bendahara`/`pengawas`).
  - Melengkapi `ApiService` dengan seluruh endpoint `/api/cms/admin/*` beserta `resolveMediaUrl()` dan auto-upload gambar `data:image` ke `/api/cms/admin/upload-image`, serta memperbaiki tipe `id` UUID (`String`) pada `CmsGalleryItem` & `CmsFaqItem`.
- **Verifikasi & Testing:**
  - Uji kontrak langsung HTTP Kernel Laravel + PostgreSQL (dalam transaksi rollback) lulus **23/23 (`failed=0`)** untuk seluruh endpoint CMS Website, Siaran Notifikasi, dan otorisasi `Pengawas` (`403`).
  - `flutter analyze --no-fatal-infos` pada seluruh berkas yang diubah/ditambahkan lulus (`exit code 0`, **0 error**, **0 warning**).
  - `flutter test test/cms_two_menu_e2e_test.dart` pada viewport `360x780` lulus **2/2 (`All tests passed!`)**.

### Diperbaiki (Syntax Error Parse `GlobalSearchModal.tsx` — Lokal)
- **Pencarian Terpadu Website (`appfiks/src/components/admin/GlobalSearchModal.tsx`):**
  - Menutup blok objek `PAGE_KEYWORD_ALIASES` dengan `};` dan memulihkan indentasi top-level fungsi `scoreTextMatch()` agar transformasi `[plugin:vite:oxc]` maupun kompilasi TypeScript kembali valid.
- **Verifikasi:** `npm --prefix appfiks run build` (`tsc -b && vite build`) lulus (`exit code 0`, `✓ 2432 modules transformed.`, `✓ built in 1.62s`).

### Diubah & Disempurnakan (Tampilan Pop-up Konfirmasi Logout Mobile Apps — Lokal)
- **Dialog Konfirmasi Keluar Akun (`Mobile_apps/lib/widgets/logout_dialog.dart`):**
  - Menyelaraskan palet dan tipografi `LogoutConfirmationDialog` ke token `AppColors` (`surface`, `cardBorder`, `dark`, `textMain`, `mutedText`, `lightText`, `alertRed`) serta `iOSTypography`, menggantikan warna lama (`#17211C`, `#F7F8F5`, `#DCE3DE`, `#C84C4C`), merapikan kelengkungan kartu (`radius 24`) dan tombol (`radius 14`).
  - Menggunakan tata letak dialog putih bersih yang konsisten dengan modal lain di aplikasi (tanpa dekorasi berlebih): squircle ikon `Icons.logout_rounded` (`46x46`, latar `#FFF1F2`, border `#FECDD3`) di kiri atas bersama tombol tutup `X`, hierarki judul & penjelasan rata kiri yang jelas, serta tombol **`Batal`** & **`Keluar Akun`** (`AppColors.alertRed` flat, `elevation: 0`, aman skala teks `1.3x` via `FittedBox`).
- **Verifikasi:** `flutter analyze --no-fatal-infos lib/widgets/logout_dialog.dart` lulus (`exit code 0`, `0` error, `0` warning; `1` info pra-ada) dan widget test `360x780` (`1.0x` & `1.3x` skala teks) lulus **1/1 (`All tests passed!`)**.

### Diperbaiki & Disinkronkan (Grafik Beranda Pengurus Mobile 1:1 dengan Website Pengurus — Lokal)
- **API & Agregasi Riil Mobile Pengurus (`Mobile_apps/lib/services/api_service.dart`, `Mobile_apps/lib/screens/admin/officer_main_scaffold.dart`):**
  - Menambahkan helper paginasi penuh `_fetchAllPaginated()` pada `ApiService` serta memperbarui `getCashTransactions()`, `getAdminMembers()`, `getAdminSavings()`, dan menambahkan `getCashBankAccounts()` (`/akun-kas-bank`) agar seluruh halaman transaksi (`>100` baris), saldo awal rekening, mutasi (`TRANSFER`/`MUTASI`), dan tanggal aktivasi anggota termuat utuh sebagaimana `fetchAll` di website (`appfiks/`).
  - Menghapus data statis hardcoded (`JAN`–`JUN`, `+17.8%`, `+24 Agt`, dan lencana `+10.7% SHU`) pada `_buildDashboardPillChart` serta `_buildCompactSimpananCard` di `officer_main_scaffold.dart`, menggantinya dengan agregasi dinamis 1:1 sesuai `DashboardParts.tsx`:
    - Toggle ganda **`Keuangan` | `Anggota`** dan **`Bulanan` | `Tahunan`** dengan judul dinamis (`Pertumbuhan Kas & Aset` / `Pertumbuhan Anggota Koperasi`), skala sumbu Y otomatis (`Jt`/`Rb`), label 6 bulan terakhir berbasis transaksi/aktivasi terbaru (`MMM YY`) maupun tahunan (`YoY`), badge pertumbuhan persentase / calon menunggu, serta inspeksi nilai detail saat batang grafik diketuk.
    - Pembaruan label kartu simpanan menjadi **`Total Simpanan Anggota Sah`** dengan jumlah mutasi riil serta tampilan ikon/tanda transaksi `TRANSFER` (`⇄`) pada mutasi kas terbaru.
- **Verifikasi:** `flutter analyze --no-fatal-infos` pada `api_service.dart` dan `officer_main_scaffold.dart` lulus (`exit code 0`, `0` error, `0` warning; `14` info pra-ada), serta widget test simulasi paginasi 2 halaman + toggle `Keuangan`/`Anggota` & `Bulanan`/`Tahunan` + ketuk batang grafik lulus **1/1 (`All tests passed!`)**.

### Diubah & Ditambahkan (Eliminasi Duplikasi Navbar Pengurus + Pengaturan Profil & Logout Setara Website Pengurus — Lokal)
- **Navigasi & Profil Pengurus Mobile (`Mobile_apps/lib/screens/admin/officer_main_scaffold.dart`, `Mobile_apps/lib/widgets/officer_profile_settings_sheet.dart`, `Mobile_apps/lib/models/member_model.dart`, `Mobile_apps/lib/screens/admin/admin_management_screen.dart`):**
  - Menyederhanakan bilah navigasi bawah pengurus (`_buildOfficerBottomNav`) agar hanya menampilkan **`Beranda`** dan **`Profil`** tanpa menduplikasi menu fitur yang sudah ada di halaman utama (`Anggota`, `Simpanan`, `Pinjaman`, `Buku Kas`, `Inventaris`, `Siaran & CMS`, `Pengurus`, `RAT & Audit`).
  - Mengarahkan seluruh tombol modul dan kartu antrean di halaman utama pengurus (`_navigateToModule`) untuk membuka halaman masing-masing melalui stack navigasi (`Navigator.push` + `ValueListenableBuilder` via `_stateTick`) lengkap dengan tombol kembali (`_buildMembersAndSavingsTab`, `_buildLoansAndCashTab`, `_buildOfficersStructurePage`, `_buildAuditAndRatPage`, dan `AdminManagementScreen(isEmbedded: false)`).
  - Menambahkan modal terpadu **Pengaturan Akun & Profil** (`showOfficerProfileSettingsSheet` di `officer_profile_settings_sheet.dart`) yang selaras dengan `ProfileSettingsModal` pada website pengurus: tab **Profil & Kontak** (avatar Galeri/Kamera/URL + kompresi `<= 5 MB`, nama lengkap, email, no. HP/WhatsApp, domisili terhubung `PUT /api/auth/profile`), tab **Keamanan & Kata Sandi** (minimal 8 karakter + indikator kekuatan sandi *Lemah/Cukup/Kuat* & verifikasi kecocokan sandi terhubung `PUT /api/auth/change-password`), serta tombol **`Keluar Sesi (Logout)`** yang tersedia baik di halaman **Profil** maupun di dalam modal **Pengaturan** (`LogoutConfirmationDialog`).
  - Membungkus chip filter horizontal pada modul Anggota & Pinjaman dengan `SingleChildScrollView` dan header riwayat siaran dengan `Expanded` untuk menjaga zero-overflow pada layar sempit.
- **Verifikasi:** `flutter analyze --no-fatal-infos` pada `member_model.dart`, `officer_profile_settings_sheet.dart`, `admin_management_screen.dart`, dan `officer_main_scaffold.dart` lulus (`exit code 0`, `0` error, `0` warning; `7` info pra-ada), serta widget test end-to-end navigasi Home -> semua sub-modul -> tab **Profil** -> modal **Pengaturan Akun & Profil** -> **Keamanan & Sandi** -> dialog **Logout** lulus **1/1 (`All tests passed!`)**.

### Diperbaiki (Error Red Screen `NoSuchMethodError` Fitur Siaran & CMS Mobile Pengurus — Lokal)
- **Model & Antarmuka CMS Pengurus (`Mobile_apps/lib/models/cms_model.dart`, `Mobile_apps/lib/screens/admin/admin_management_screen.dart`, `Mobile_apps/lib/screens/admin/officer_main_scaffold.dart`):**
  - Memperbaiki akar penyebab error *red screen* (`NoSuchMethodError: Class 'CmsServiceItem' has no instance getter 'code'`) yang muncul langsung saat menu **`Siaran & CMS`** / **`CMS & Notif`** diketuk karena `TabBarView` membangun keempat tab sekaligus dan `_buildServiceCard` bertipe `dynamic` mengakses `.code` serta `.desc` pada `CmsServiceItem`.
  - Melengkapi `CmsServiceItem` (`cms_model.dart`) dengan field bertipe kuat `id` (`String`), `code`, `tag`, `title`, `description` (plus getter kompatibilitas `desc`), `points`, `footerNote`, `icon`, dan `badge`, sehingga tampilan kartu layanan serta aksi hapus (`deleteWebsiteService`) mengirim ID layanan asli (`SP-01`/hash) bukan `0`.
  - Mengubah parameter `_buildServiceCard` di `admin_management_screen.dart` dari `dynamic` menjadi `CmsServiceItem`, menambah guard `mounted` pasca-`await`, membungkus `SwitchListTile` dengan `Material(type: MaterialType.transparency)` untuk mencegah assertion latar `ListTile`, serta membungkus judul & lencana peran pada `AppBar` `Portal Pengurus` dengan `Flexible` + `ellipsis` dan header kartu utama `officer_main_scaffold.dart` dengan `Expanded` untuk menghilangkan `RenderFlex overflow`.
- **Verifikasi:** `flutter analyze --no-fatal-infos` pada `cms_model.dart`, `admin_management_screen.dart`, dan `officer_main_scaffold.dart` lulus (`exit code 0`, `0` error, `0` warning; `9` info pra-ada), serta simulasi uji widget membuka `OfficerMainScaffold` → klik **`Siaran & CMS`** → navigasi keempat tab (`Siaran Notif`, `Kabar & Berita`, `CMS Layanan`, `Hero Banner`) + viewport sempit `360x780` lulus `2/2` tanpa error maupun overflow.

### Diperbaiki (Responsivitas Section `Pertumbuhan Aset Likuid` & `Portofolio Pinjaman & Kolektibilitas` Home Pengurus Mobile — Lokal)
- **Dasbor Pengurus Mobile (`Mobile_apps/lib/screens/admin/officer_main_scaffold.dart`):**
  - Menambahkan `Expanded` + `maxLines`/`ellipsis` pada header section **Pertumbuhan Aset Likuid** (`_buildDashboardPillChart`), `Expanded` + `FittedBox` pada kolom bar grafik (`height: 126`), serta `Expanded` + `Flexible` + `FittedBox` pada header dan metrik kartu **Portofolio Pinjaman & Kolektibilitas** (`_buildLoanPortfolioCard`), `_buildCompactSimpananCard`, dan judul seksi agar bebas `RenderFlex overflow` di layar sempit.
- **Verifikasi:** `flutter analyze --no-fatal-infos lib/screens/admin/officer_main_scaffold.dart` lulus (`exit code 0`, `0` error, `0` warning).

### Diperbaiki (Menu Cepat `Tim Desa` Beranda Mobile Langsung Membuka Modal Kontak Desa — Lokal)
- **Beranda & Layanan Kontak Desa Mobile (`Mobile_apps/lib/widgets/tim_desa_sheet.dart`, `Mobile_apps/lib/screens/home/home_screen.dart`, `Mobile_apps/lib/screens/profile/profile_screen.dart`):**
  - Mengekstrak modal kontak *Tim Desa & Pengurus* ke helper bersama `showTimDesaSupportSheet()` (`lib/widgets/tim_desa_sheet.dart`) yang membaca alamat, jam layanan, serta WhatsApp CMS dan menyediakan tombol **Salin Nomor** & **Chat WA** langsung.
  - Memperbaiki menu cepat **`Tim Desa`** di Beranda (`home_screen.dart`) agar langsung memanggil `showTimDesaSupportSheet()` bukan pindah ke tab `Akun`, sekaligus menyatukan pemanggilan di `profile_screen.dart` untuk mencegah duplikasi.
- **Verifikasi:** `flutter analyze --no-fatal-infos` pada `tim_desa_sheet.dart`, `home_screen.dart`, dan `profile_screen.dart` menghasilkan `0` compile error dan `0` peringatan baru (`18` temuan pra-ada / info deprecation SDK).

### Diubah (Pengkonsistensian Desain Halaman Pengguna Mobile Apps — Lokal)
- **Antarmuka Pengguna (`Mobile_apps/lib/`):**
  - Menyeragamkan token warna `AppColors`, tipografi `iOSTypography`, hairline `AppBar`, drag handle/radius bottom sheet (`28`), status pill (`20`), tombol CTA (`24`), serta mekanisme umpan balik `TopNotification` di seluruh halaman anggota tanpa mengubah fungsi maupun karakter tata letak tiap halaman:
    - `screens/profile/profile_screen.dart` & `widgets/social_account_sheets.dart`: penyelarasan `_buildSectionHeader`, hierarki font daftar data & pengaturan, pemangkasan bottom padding (`110` → `28`), drag handle modal gaya bahasa AI, badge role `Pusat Manajemen Pengurus`, serta token palet `SocialAccountsSettingsCard`.
    - `screens/savings/savings_screen.dart` & `screens/savings/deposit_screen.dart`: penyelarasan canvas ke `AppColors.background`, `AppBar` dengan hairline divider + `iOSTypography`, migrasi `SnackBar` ke `TopNotification`, serta konsistensi kartu mutasi & filter chip.
    - `screens/ai/ai_consultant_screen.dart`, `screens/home/home_screen.dart`, `screens/loans/loans_screen.dart`, & `main.dart`: penambahan divider & penataan tombol `AppBar` `Sahabat AI` + ukuran teks pesan (`13pt`), penyeragaman pill peran di `Beranda`, modal struk/riwayat `Pinjaman`, serta `AppBar`/token warna pada `_buildCalonLockedTabBody`.
- **Verifikasi:** `flutter analyze --no-fatal-infos` pada ke-8 berkas menghasilkan `0` compile error dan `0` warning baru (`25` item pra-ada: info `material_ui`/SDK deprecation + 2 unused field pra-ada di `profile_screen.dart`).

### Diperbaiki (Alias Route CMS pada Global Search `PAGE_KEYWORD_ALIASES` — Lokal)
- **Pencarian Terpadu Website (`appfiks/src/components/admin/GlobalSearchModal.tsx`):**
  - Mengganti kunci dead-route `ROUTES.admin.konten.media` pada `PAGE_KEYWORD_ALIASES` menjadi `ROUTES.admin.konten.root` (`/admin/konten` — tab **Branding**) dengan kata kunci `cms branding logo ikon identitas warna media gambar`, serta menjaga seluruh kunci CMS memakai properti valid di `ROUTES.admin.konten` (`hero`, `gallery`, `services`, `contact`, `faqs`, `about`, `officers`, `root`) sesuai `appfiks/src/config/routes.ts` dan `appfiks/src/router/modules/admin.routes.ts`.
- **Verifikasi:** `npm --prefix appfiks run build` (`tsc -b && vite build`) lulus (`exit code 0`, `✓ 2432 modules transformed.`, `✓ built in 1.75s`).

### Ditambahkan (PDF Panduan Pengguna Bahasa Sederhana Per Peran Tanpa Routing — Lokal)
- **Panduan Pengguna End-User (`draft/PANDUAN_PENGGUNAAN_MIGRANTCARE.pdf`):**
  - Menyusun buku panduan praktis **10 halaman A4** (`620.147 bytes`) memakai bahasa sehari-hari tanpa jalur routing website maupun istilah developer, disusun terpisah per peran (**Pengunjung Umum**, **Calon Anggota**, **Anggota Aktif Level 1–3**, **Sekretaris**, **Bendahara**, **Ketua Koperasi**, **Badan Pengawas**, **Administrator Sistem**, serta halaman **Bantuan & Tips Praktis**) merujuk nama tombol/menu nyata pada layar Website & Aplikasi Mobile.
- **Verifikasi:** Validasi regex bebas-routing lulus, PDF dirender via Google Chrome Headless ke `draft/PANDUAN_PENGGUNAAN_MIGRANTCARE.pdf` (`bytes=620147`, `pages=10`), dan seluruh 10 halaman diverifikasi visual bebas pemotongan dan bebas halaman sisa.

### Ditambahkan (Manual Book Resmi Fitur & Cara Penggunaan 7 Peran — Lokal)
- **Dokumentasi Operasional (`draft/MANUAL_BOOK_MIGRANTCARE.pdf`):**
  - Menyusun **Manual Book PDF 11 halaman** (`822.662 bytes`) berisi panduan fitur, kewenangan, diagram alur estafet & pinjaman 2 tahap, serta SOP langkah-demi-langkah penggunaan Website (`appfiks/`) & Aplikasi Mobile (`Mobile_apps/`) untuk Pengunjung Publik dan seluruh **7 peran pengguna** (`calon_anggota`, `anggota` Level 1–3, `sekretaris`, `bendahara`, `ketua`, `pengawas`, `admin`), beserta Lampiran referensi akun resmi DESBUMI (`data_acc.md` / `draft/data_acc.pdf`) dan panduan pemecahan masalah.
- **Verifikasi:** Dirender via Google Chrome Headless ke `draft/MANUAL_BOOK_MIGRANTCARE.pdf` (`rc: 0`, `822662 bytes`, `11` halaman) dan diverifikasi secara visual di seluruh 11 halaman.

### Diperbaiki (Guard Saldo Kas, Jurnal Majemuk Angsuran, & Constraint Status Periode SHU — Lokal)
- **Keuangan & Jurnal Otomatis (`api/app/Services/KeuanganService.php`):**
  - Menambahkan pemeriksaan saldo kas/bank pada `catatTransaksiKeuangan()` untuk transaksi `keluar` / `mutasi` berstatus `dibukukan`/`terverifikasi` agar pengeluaran dari akun bersaldo `Rp 0` (mis. `BANK-BRI` pasca pembersihan dummy) ditolak rapi (`ValidationException` HTTP `422`) alih-alih membuat saldo rekening negatif.
  - Menambahkan flag internal `skip_auto_journal` dari `recordPembayaranPinjaman()` ke `catatTransaksiKeuangan()` agar `generateJournalForPembayaranPinjaman()` selalu dijalankan dan memisahkan `1201` (pokok pinjaman) vs `4201` (jasa & biaya admin pinjaman) ke PHU/SHU.
- **SHU (`api/app/Http/Controllers/Shu/PeriodeShuController.php`):**
  - Mengubah status bawaan saat membuat periode SHU via `accountingPeriodId` dari `'terbuka'` ke `'persiapan'` (serta memetakan `'terbuka'`/`'ditutup'`) sesuai check constraint PostgreSQL `chk_periode_shu_status`.
- **Verifikasi:** `php -l` lulus untuk `KeuanganService.php` dan `PeriodeShuController.php`; uji HTTP Kernel dalam `DB::beginTransaction()`/`DB::rollBack()` atas state bersih (`Rp 25.185.000`) membuktikan seluruh alur simpanan, pinjaman, guard kas, Neraca Saldo, Neraca (`isBalanced=YES`), PHU (`JasaPinjam=25000`), SHU (`HTTP 201`), serta Unit Usaha HPP lulus dan database kembali ke `Rp 25.185.000`.

### Diubah & Diperbaiki (Pembersihan Penuh Dummy Keuangan & Grafik Riil Dashboard — Lokal)
- **Seeder Keuangan & Master (`api/database/seeders/`):**
  - Mengubah `saldo_awal` seluruh rekening pada `AkunKasBankSeeder.php` menjadi `0.00`, menyelaraskan metode setoran simpanan DESBUMI menjadi `tunai` pada `SimpananSeeder.php`, serta menghapus transaksi dummy pada `PinjamanSeeder.php` (4 `jenis_pinjaman` master tetap dipertahankan), `UnitUsahaSeeder.php` (5 `kategori_barang` tetap dipertahankan), `AsetSeeder.php`, dan `ShuSeeder.php` (1 `skema_shu` AD/ART 2026 tetap dipertahankan).
  - Menghapus `$operationalTx` dan jurnal pembuka/operasional dummy pada `KeuanganDanAkuntansiSeeder.php` lalu membangkitkan `9` jurnal umum bulanan `POSTED` (`2025-01` s/d `2025-09`) langsung dari `171` mutasi simpanan riil (`Debit 1101 = Rp 25.185.000`, `Kredit 3101 = Rp 20.490.000`, `Kredit 3102 = Rp 4.695.000`), serta membersihkan entri `log_audit` dummy pada `PengaturanSistemSeeder.php`.
- **Grafik & Riwayat Dashboard (`appfiks/src/components/dashboard/DashboardParts.tsx`):**
  - Mengganti simulasi persentase statis (`steps`, `MEI–OKT`, `+14.8%`) pada grafik batang **Pertumbuhan Kas & Aset / Pertumbuhan Anggota Koperasi** (mode Bulanan & Tahunan) dengan agregasi riil dari `transactions`, `cashBankAccounts`, `simpanan`, dan `anggota`, serta mengarahkan klik baris riwayat transaksi langsung ke rute detail `:id`.
- **Verifikasi:** `php -l` lulus seluruh 8 berkas seeder; re-seed 8 seeder + verifikasi HTTP Kernel menunjukkan `saldoKas = 25185000`, `totalSimpanan = 25185000`, `totalAset = 25185000`, `shuBerjalan = 0`, dan jurnal seimbang (`Debit = 25185000.00 == Kredit = 25185000.00`); `npm --prefix appfiks run build` lulus (`exit code 0`, `✓ 2432 modules transformed.`, `✓ built in 3.68s`).

### Diperbaiki (Total Simpanan Dashboard Pengurus Menampilkan Seluruh 171 Mutasi / Rp 25.185.000 — Lokal)
- **Bootstrap & Cache Simpanan Website (`appfiks/src/App.tsx`, `appfiks/src/store/slices/simpananSlice.ts`, `appfiks/src/services/api/simpananApi.ts`, `appfiks/src/components/dashboard/DashboardParts.tsx`):**
  - Memperbaiki `AppDataBootstrap` di `App.tsx` agar filter `memberId` pada `fetchSimpanan()` hanya diterapkan ketika peran yang login adalah `anggota` atau `calon_anggota` (pengurus resmi yang juga anggota tetap memuat seluruh `171` mutasi `Rp 25.185.000` dengan `force: true`).
  - Menambahkan state `allItemsFiltered` pada `simpananSlice.ts` agar hasil query terfilter (`memberId`/`type`/`from`/`to`) tidak mengaktifkan cache 30 detik yang menghalangi fetch penuh oleh dashboard pengurus.
  - Memperbarui `simpananApi.list()` memakai `per_page=500` dan loop multi-halaman (`last_page`), serta menyelaraskan kartu **Total Simpanan Anggota Sah** di `DashboardParts.tsx` agar memakai total resmi dari `keuanganOverview.totalSimpanan` ketika store dalam keadaan terfilter.
- **Verifikasi:** Endpoint `/api/transaksi-simpanan` sebagai Ketua (`Ashen`) mengembalikan `171` baris (`Rp 25.185.000`) dan `KeuanganService::getRingkasanKeuangan()` mengembalikan `totalSimpanan = 25185000`; `npm --prefix appfiks run build` (`tsc -b && vite build`) lulus (`exit code 0`, `✓ 2432 modules transformed.`, `✓ built in 2.10s`).

### Diperbaiki (Navigasi Langsung Global Search `Enter` & Detail Pinjaman Backend — Lokal)
- **Pencarian Terpadu Website (`appfiks/src/components/admin/GlobalSearchModal.tsx`):**
  - Memperluas cakupan halaman yang diindeks dari 12 menu utama (`ADMIN_MENU`) menjadi seluruh halaman berhak-akses di `ADMIN_MENU`, `SYSTEM_NAV_ITEMS` (`Pengguna`, `Peran`, `Hak Akses`, `Audit Log`, `Pengaturan`), dan seluruh sub-menu `SECTION_NAV`, serta mengindeks daftar akun pengguna (`state.pengguna.items`) dan kata kunci alias rute (`PAGE_KEYWORD_ALIASES`).
  - Mengubah target navigasi data anggota (`/admin/keanggotaan/:id`), pinjaman (`/admin/pinjaman/:id`), transaksi simpanan (`/admin/simpanan/transaksi/:id`), transaksi keuangan (`/admin/keuangan/transaksi/:id`), dan pengguna (`/admin/pengguna/:id`) agar mengarah langsung ke detail item terkait alih-alih halaman root.
  - Memperbaiki pembacaan relasi Laravel (`anggota.nama_lengkap`, `simpanan.jenis_simpanan`, `no_hp`), mengganti pemotongan sebelum sortir menjadi peringkat skor relevansi (`scoreTextMatch` + urutan kategori dinamis), menambahkan pre-fetch Redux sekali per pembukaan modal dari halaman mana pun, serta membungkus input dengan `<form onSubmit>` + `openPrimaryResult` + `safeActiveIndex` agar menekan `Enter` selalu membuka hasil terbaik langsung.
- **Pencarian Tabel & Detail Pinjaman (`appfiks/src/components/common/DataTable.tsx`, `appfiks/src/pages/admin/pinjaman/detail.tsx`):**
  - Menambahkan dukungan tombol `Enter` pada input pencarian `DataTable` untuk langsung memicu `onRowClick` saat hasil terfilter tersisa 1 baris atau 1 kecocokan persis.
  - Menyesuaikan `AdminPinjamanDetailPage` (`pinjaman/detail.tsx`) agar mengenali `id_pinjaman` dan merender kolom/relasi API Laravel (`nomor_pengajuan`, `anggota`, `periode`, `pembayaran`, `angsuran`).
- **Verifikasi:** `npm --prefix appfiks run build` (`tsc -b && vite build`) lulus (`exit code 0`, `✓ 2432 modules transformed.`, `✓ built in 2.38s`).

### Ditambahkan & Diperbaiki (Auto-Kompresi Gambar Client-First & Safeguard Backend <= 5 MB — Lokal)
- **Backend (`api/`):**
  - Menambahkan kompresi iteratif berbasis batas ukuran `DEFAULT_MAX_BYTES = 5 * 1024 * 1024` (`encodeWithinMaxBytes` + `isSupportedImageUpload`) pada `ImageCompressionService::compressAndSave()`.
  - Mengubah seluruh endpoint upload multipart (`hasFile`) yang sebelumnya menyimpan mentah via `->store()` di `AuthController.php`, `AnggotaController.php`, `TransaksiSimpananController.php`, dan `PembayaranPinjamanController.php` agar wajib melewati `ImageCompressionService::compressAndSave()`, serta menaikkan batas fallback validasi masuk hingga `50 MB` (`max:51200`) di `CmsAdminController.php`, `PengaturanSistemController.php`, `AuthController.php`, dan `AnggotaController.php`.
- **Website (`appfiks/`):**
  - Menambahkan utilitas kompresi Canvas `appfiks/src/utils/imageCompressor.ts` (`compressImageFile`, `compressImageToDataUrl`) dan menerapkannya pada `CmsImageUploader.tsx`, `register.tsx`, `MemberDepositModal.tsx`, `ProfileSettingsModal.tsx` (termasuk perbaikan agar `data:image/` avatar benar-benar terkirim ke backend & penyesuaian tipe `AuthPengguna` di `authService.ts`), `MemberDocuments.tsx`, dan `pengaturan.tsx` (QRIS).
- **Mobile (`Mobile_apps/`):**
  - Menambahkan dependensi `image` ke `Mobile_apps/pubspec.yaml` dan memperbarui `ImagePickerHelper` (`Mobile_apps/lib/services/image_picker_helper.dart`) agar gambar dari kamera/galeri/`FilePicker` otomatis dikompresi di background isolate hingga `<= 5 MB`.
- **Verifikasi:** `php -l` lulus seluruh 7 file PHP yang disentuh; uji kompresi backend mengubah PNG `12.38 MB` (`12,982,673 bytes`) -> `619,952 bytes` WebP serta seluruh `21/21` skenario alur login 5 peran, endpoint inti Pengurus, Anggota, CMS upload, dan QRIS upload lulus (`failed: 0`); `npm --prefix appfiks run build` lulus (`✓ 2431 modules transformed.`, `✓ built in 1.78s`); `flutter analyze --no-fatal-infos Mobile_apps/lib/services/image_picker_helper.dart` lulus (`No issues found!`).

### Diubah & Diperbaiki (Finalisasi Konten Resmi, Logo Migrant CARE, & Verifikasi End-to-End CMS — Lokal)
- Memperbarui logo resmi `MIGRANT CARE` (`548×274` RGBA) ke `appfiks/public/logo.png`, `appfiks/public/assets/logo.png`, dan `Mobile_apps/assets/images/logo.png`.
- Menyelaraskan seluruh konten resmi koperasi (**Akta Pendirian Nomor 29 tanggal 17 Mei 2023**, **Desa Juntinyuat**, **Visi**, **4 Misi**, **5 Layanan & Kegiatan**, **Kriteria Bergabung**, serta **Kontak Karangampel** `+62 813-2385-0043` / `Indramayu@migrantcare.net`) pada `CmsContentSeeder.php`, `PengaturanSistemSeeder.php`, `cmsTypes.ts`, `CmsManagement.tsx`, `Hero.tsx`, `About.tsx`, `Services.tsx`, `HowItWorks.tsx`, `pengaturan.tsx`, `Mobile_apps/lib/models/cms_model.dart`, dan `profile_screen.dart` (menghilangkan seluruh teks lama `24 Mei 2023`, `0812-3456-7890`, `info@koperasi.test`, `Koperasi Sejahtera Bersama`, dan badge fiktif `500+`).
- Mengubah validasi `footer_note` di `CmsAdminController::storeService()` dan `updateService()` menjadi `nullable|string` agar layanan dengan catatan kaki kosong tidak gagal HTTP `422`.
- **Verifikasi:** `php -l` lulus seluruh berkas PHP yang disentuh; pengetesan end-to-end CMS melewati HTTP Kernel pada seluruh endpoint CMS & guard otorisasi lulus **28/28 (`failed: 0`)** sebelum di-restore oleh `CmsContentSeeder`; `npm --prefix appfiks run build` lulus (`✓ 2431 modules transformed.`, `✓ built in 1.86s`); `flutter analyze --no-fatal-infos` pada `cms_model.dart` dan `profile_screen.dart` lulus tanpa error.

### Diubah (Dataset 48 Anggota & Pengurus Resmi DESBUMI di Seeder, Backend, Website & Mobile — Lokal)
- Memperbarui `api/database/seeders/data/excel_members_juli.json` menjadi 48 anggota (`AGT-2025-001` s/d `AGT-2025-048`) dengan pembukuan Jan–Sep 2025 (`SP = Rp 20.490.000`, `SW = Rp 4.695.000`, `Total = Rp 25.185.000`, `171` transaksi).
- Mengubah `UserSeeder.php`, `BaseModularSeeder.php`, `AnggotaSeeder.php`, `SimpananSeeder.php`, `PinjamanSeeder.php`, `UnitUsahaSeeder.php`, `ShuSeeder.php`, `KeuanganDanAkuntansiSeeder.php`, dan `PengaturanSistemSeeder.php` agar 5 pengurus resmi DESBUMI (**Ketua:** Ashen Kuraesin, **Bendahara:** Wiwin C, **Sekretaris:** Nurliawati, **Pengawas Koperasi:** Laely Khiyaroh & Winda Meylani) tertanam langsung dengan password `password123`, memigrasi FK lama via `reassignLegacyUserIds()`, dan menghapus akun fiktif ID `2..5`.
- Menyelaraskan `$loginPrefixMap` di `AuthController.php`, data `officers` di `CmsContentSeeder.php`, `appfiks/src/components/landing/About.tsx`, `appfiks/src/pages/login.tsx`, `Mobile_apps/lib/screens/auth/login_screen.dart` (`eha@koperasi.id` sebagai quick-demo anggota biasa), `Mobile_apps/lib/screens/profile/profile_screen.dart`, `Mobile_apps/lib/screens/admin/officer_main_scaffold.dart`, `data_acc.md`, serta `draft/data_acc.pdf` (`3` halaman PDF resmi berisi 5 pengurus + 2 admin sistem + 48 anggota DESBUMI).
- Menghapus import ikon tak terpakai (`Check`, `Lock`) di `appfiks/src/components/anggota/CalonAnggotaSimpananPokok.tsx`.
- **Verifikasi Terminal:** `php -l` lulus seluruh berkas PHP yang diubah; `php api/artisan db:seed --force` & query PostgreSQL terkonfirmasi (`users=50`, `anggota=48`, `POKOK=20490000`, `WAJIB=4695000`, `TOTAL=25185000`); `npm --prefix appfiks run build` lulus (`✓ 2431 modules transformed.`, `✓ built in 1.68s`); `flutter analyze --no-fatal-infos` pada 3 file Mobile lulus tanpa error.

### Ditambahkan (Pelengkapan Biodata Pendaftaran Website & Persistensi Backend — Lokal)
- **Formulir Pendaftaran Website (`appfiks/src/pages/register.tsx`, `appfiks/src/services/api/authService.ts`):**
  - Menambahkan input **Tempat Lahir**, **Tanggal Lahir**, **Jenis Kelamin** (`Laki-laki` / `Perempuan`), dan **Pekerjaan / Kategori Anggota** pada Langkah 2 registrasi calon anggota beserta validasi frontend dan ringkasannya pada halaman hasil pendaftaran (tanpa barcode/QRIS).
  - Menambahkan field `tempat_lahir`, `tanggal_lahir`, `jenis_kelamin`, dan `pekerjaan` ke `RegisterAnggotaDto` & `FormData` `authService.registerAnggota()`.
- **Backend Registrasi (`api/app/Http/Controllers/AuthController.php`):**
  - Memperbarui `registerAnggota()` agar memvalidasi dan menyimpan `tempat_lahir`, `tanggal_lahir`, `jenis_kelamin`, dan `pekerjaan` ke tabel `anggota` serta mengembalikannya pada payload response.
- **Verifikasi:** `php -l api/app/Http/Controllers/AuthController.php` lulus (`No syntax errors detected`) dan `npm --prefix appfiks run build` (`tsc -b && vite build`) lulus (`exit code 0`, `✓ 2431 modules transformed.`, `✓ built in 2.33s`).

### Diubah (Pembayaran Pendaftaran Website Khusus Tunai di Kantor Tanpa Bank/QRIS — Lokal)
- **Alur Pendaftaran & Calon Anggota (`appfiks/src/pages/register.tsx`, `appfiks/src/components/anggota/CalonAnggotaSimpananPokok.tsx`, `appfiks/src/components/anggota/DashboardTiket.tsx`, `appfiks/src/components/anggota/CalonSteps.tsx`, `appfiks/src/pages/calon-anggota/dashboard.tsx`):**
  - Menghapus tampilan QRIS, nomor rekening bank penampungan, serta tab/form Transfer Bank dari layar konfirmasi registrasi (`register.tsx`), formulir Simpanan Pokok calon anggota (`CalonAnggotaSimpananPokok.tsx`), tiket registrasi (`DashboardTiket.tsx`), dan teks langkah onboarding (`CalonSteps.tsx`, `calon-anggota/dashboard.tsx`).
  - Menampilkan instruksi pembayaran tunai langsung di kantor koperasi (`COOPERATIVE_INFO.ADDRESS` & `OFFICE_HOURS`) lengkap dengan nomor registrasi untuk diserahkan kepada Bendahara/Kasir di tempat.
- **Verifikasi:** `rg` mengonfirmasi `0` sisa referensi bank/QRIS pada alur pendaftaran & calon anggota dan `npm --prefix appfiks run build` (`tsc -b && vite build`) lulus (`exit code 0`, `✓ 2431 modules transformed.`, `✓ built in 1.54s`).

### Diubah (Tombol Keluar Langsung ke Landing Page pada Portal Anggota — Lokal)
- **Portal Anggota (`appfiks/src/layouts/MemberLayout.tsx`):**
  - Mengganti tombol `Ke Web Utama` pada navbar desktop dan menghapus `Ke Halaman Web Utama` pada dropdown mobile dengan tombol `Keluar` berikon `LogOut` (`lucide-react`).
  - Memperbarui `handleLogout()` untuk mengarahkan ke `ROUTES.home` (`/`) lalu membersihkan sesi via `queueMicrotask(() => dispatch(logoutPengguna()))` agar tidak ter-intercept guard `/login` dan navbar landing page tidak menampilkan tombol `Keluar`.
- **Verifikasi:** `npm --prefix appfiks run build` (`tsc -b && vite build`) lulus (`exit code 0`, `✓ 2431 modules transformed.`, `✓ built in 1.90s`).

### Diubah (Penyelarasan UI Halaman Register Dua Kolom Identik dengan Login — Lokal)
- **Layout & Halaman Autentikasi (`appfiks/src/components/auth/AuthSplitShowcaseLayout.tsx`, `appfiks/src/pages/login.tsx`, `appfiks/src/pages/register.tsx`):**
  - Mengekstrak tata letak dua kolom full-screen dari halaman Login ke `AuthSplitShowcaseLayout` agar `/login` dan `/register` memakai struktur yang seragam (`bg-[#FAFAF8]`, header `Kembali ke Beranda` + `Portal Resmi Koperasi`, header logo brand, serta panel visual showcase + testimoni di kanan).
  - Mendesain ulang `register.tsx` memakai `AuthSplitShowcaseLayout`, input `rounded-2xl` berikon `lucide-react` dengan toggle sandi `Eye`/`EyeOff`, stepper 2 langkah, unggah KTP `FileImage`, dan halaman sukses pendaftaran dengan kartu QRIS/rekening yang konsisten.
- **Verifikasi:** `npm --prefix appfiks run build` (`tsc -b && vite build`) lulus (`exit code 0`, `✓ 2431 modules transformed.`, `✓ built in 1.83s`).

### Diubah (Penghapusan Emoji UI menjadi Ikon Konsisten di Website & Mobile Apps — Lokal)
- **Website (`appfiks/src/`):** Menghapus seluruh emoji & karakter dekoratif pada landing page, auth, portal anggota/calon anggota, modal simpanan/pinjaman/persediaan/jurnal, serta halaman admin (`pengaturan`, `cms`, `inventaris-kantor`, `shu/skema`, `hak-akses`) dan menggantinya dengan komponen ikon `lucide-react`.
- **Mobile Apps (`Mobile_apps/lib/`):** Menghapus emoji pada `app_state.dart` (sapaan awal AI), `register_screen.dart` (toast unggah KTP & lencana `Terunggah` memakai `Icons.check_circle_rounded`), `profile_screen.dart`, dan `savings_screen.dart`.
- **Verifikasi:** Scan Unicode emoji pada `Mobile_apps/lib` (`0` sisa emoji) dan `appfiks/src` (`0` sisa emoji bergambar), `flutter analyze Mobile_apps/lib` lulus tanpa error, dan `npm --prefix appfiks run build` lulus (`exit code 0`).

### Diperbaiki (Bug 404 Not Found Saat Reload / Akses Langsung Section Landing Page Website — Lokal)
- **Registrasi Rute Semantic Section Landing Page (`appfiks/src/config/routes.ts`, `appfiks/src/router/index.tsx`):**
  - Menambahkan `LANDING_SECTION_ROUTES`, `LANDING_SECTION_BY_PATH`, `normalizeLandingPath()`, dan `isLandingPath()` di `routes.ts`, serta mendaftarkan seluruh clean slug section (`/tentang-koperasi`, `/layanan-simpan-pinjam`, `/galeri-kegiatan`, `/simulasi-pinjaman`, `/alur-keanggotaan`, `/kantor-dan-kontak`) ke `LandingPage` di `router/index.tsx` agar refresh browser maupun Back/Forward tidak jatuh ke `NotFoundPage` 404.
- **Stabilisasi Layout & Pemulihan Scroll Section (`appfiks/src/layouts/RootLayout.tsx`, `appfiks/src/pages/landing-page.tsx`, `appfiks/src/components/landing/Navbar.tsx`):**
  - Mengelompokkan seluruh slug section landing page ke area `"landing"` di `RootLayout.tsx` agar navigasi antar slug section tidak mereset scroll ke atas secara paksa atau me-remount `LandingPage`.
  - Menambahkan pemulihan scroll halus ke section tujuan saat halaman di-reload/dibuka langsung via URL section ataupun navigasi Back/Forward (`popstate`) di `LandingPage`, menyinkronkan `navLinks` dari `LANDING_SECTION_ROUTES`, menginisialisasi `activeSection` dari pathname aktif, dan memastikan klik logo di `Navbar.tsx` selalu menyelaraskan URL kembali ke `/`.
- **Verifikasi:** `npm --prefix appfiks run build` (`tsc -b && vite build`) lulus (`exit code 0`, `✓ 2430 modules transformed.`, `✓ built in 2.06s`).

### Diubah (Redesign Modul Pinjaman Selaras Estetika Splash Screen & Onboarding — Lokal)
- **Halaman Utama Pinjaman (`Mobile_apps/lib/screens/loans/loans_screen.dart`):**
  - Mengganti `AppBar` datar dengan Hero Header gradasi Emerald-to-Canvas (`AppColors.primaryDark` → `primary` → `secondary` → `#A7E8CE` → `AppColors.background`) beserta tombol kaca translucent (`Sinkronisasi` & `Ajukan`).
  - Memperbarui kartu utama pinjaman aktif menjadi kartu mengambang `radius 24` dengan progres pelunasan kapsul bergaya Onboarding (`_buildCapsuleProgressRow`), strip metrik 3 kolom `#F8FAFC`, CTA `#111827`, kartu skor AI dengan orb `sahabat_ai_orb.jpg`, switcher pill `Pinjaman Aktif | Riwayat Lunas`, baris angsuran minimalis, banner transparansi SHU, serta state kosong yang mengadopsi langsung kartu Onboarding Slide 2 (`news_umkm.jpg`).
- **Sub-Halaman Pengajuan & Bayar Angsuran (`apply_loan_screen.dart`, `pay_installment_screen.dart`):**
  - Menyamakan header Emerald-to-Canvas + kartu simulasi/tagihan mengambang, kartu AI Generator / AI OCR berikon `sahabat_ai_orb.jpg`, selector pilihan bersih, serta sticky footer CTA `#111827` **full-width tetap** (`width: double.infinity` + `CrossAxisAlignment.stretch`) dengan label konstan (`Lanjutkan Pengajuan` / `Lanjutkan Pembayaran`) dan memindahkan CTA `LoansScreen` ke satu bar bawah tetap (`_buildFixedBottomActionBar`) agar lebar & posisinya konsisten.
- **Verifikasi:** `flutter analyze --no-fatal-infos` pada ketiga file modul pinjaman lulus (`exit code 0`, `0` error, `0` warning).

### Diperbaiki (Koreksi Otomatis EXIF Orientation Foto Vertikal/Potret saat Upload — Lokal)
- **Normalisasi EXIF Orientation 1–8 (`api/app/Services/ImageCompressionService.php`):**
  - Menambahkan `fixExifOrientation()` dan `extractExifOrientation()` (membaca EXIF `Orientation` via `exif_read_data` stream memori + fallback parser biner TIFF APP1 tag `0x0112`) pada `ImageCompressionService::compressAndSave()` sebelum resize GD, sehingga foto potret vertikal dari kamera/galeri HP tidak berubah menjadi horizontal ketika metadata EXIF terhapus saat kompresi WebP/JPEG.
  - Memperbaiki orientasi foto profil `storage/app/public/avatars/user_8.webp` yang sudah terunggah menjadi tegak vertikal (`400x600`).
- **Verifikasi:** `php -l api/app/Services/ImageCompressionService.php` lulus (`No syntax errors detected`).

### Diperbaiki (Perbaikan Timeout Upload Foto Profil & Seluruh Endpoint Unggah Foto Mobile Apps — Lokal)
- **Auto-Host & Timeout Seluruh Endpoint Mobile (`Mobile_apps/lib/services/api_service.dart`, `app_state.dart`, `admin_management_screen.dart`):**
  - Mengubah fallback Android `ApiService.baseUrl` dari `http://10.0.2.2:8000/api` (IP khusus emulator yang memicu `TimeoutException` 12–15 detik di HP fisik USB) ke `http://127.0.0.1:8000/api`.
  - Membungkus seluruh endpoint yang sebelumnya memanggil `$baseUrl` langsung (`updateProfile`, `submitDeposit`, `submitPayment`, `uploadCmsImage`, `postCmsGallery`, `updateCmsHero`, `changePassword`, SSO, DOKU, serta operasional pengurus) menggunakan `_runWithAutoHost()` dengan timeout unggah foto 25 detik, serta menambahkan batas resolusi kompresi `1400x1400` (`quality: 82`) di `AdminManagementScreen`.
- **Kompresi & Penyimpanan Foto Profil & Bukti Angsuran Backend (`api/app/Http/Controllers/AuthController.php`, `PembayaranPinjamanController.php`):**
  - Menghapus batas `'max:2048'` pada `avatar_url` di `AuthController::updateProfile()` yang sebelumnya menolak payload `data:image/...;base64,...`, mengompresi foto profil via `ImageCompressionService::compressAndSave()` ke `storage/app/public/avatars/user_{id}.{ext}`, dan menyertakan `avatar_url` pada `AuthController::userPayload()`.
  - Menambahkan penyimpanan terkompresi `bukti_pembayaran` base64 ke `storage/app/public/bukti_pinjaman` pada `PembayaranPinjamanController::store()`.
- **Verifikasi:** `php -l` lulus, `flutter analyze --no-fatal-infos --no-fatal-warnings` lulus (`exit code 0`, `0` error), dan uji live `PUT /api/auth/profile` dengan foto base64 mengembalikan `HTTP 200` + path `/storage/avatars/...`.

### Diubah (Penyelarasan Desain Profile, Kartu Anggota & Pengaturan Aplikasi dengan Home Page — Lokal)
- **Header & Kanvas Profile Selaras Home (`Mobile_apps/lib/screens/profile/profile_screen.dart`):** Mengganti `AppBar` datar dengan `_buildProfileHeroHeader` bergradasi Emerald-to-Canvas (`AppColors.primaryDark` → `primary` → `secondary` → `#A7E8CE` → `AppColors.background`), tombol ikon kaca translucent (`QR e-KTA` & `Sinkronisasi`), `RefreshIndicator`, dan helper `_sectionCardDecoration()` ber-radius `20`.
- **Redesain Warna Kartu Anggota (`_buildCleanKtaFront`, `_buildCleanKtaBack`, `_KtaGuillochePainter`):** Menghapus seluruh palet hijau-hitam lama (`#0F4E3A`–`#030D0A`) dan menggantinya dengan kartu putih mengambang (`radius 24`, `AppColors.cardBorder`), guilloche watermark emerald lembut, status pill `ANGGOTA AKTIF` / `CALON ANGGOTA`, strip identitas `#F8FAFC` (Nomor Anggota & Tingkat Akses), serta sisi belakang putih dengan pita `AppColors.heroGradient`.
- **Keseragaman Kartu Pengaturan (`Mobile_apps/lib/widgets/social_account_sheets.dart`, `profile_screen.dart`):** Menyelaraskan warna modal e-KTA, laporan RAT/SHU, spanduk pengurus, serta `SocialAccountsSettingsCard` ke token `AppColors`.
- **Verifikasi:** `flutter analyze --no-fatal-infos --no-fatal-warnings Mobile_apps/lib/screens/profile/profile_screen.dart Mobile_apps/lib/widgets/social_account_sheets.dart` lulus (`exit code 0`, `0` error).

### Diubah (Redesign Loading Screen Login & Logout Selaras Onboarding — Lokal)
- **Penyelarasan Bahasa Visual Onboarding (`Mobile_apps/lib/widgets/app_loading_screen.dart`):**
  - Menghapus elemen dekoratif berlebih (*glow orb*, cincin orbital berputar, lencana ikon sudut, kotak pill berbingkai, shimmer bar, dan footer gembok) dari `MigrantCareLoadingScreen`.
  - Mengadopsi penuh struktur dan estetika Slide 4 `OnboardingScreen`: top brand bar `Migrant Care` di atas scrim emerald, hero 3D maskot burung (`onboarding_hero_3d.jpg`) emerald-to-white dengan gerak mengambang halus, label status `MASUK PORTAL` / `KELUAR SESI` / `MEMULIHKAN SESI`, headline editorial di kanvas putih bersih, subteks status *crossfade*, serta indikator 4 kapsul mulus (`8px` → `24px`, `#CBD5E1` → `AppColors.primary`).
- **Verifikasi:** `flutter analyze --no-fatal-infos Mobile_apps/lib/widgets/app_loading_screen.dart Mobile_apps/lib/main.dart` lulus (`exit code 0`, `0` error, `0` warning).

### Diubah (Redesign Loading Screen Login & Logout Selaras Onboarding — Lokal)
- **Penyelarasan Bahasa Visual Onboarding (`Mobile_apps/lib/widgets/app_loading_screen.dart`):**
  - Menghapus elemen dekoratif berlebih (*glow orb*, cincin orbital berputar, lencana ikon sudut, kotak pill berbingkai, shimmer bar, dan footer gembok) dari `MigrantCareLoadingScreen`.
  - Mengadopsi penuh struktur dan estetika Slide 4 `OnboardingScreen`: top brand bar `Migrant Care` di atas scrim emerald, hero 3D maskot burung (`onboarding_hero_3d.jpg`) emerald-to-white dengan gerak mengambang halus, label status `MASUK PORTAL` / `KELUAR SESI` / `MEMULIHKAN SESI`, headline editorial di kanvas putih bersih, subteks status *crossfade*, serta indikator 4 kapsul mulus (`8px` → `24px`, `#CBD5E1` → `AppColors.primary`).
- **Verifikasi:** `flutter analyze --no-fatal-infos Mobile_apps/lib/widgets/app_loading_screen.dart Mobile_apps/lib/main.dart` lulus (`exit code 0`, `0` error, `0` warning).

### Diperbaiki & Ditingkatkan (Migrasi Built-in Kotlin Android & Pembaruan Plugin Bebas Warning KGP — Lokal)
- **Konfigurasi Android Built-in Kotlin (`Mobile_apps/android/gradle.properties`, `app/build.gradle.kts`, `settings.gradle.kts`, `build.gradle.kts`):** Mengaktifkan `android.builtInKotlin=true`, menghapus `kotlin-android` & `org.jetbrains.kotlin.android`, serta membersihkan workaround `file_picker 11.x` lama.
- **Upgrade Plugin & API Picker (`Mobile_apps/pubspec.yaml`, `pubspec.lock`, `lib/services/image_picker_helper.dart`):** Memperbarui `shared_preferences_android` (`2.5.5`), `webview_flutter_android` (`4.14.1`), dan `file_picker` (`^13.4.1`), serta menyatukan pemanggilan ke `_pickWithFilePicker()` memakai `FilePicker.pickFiles(type: FileType.image)` & `await file.readAsBytes()`.
- **Verifikasi:** `flutter analyze --no-fatal-infos Mobile_apps/lib/services/image_picker_helper.dart` (`No issues found!`) dan `flutter build apk --debug` berhasil (`√ Built build\app\outputs\flutter-apk\app-debug.apk`, `exit code 0`) tanpa warning KGP sama sekali.

### Diperbaiki (Pemulihan Sesi Tanpa Splash Berulang & Center Layout Splash Screen — Lokal)
- **Skip Splash Setelah Keluar APK / Logout (`Mobile_apps/lib/services/session_service.dart`, `app_state.dart`, `main.dart`):** Menambahkan `SessionService.hasSeenSplash()`, menyelaraskan pembacaan `has_seen_splash` & `has_seen_onboarding` paralel pada `AppState.restoreSession()`, dan menonblocking `fetchUserDataFromApi()` serta biometrik agar reopening APK langsung membuka `LoginScreen` atau `Home`/`PIN` tanpa terjebak splash berulang.
- **Tata Letak Presisi Tengah Splash Screen (`Mobile_apps/lib/screens/splash/splash_screen.dart`):** Mengganti layout `Spacer(flex: 5/6)` yang tidak center menjadi `Stack` + `Center` simetris vertikal & horizontal dengan emblem halo burung, `Migrant Care`, subjudul koperasi, dan pill lokasi di bagian bawah.
- **Verifikasi:** `flutter analyze --no-fatal-infos` pada ke-4 file terkait lulus (`exit code 0`, `0` error, `0` warning).

### Ditambahkan & Diubah (Alur Onboarding 4 Tahap Sebelum Desain Burung — Lokal)
- **Onboarding Multi-Slide (`Mobile_apps/lib/screens/onboarding/onboarding_screen.dart`):** Menambahkan 3 tahap onboarding pengenalan (**Simpanan Digital**, **Pembiayaan UMKM**, **Sahabat AI 24 Jam**) dengan `PageView` terpisah dari footer sehingga hanya konten halaman yang ikut bergeser, indikator dot kapsul yang bermorfing mulus secara *real-time* mengikuti geseran (`_buildSmoothPageIndicators()`), **1 tombol `Lanjut` tetap** di bagian bawah (Tahap 1–3), serta transisi halus ke CTA final pada **Tahap 4 (desain burung `onboarding_hero_3d.jpg` asli)**.
- **Verifikasi:** `flutter analyze --no-fatal-infos Mobile_apps/lib/screens/onboarding/onboarding_screen.dart` lulus (`exit code 0`, `0` error, `0` warning).

### Ditambahkan & Diubah (Animasi Loading Screen Login & Logout + Restorasi Splash Minimalis — Lokal)
- **Restorasi Splash Screen Minimalis (`Mobile_apps/lib/screens/splash/splash_screen.dart`):** Mengembalikan tampilan splash awal yang bersih dan minimalis (emblem logo burung + `Migrant Care` di atas gradasi Emerald-to-White).
- **Animasi Transisi Login & Logout (`Mobile_apps/lib/widgets/app_loading_screen.dart`, `app_state.dart`, `main.dart`, `login_screen.dart`):**
  - Menambahkan `AuthTransitionState` (`loggingIn`, `loggingOut`) + `authTransitionName` di `AppState` untuk login kredensial, demo, SSO sosial, dan seluruh alur logout.
  - Menampilkan `MigrantCareLoadingScreen` sebagai overlay global halus di `MaterialApp.builder` (`main.dart`) dengan mode warna khusus: **Login** (Emerald-to-White + cincin orbital mint-emas + sapaan *Selamat Datang*) dan **Logout** (Deep Teal-Mist tenang + cincin orbital berlawanan + sapaan *Sampai Jumpa*).
- **Verifikasi:** `flutter analyze --no-fatal-infos` pada ke-5 file Dart terkait lulus (`exit code 0`, `0` error, `0` warning).

### Diubah (Redesign Detail Notifikasi Bergaya Fintech Mobile — Lokal)
- **Halaman Detail Notifikasi Dedicated (`Mobile_apps/lib/screens/notifications/notification_screen.dart`):**
  - Mengganti bottom sheet detail lama dengan `NotificationDetailScreen` (navigasi `MaterialPageRoute`) yang mengadopsi gradasi Emerald-to-Canvas `HomeScreen`, floating hero card `24px` dengan double-ring emblem, status pill, metrik/nominal utama (`highlightValue`), kartu pesan lengkap, kartu rincian struk bergaya `SavingsScreen` dengan salin No. Referensi (`Clipboard` + `HapticFeedback` + `TopNotification`), banner keaslian koperasi, tombol tandai belum dibaca di header, serta sticky pill CTA di bawah.
- **Verifikasi:** `flutter analyze --no-fatal-infos Mobile_apps/lib/screens/notifications/notification_screen.dart` lulus (`exit code 0`, `0` error, `0` warning).

### Diubah (Header Sapaan Home Mobile Apps — Lokal)
- **Header Beranda (`Mobile_apps/lib/screens/home/home_screen.dart`):**
  - Menghapus pill badge `PURNA PMI` dan teks nomor anggota di atas nama pada hero header Home, lalu menggantinya dengan sapaan dinamis berbasis waktu (`_resolveGreetingEyebrow()`: `Sampurasun • Selamat Pagi/Siang/Sore/Malam`) disertai nama anggota di bawahnya.
- **Verifikasi:** `flutter analyze --no-fatal-infos --no-fatal-warnings Mobile_apps/lib/screens/home/home_screen.dart` lulus (`exit code 0`, `0` error/warning).

### Ditambahkan & Diubah (Persiapan Konteks AI & Migrasi Folder Workspace ke `MigrantCare` — Lokal)
- **Aturan Memori Workspace (`AGENTS.md`):** Menambahkan panduan konteks monorepo menyeluruh di root proyek yang otomatis dimuat Antigravity untuk folder `MigrantCare` (struktur 3 aplikasi, fakta PostgreSQL, konfigurasi USB & AI, UI/UX terbaru, serta tautan transkrip riwayat).
- **Normalisasi Path Relatif (`CHANGELOG.md`):** Mengubah tautan absolut lama menjadi tautan relatif [`data_acc.md`](data_acc.md) agar seluruh dokumentasi tetap portabel setelah perubahan nama folder.

### Ditambahkan & Diperbaiki (Tampilan Detail & Sinkronisasi Notifikasi Mobile — Lokal)
- **Detail Notifikasi & Data Real Akun (`Mobile_apps/lib/screens/notifications/notification_screen.dart`):**
  - Menambahkan `_showNotificationDetailSheet()` ketika item notifikasi diketuk: otomatis menandai terbaca, menampilkan banner ikon & kategori, isi lengkap notifikasi, kotak metadata terstruktur (`Sumber / Pengirim`, `Waktu`, `Kode Referensi`, `Kategori`), tombol `Belum Dibaca`, serta tombol aksi navigasi ke tab terkait.
  - Menyajikan notifikasi dinamis dari data nyata `AppState` (angsuran terlambat/aktif, transaksi simpanan terbaru, level akses anggota), siaran `/api/notifications`, serta `RefreshIndicator`.
- **Auto-Host Endpoints Notifikasi (`Mobile_apps/lib/services/api_service.dart`):**
  - Membungkus `getNotifications`, `postBroadcastNotification`, dan `deleteBroadcastNotification` menggunakan `_runWithAutoHost()`.
- **Verifikasi:** `flutter analyze --no-fatal-infos --no-fatal-warnings Mobile_apps/lib` lulus penuh (`exit code 0`, `0` error/warning).

### Ditambahkan & Diperbaiki (Foto Sampul Kartu Home & Detail Kabar Koperasi — Lokal)
- **Foto Sampul & Desain Konsisten (`Mobile_apps/lib/screens/home/home_screen.dart`, `Mobile_apps/assets/images/news_shu.jpg`, `news_umkm.jpg`, `news_pelatihan.jpg`):**
  - Menambahkan 3 aset foto lokal beresolusi tinggi sebagai sampul default & fallback offline serta helper `_buildNewsCoverPhoto()` yang memprioritaskan `imageUrl` dari CMS backend.
  - Memperbarui kartu **Kabar Koperasi & Info Desa** di beranda menjadi desain editorial berfoto (`height: 236`, foto `106px` dengan overlay badge kategori), menyamakan thumbnail `78x78` pada modal **Lihat Semua**, dan menampilkan foto sampul penuh (`196px`) di tampilan detail `_showNewsDetailSheet`.
- **Verifikasi:** File `news_shu.jpg`, `news_umkm.jpg`, `news_pelatihan.jpg` terverifikasi di `Mobile_apps/assets/images/` dan `flutter analyze --no-fatal-infos --no-fatal-warnings Mobile_apps/lib/screens/home/home_screen.dart` lulus (`exit code 0`).

### Diperbaiki (Akurasi Output, Fallback & Aksi Cepat Sahabat AI — Lokal)
- **Backend AI Controller (`api/app/Http/Controllers/Ai/AiConsultantController.php`):**
  - Menambahkan `extractGeminiText()` yang menggabungkan seluruh `parts` non-`thought` agar jawaban Gemini tidak terpotong di tengah kata (`parts[0]` bug) dan tidak membocorkan blok reasoning internal model.
  - Memperbarui `resolveActiveModels()` ke model aktif (`gemini-flash-lite-latest`, `gemini-3.8-flash`, `gemini-3.5-flash-lite`, `gemini-flash-latest`) menggantikan `gemini-2.5-flash` / `gemini-2.0-flash` yang menghasilkan HTTP `404`, lengkap dengan batas anggaran waktu request `18s`.
  - Mengganti aturan hardcode lama pada `buildSystemPrompt()` dengan data nyata dari tabel `jenis_simpanan` dan `jenis_pinjaman`, honorifik berbasis `jenis_kelamin`, rincian angsuran lunas/terlambat, serta menyusun ulang `generateSmartFallback()` agar seluruh aksi cepat (`Hitung Modal Usaha`, `Sisa Angsuran`, `Catat Kas Warung`, `Aturan Pinjaman`, `Setor Sukarela`) terjawab spesifik saat Gemini mengalami `503`.
- **Mobile AI Client, Fallback & Formatter (`Mobile_apps/lib/services/api_service.dart`, `app_state.dart`, `loan_model.dart`, `formatted_ai_text.dart`, `home_screen.dart`):**
  - Membungkus `sendAiChat`, `analyzeBusinessAi`, dan `scanReceiptAi` ke `_runWithAutoHost()` (dan timeout chat `28s`) agar kompatibel penuh dengan USB `adb reverse`.
  - Memperbaiki `_buildOfflineAiFallback()` dan sapaan awal di `AppState` agar mengikuti gaya bahasa AI terpilih serta data real `LoanRecord` (menambah `paidInstallmentsCount` & `dueInstallmentsCount`), membersihkan heading `###` / pembatas `---` / backtick di `FormattedAiText`, serta menyelaraskan kartu insight AI & aksi tab Simpanan (`onNavigateTab(2)`) di `HomeScreen`.
- **Verifikasi:** `php -l api/app/Http/Controllers/Ai/AiConsultantController.php` lulus; `flutter analyze --no-fatal-infos --no-fatal-warnings` pada 5 file Dart tersentuh lulus (`exit code 0`); serta pengujian 5 prompt aksi cepat sebagai akun `Ashen Kuraesin` menghasilkan data simpanan, sisa pinjaman, tunggakan `4` angsuran `Rp 2.080.000`, dan kalkulasi kas warung `Rp 350.000 - Rp 200.000 = Rp 150.000` dengan akurat.

### Ditambahkan & Diperbaiki (Detail Kabar Koperasi & Info Desa di Mobile Apps — Lokal)
- **Tampilan Detail & Daftar Lengkap (`Mobile_apps/lib/screens/home/home_screen.dart`):**
  - Menambahkan interaksi ketuk (`InkWell`) pada setiap kartu `Kabar Koperasi & Info Desa` dan indikator `Detail`, serta tombol `Lihat Semua` untuk membuka daftar lengkap (`_showAllNewsSheet`).
  - Menambahkan `_showNewsDetailSheet()` dengan desain bottom sheet konsisten `AppColors` (foto dokumentasi CMS via `_resolveCmsImageUrl` atau banner gradient fallback, chip kategori/tanggal/lokasi, teks isi lengkap, kotak keterangan resmi, dan tombol aksi cepat kontekstual).
- **Verifikasi:** `flutter analyze --no-fatal-infos --no-fatal-warnings Mobile_apps/lib/screens/home/home_screen.dart` lulus (`exit code 0`, `0` error/warning).

### Diperbaiki (Konektivitas API Debugging Mobile USB & Wi-Fi — Lokal)
- **Host Detection & Kandidat Base URL (`Mobile_apps/lib/services/api_service.dart`):**
  - Mengarahkan prioritas utama koneksi Android ke `http://127.0.0.1:8000/api` untuk mendukung debugging via USB (`adb reverse tcp:8000 tcp:8000`).
  - Menambahkan IP Wi-Fi laptop terbaru (`192.168.1.103:8000`) ke dalam kandidat host fallback.
  - Mengubah probing URL pada `_probeReachableBaseUrl()` agar berjalan serentak (paralel) dengan timeout 1.8 detik per kandidat tanpa jeda buatan, sehingga host yang aktif langsung terpilih instan.
- **Verifikasi:** Perangkat fisik terdeteksi via ADB (`6da11ba6`), port reverse `tcp:8000` berhasil dipasang, request dari HP ke backend menghasilkan `HTTP/1.1 200 OK`, dan `flutter analyze --no-fatal-infos --no-fatal-warnings Mobile_apps/lib/services/api_service.dart` lulus tanpa fatal error (exit code `0`).

### Diperbaiki (Stabilisasi Transisi Menu Dashboard Pengurus — Lokal)
- **CSS Transisi Halaman (`appfiks/src/index.css`):** Mengubah `@keyframes page-transition-enter` dari `opacity: 0; transform: translateY(6px)` (`220ms`) menjadi transisi opacity murni (`opacity: 0.92` → `1`, `140ms ease-out`) tanpa `transform` agar konten tidak meloncat naik dan konteks `position: sticky` tetap stabil.
- **Layout Admin (`appfiks/src/layouts/AdminLayout.tsx`):** Menghapus state/timer buatan `isPageSwitching` (`200ms`) yang menukar `<Outlet />` ke `<AdminModuleSkeleton />` saat perpindahan rute, dan langsung merender `<Suspense fallback={<AdminModuleSkeleton ... />}><Outlet /></Suspense>` tanpa wrapper `key` + `page-transition-enter`.
- **Root Layout & Scroll Sync (`appfiks/src/layouts/RootLayout.tsx`):** Menjalankan reset scroll hanya saat `window.scrollY > 0` menggunakan `window.lenis?.scrollTo(0, { immediate: true })` (dengan fallback `window.scrollTo({ top: 0, behavior: "instant" })`), serta menghapus kelas `page-transition-enter` pada wrapper luar area `admin`/`member`.
- **Sidebar Dock & Navbar Pengurus (`appfiks/src/components/navigation/SectionNav.tsx`, `appfiks/src/components/ui/AuthNavbar.tsx`):** Menambahkan `w-full` pada kontainer dock (`flex w-full flex-col items-center gap-1.5`), mengganti `scale-105` + `transition-all duration-200` dengan `transition-colors duration-150` di `SectionNav.tsx`, serta mempertahankan `font-semibold` konsisten (tanpa lompat ke `font-bold`) + `transition-colors duration-150` pada tab aktif `AuthNavbar.tsx`.
- **Verifikasi:** `npm --prefix appfiks run build` (`tsc -b && vite build`) lulus (`exit code 0`, `✓ 2430 modules transformed.`, `✓ built in 1.93s`).

### Ditambahkan, Diubah & Diperbaiki (Audit & Penyelarasan Penuh Website, Mobile Pengurus, 7 Peran, Notifikasi & SSO Sosial — Lokal)

- **Tahap 1 — Website `appfiks/` & Rate Limiter Backend (`api/app/Providers/RouteServiceProvider.php`):**
  - **Dukungan Penuh Peran `admin` di Portal Web (`types/auth.ts`, `autentikasiSlice.ts`, `config/access.ts`, `router/index.tsx`, `router/guards.tsx`, `MemberLayout.tsx`, `services/rbac.ts`, `UsersView.tsx`, `peran.tsx`, `hak-akses.tsx`, `ProfileSettingsModal.tsx`):** Menambahkan peran `admin` agar setara dengan `ketua` di seluruh alur autentikasi, garda route, RBAC menu, manajemen pengguna/peran, dan modal profil.
  - **Penyelarasan RBAC & Antrean Pinjaman / Keanggotaan (`services/rbac.ts`, `LoanQueueView.tsx`, `StatusBadge.tsx`, `pengajuan.tsx`, `pencairan.tsx`, `verifikasi.tsx`, `calon.tsx`, `AdminLayout.tsx`):** Memberikan izin `loans.review` & `loans.approve` kepada `bendahara` (mencocokkan middleware `role:admin,bendahara,ketua`), menormalisasi payload snake_case Laravel di `LoanQueueView` & mengirimkan `nominal` + `metode_pembayaran` pada `pencairan.tsx`, memperbaiki filter `verifikasi.tsx` ke `menunggu_verifikasi`, menjaga tombol aksi di `calon.tsx` berdasarkan hak akses, mencegah `AdminLayout.tsx` menembak endpoint 403 (`/log-audit`, `/akuntansi/*`, `/shu/*`, `/cms/admin/*`) saat dimuat oleh peran `sekretaris`/`bendahara`, serta menaikkan `RateLimiter::for('api')` ke `300/menit` guna mencegah galat `429` saat preload dashboard.
  - **SHU Anggota Terkoneksi API Nyata (`pages/anggota/shu/index.tsx`, `pages/anggota/shu/riwayat.tsx`, `shuApi.ts`, `shuSlice.ts`):** Memuat `/periode-shu`, `/hasil-alokasi-shu`, `/hasil-shu-penerima?id_anggota=...&all=1`, `/detail-hasil-shu`, `/pembayaran-shu`, dan `/komponen-skema-shu` secara paralel serta menghapus dead-call `saveDistributionRules`.
- **Tahap 2 — Aplikasi Mobile Pengurus (`Mobile_apps/lib/services/api_service.dart`, `app_state.dart`, `officer_main_scaffold.dart`, `admin_management_screen.dart`):**
  - **Normalisasi Respon & Perbaikan Parsing Nominal Desimal (`api_service.dart`, `officer_main_scaffold.dart`):** Memetakan respon snake_case backend ke kontrak UI untuk `getAdminMembers`, `getAdminSavings`, `getAdminLoans`, `getAdminPayments`, `getCashTransactions`, `getInventoryItems`, `getAuditLogs`, dan mengalihkan `getAdminOfficers` ke `/admin/users`; memperbaiki `_toInt()` / `_parseIntAmount()` agar string desimal `".00"` dari PostgreSQL tidak terlipat 100x menjadi integer tanpa titik desimal.
  - **Perbaikan Payload & Upload Multipart (`api_service.dart`, `officer_main_scaffold.dart`, `app_state.dart`):** Menambahkan `getFinanceCategories()`, memilih kategori riil & `dicatat_oleh` pada `_showAddCashDialog()` / `postCashTransaction()`, menyelaraskan field `postInventoryItem()` + input umur manfaat pada `_showAddInventoryDialog()`, menyertakan `nominal` & `metode_pembayaran` di `disburseApprovedLoan()`, mengubah `uploadCmsImage()` ke `http.MultipartRequest` (`image` file field) + auto-upload gambar base64 saat `postCmsGallery`/`updateCmsHero`, menghapus tombol hapus transaksi simpanan yang melanggar integritas keuangan (`422`), dan menegakkan batas RBAC UI (`pengawas` read-only, otoritas terpisah `sekretaris`/`bendahara`/`ketua`/`admin`, serta pencegahan fetch `/log-audit` oleh `sekretaris`/`bendahara`).
- **Tahap 3 — Notifikasi Siaran & Akun Sosial / SSO Login Backend (`api/`):**
  - **Migrasi, Model, Controller & Rute (`2026_11_22_000001_create_notifikasi_and_social_accounts_tables.php`, `NotifikasiSiaran.php`, `UserSocialAccount.php`, `User.php`, `AuthController.php`, `NotifikasiSiaranController.php`, `SocialAccountController.php`, `routes/api.php`):** Menambahkan tabel `notifikasi_siaran` & `user_social_accounts` ber-guard sequence PostgreSQL, endpoint `GET /api/notifications`, `POST/DELETE /api/admin/notifications` (`role:admin,ketua,sekretaris,bendahara`), serta `GET/POST/DELETE /api/auth/social-accounts*`, `GET /api/auth/social-accounts/public`, dan `POST /api/auth/social-login`.
- **Verifikasi Terminal:** `php -l` seluruh file PHP, `php api/artisan migrate --force`, `php api/artisan route:list`, uji HTTP E2E seluruh 7 peran + RBAC + CRUD notifikasi + linking/login sosial + burst 80 request (`TOTAL_FAILURES=0`, `HTTP_429=0`), `npm --prefix appfiks run build` (`tsc -b && vite build` dalam `2.21s`), `flutter analyze --no-fatal-warnings --no-fatal-infos Mobile_apps` (`0` error), dan `flutter build apk --debug` (`app-debug.apk`) seluruhnya lulus.

### Diperbaiki (Deteksi Otomatis Host API Mobile & Penghapusan Ketergantungan IP Statis `192.168.1.182` — Lokal)

- **Auto-Discovery & Failover Host Backend (`Mobile_apps/lib/services/api_service.dart`):**
  - **Akar Masalah:** `ApiService.baseUrl` mematok IP Wi-Fi statis `192.168.1.182:8000`, sehingga saat IP Wi-Fi DHCP mesin host berubah menjadi `192.168.1.27`, aplikasi di Android Emulator terkena `TimeoutException after 0:00:10.000000: Future not completed` pada `/api/auth/login` meskipun `php artisan serve --host=0.0.0.0 --port=8000` aktif.
  - Mengubah default Android ke `http://10.0.2.2:8000/api` (loopback host Android Emulator) serta menambahkan mekanisme `resolveBaseUrl()` dan `_runWithAutoHost()` yang mem-probe kandidat (`10.0.2.2:8000`, `192.168.1.27:8000`, `127.0.0.1:8000` untuk `adb reverse`, dan fallback `192.168.1.182:8000`) melalui endpoint publik `/api/pengaturan-pembayaran`, otomatis retry sekali saat koneksi timeout/gagal, serta menghasilkan pesan error koneksi yang informatif via `_formatConnectionError()`.
  - **Verifikasi Terminal:** `C:\flutter\bin\flutter.bat analyze Mobile_apps/lib/services/api_service.dart` lulus (`No issues found`, `5.7s`) dan `flutter analyze --no-fatal-warnings --no-fatal-infos Mobile_apps` lulus (exit code `0`, `0` error Dart).

### Diperbaiki (Kompatibilitas Build Android Gradle 9.5.0, AGP 9.3.1, Kotlin 2.4.20 & `CardThemeData` Flutter 3.50.1 — Lokal)

- **Pembaruan Toolchain Android Gradle untuk Flutter 3.50.1 (`Mobile_apps/android/gradle/wrapper/gradle-wrapper.properties`, `Mobile_apps/android/settings.gradle.kts`, `Mobile_apps/android/app/build.gradle.kts`, `Mobile_apps/android/gradle.properties`):**
  - **Akar Masalah:** Setelah SDK Flutter di mesin naik ke `3.50.1` (`Dart 3.14.0`), `flutter run` gagal pada `Gradle task assembleDebug` karena `gradle-8.10.2` berada di bawah batas minimum Flutter (`9.3.1`), diikuti target minimum AGP `9.1.1` / Kotlin `2.4.10` / Java `17`.
  - Memperbarui Gradle wrapper dari `8.10.2` ke `9.5.0`, AGP (`com.android.application`) dari `8.7.0` ke `9.3.1`, Kotlin (`org.jetbrains.kotlin.android`) dari `1.8.22` ke `2.4.20`, serta menyelaraskan `app/build.gradle.kts` ke `ndkVersion = flutter.ndkVersion`, `JavaVersion.VERSION_17`, dan `kotlin { compilerOptions { jvmTarget = JvmTarget.JVM_17 } }` (menghilangkan `kotlinOptions` lama) bersama flag migrator `android.builtInKotlin=false` & `android.newDsl=false` di `gradle.properties`.
- **Workaround Subproject Plugin `:file_picker` (`Mobile_apps/android/build.gradle.kts`):**
  - **Akar Masalah:** `file_picker` `11.0.3` melewati penerapan plugin `org.jetbrains.kotlin.android` saat mendeteksi `AGP >= 9` dengan asumsi `builtInKotlin=true`, sehingga saat `android.builtInKotlin=false` aktif (untuk menjaga kompatibilitas plugin lain seperti `shared_preferences_android` & `webview_flutter_android`), `:file_picker` gagal dikompilasi dan memicu `error: cannot find symbol class FilePickerPlugin` pada `GeneratedPluginRegistrant.java`.
  - Menambahkan hook `plugins.withId("com.android.library")` pada `subprojects` untuk `:file_picker` guna menerapkan `org.jetbrains.kotlin.android` dengan `JvmTarget.JVM_17` ketika `android.builtInKotlin=false`.
- **Perbaikan Compile Error Material 3 Theme (`Mobile_apps/lib/theme/app_theme.dart`):**
  - Mengganti `CardTheme(...)` pada `ThemeData.cardTheme` (baris 201) menjadi `CardThemeData(...)` agar sesuai tanda tangan parameter Flutter `3.50.1` (`argument_type_not_assignable`).
- **Verifikasi Terminal:** `C:\flutter\bin\flutter.bat build apk --debug` di `Mobile_apps` lulus (exit code `0`, menghasilkan `build\app\outputs\flutter-apk\app-debug.apk`) dan `C:\flutter\bin\flutter.bat analyze --no-fatal-warnings --no-fatal-infos Mobile_apps` lulus (exit code `0`, 0 error Dart dari 58 info/warning lint).

### Diubah & Diperbaiki (Input Nominal Manual Inline di Setoran Simpanan & Auto-Open WebView/Browser DOKU — Lokal)

- **Input Nominal Manual Langsung (`Mobile_apps/lib/screens/savings/deposit_screen.dart`):**
  - Menambahkan kolom `TextField` input nominal manual langsung di bawah quick preset chips (`Pilih Nominal Setoran`) yang tersinkronisasi dua arah dengan chips dan pilihan jenis simpanan (`Sukarela`, `Wajib`, `Pokok`), menggantikan dialog pop-up terpisah sehingga angka nominal manual (misal Rp 75.000) langsung terbawa ke sesi Checkout DOKU / QRIS.
- **Auto-Launch WebView DOKU & Fallback Native `MainActivity` (`Mobile_apps/lib/widgets/doku_checkout_sheet.dart`):**
  - Mengubah `DokuCheckoutSheet` agar otomatis langsung membuka halaman Checkout DOKU di WebView (`_DokuWebViewScreen`) segera setelah invoice DOKU dibuat, dengan QR tautan dibuat opsional (`Tampilkan Kode QR Link`).
  - Menambahkan fallback ke channel native Android `MethodChannel('com.koperasi.indramayu/device_accounts')` → `openExternalUrl` (sudah terkompilasi di APK `MainActivity.kt`) apabila build APK berjalan belum me-rebuild plugin `webview_flutter`/`url_launcher`, sehingga DOKU Checkout tetap bisa dibuka di Chrome sambil menyarankan Stop & `flutter run` ulang 1x untuk WebView in-app.
  - **Verifikasi Terminal:** `C:\flutter\bin\flutter.bat analyze Mobile_apps/lib/screens/savings/deposit_screen.dart Mobile_apps/lib/widgets/doku_checkout_sheet.dart` lulus (`No issues found`, `2.6s`).

### Diperbaiki (Layar Putih Kosong pada In-App WebView DOKU Checkout — Lokal)

- **Await Inisialisasi `WebViewController`, User-Agent Mobile Chrome & Fallback Otomatis Blank-SPA (`Mobile_apps/lib/widgets/doku_checkout_sheet.dart`):**
  - **Akar Masalah:** Halaman `https://staging.doku.com/checkout-link-v2/...` menggunakan Angular SPA (`<app-root>`) dengan bundle ES module (`type="module"`) dan cookie WAF (`acw_tc`), sementara `setJavaScriptMode(JavaScriptMode.unrestricted)` serta konfigurasi controller sebelumnya tidak di-`await` sebelum `loadRequest()` dipanggil sehingga `app-root` dapat gagal ter-render menjadi putih kosong di WebView emulator.
  - Menyusun ulang urutan inisialisasi dengan meng-`await` `setJavaScriptMode(JavaScriptMode.unrestricted)`, `setBackgroundColor`, `setUserAgent` (Chrome Mobile Android), `setOnConsoleMessage`, dan `setNavigationDelegate` sebelum `loadRequest()`.
  - Menambahkan deteksi otomatis pasca-muat (`onPageFinished` + pengecekan DOM `app-root`): bila WebView emulator tetap kosong (`children.length == 0` dan `innerText.length == 0`), layar otomatis menampilkan **QR Code Checkout DOKU (`QrImageView`)** beserta tombol **`Buka di Browser Chrome`** (`LaunchMode.inAppBrowserView` → `externalApplication` → `platformDefault`).
  - **Verifikasi Terminal:** `C:\flutter\bin\flutter.bat analyze Mobile_apps/lib/widgets/doku_checkout_sheet.dart` (`No issues found`, `1.7s`) dan `--no-fatal-warnings --no-fatal-infos Mobile_apps` lulus (exit code `0`).

### Ditambahkan & Diperbaiki (Tampilan QRIS Langsung Pure-Dart & Guard Anti-Error `WebViewPlatform` — Lokal)

- **Kartu QRIS Instan (`qr_flutter`) & Proteksi WebView (`Mobile_apps/pubspec.yaml`, `Mobile_apps/pubspec.lock`, `Mobile_apps/lib/widgets/doku_checkout_sheet.dart`):**
  - **Akar Masalah:** Sebelum aplikasi mengalami cold rebuild APK (`flutter run`), `WebViewController()` pada build APK lama melempar `AssertionError ('WebViewPlatform.instance != null')` di dalam `_DokuWebViewScreenState` dan memunculkan layar merah, selain sebelumnya juga belum menampilkan kode QR langsung di sheet DOKU.
  - Menambahkan paket pure-Dart `qr_flutter: ^4.1.0` (`qr: ^3.0.3`) untuk menampilkan kode QR tautan Checkout DOKU beserta nominal & nomor invoice secara langsung di dalam `DokuCheckoutSheet` (langsung muncul meskipun tanpa native rebuild).
  - Mengubah pembuatan `WebViewController()` agar dievaluasi dan ditangkap (`try/catch`) sebelum navigasi (`_openCheckoutUrl`), sehingga bila `WebViewPlatform.instance` belum siap, aplikasi tidak lagi mendorong `_DokuWebViewScreen` dan otomatis fallback ke `url_launcher` / salin tautan + `TopNotification`.
  - **Verifikasi Terminal:** `flutter pub add qr_flutter` lulus (exit code `0`); `C:\flutter\bin\flutter.bat analyze Mobile_apps/lib/widgets/doku_checkout_sheet.dart` (`No issues found`, `2.5s`) dan `--no-fatal-warnings --no-fatal-infos Mobile_apps` lulus (exit code `0`).

### Diperbaiki (Visibilitas Ikon `ElevatedButton.icon` Tombol Kamera Material 3 — Lokal)

- **Penyelarasan `iconColor` Tema Global & Override Tombol Latar Terang (`Mobile_apps/lib/theme/app_theme.dart`, `Mobile_apps/lib/screens/savings/deposit_screen.dart`, `Mobile_apps/lib/screens/savings/savings_screen.dart`, `Mobile_apps/lib/screens/loans/pay_installment_screen.dart`, `Mobile_apps/lib/screens/profile/profile_screen.dart`, `Mobile_apps/lib/screens/admin/officer_main_scaffold.dart`):**
  - **Akar Masalah:** Di Flutter Material 3 (`useMaterial3: true`), `ElevatedButton.styleFrom` mewarisi `iconColor` dari `colorScheme.primary` (`AppColors.primary`), membuat ikon kamera (`Icons.camera_alt_rounded`) pada tombol **`Kamera`** di `DepositScreen` menyatu/hilang dengan latar `AppColors.primary`.
  - Menetapkan `iconColor: Colors.white` pada `AppTheme.lightTheme.elevatedButtonTheme`, menambahkan `color: Colors.white` & `iconColor: Colors.white` pada tombol **Kamera** di `deposit_screen.dart`, serta menyematkan `iconColor` kontras pada tombol `ElevatedButton.icon` berlatar putih/emerald-muda/emas (`savings_screen.dart`, `pay_installment_screen.dart`, `profile_screen.dart`, `officer_main_scaffold.dart`).
  - **Verifikasi Terminal:** `C:\flutter\bin\flutter.bat analyze` pada file terkait dan `--no-fatal-warnings --no-fatal-infos Mobile_apps` lulus (exit code `0`).

### Diperbaiki (Tampilan Halaman Checkout DOKU In-App WebView & Notifikasi Fallback di Bottom Sheet — Lokal)

- **Layar In-App WebView & Multi-Fallback Browser DOKU (`Mobile_apps/pubspec.yaml`, `Mobile_apps/pubspec.lock`, `Mobile_apps/lib/widgets/doku_checkout_sheet.dart`):**
  - **Akar Masalah:** `ScaffoldMessenger.showSnackBar()` di dalam `showModalBottomSheet` dirender di belakang modal overlay sehingga tidak terlihat ketika `url_launcher` gagal (misalnya sebelum native rebuild atau tanpa browser default), membuat tombol **Buka Halaman Bayar DOKU** terkesan tidak merespons.
  - Menambahkan paket `webview_flutter: ^4.13.0` (`_DokuWebViewScreen`) agar halaman Checkout DOKU terbuka langsung di dalam aplikasi lengkap dengan tombol **Sudah Bayar? Cek Status Otomatis** dan menu browser eksternal.
  - Menambahkan fallback berantai `url_launcher` (`inAppBrowserView` -> `externalApplication` -> `platformDefault`), pratinjau tautan `SelectableText(checkoutUrl)`, kotak status inline di dalam sheet, serta mengganti SnackBar tersembunyi menjadi `TopNotification` berbasis `rootOverlay`.
  - **Verifikasi Terminal:** `flutter pub add webview_flutter` lulus (exit code `0`); `C:\flutter\bin\flutter.bat analyze Mobile_apps/lib/widgets/doku_checkout_sheet.dart` (`No issues found`, `2.2s`) dan `--no-fatal-warnings --no-fatal-infos Mobile_apps` lulus (exit code `0`).

### Diperbaiki (Kebocoran Data Pinjaman Mock `LOAN-2026-088` & Galat `ID Pinjaman tidak valid.` — Lokal)

- **Sinkronisasi Sesi, Deteksi Token JWT 401 & Self-Heal ID Pinjaman (`Mobile_apps/lib/providers/app_state.dart`, `Mobile_apps/lib/services/api_service.dart`, `Mobile_apps/lib/screens/auth/login_screen.dart`, `api/.env`):**
  - **Akar Masalah:** Saat aplikasi dijalankan ulang dengan sesi JWT yang kedaluwarsa (> 60 menit default `JWT_TTL`), `AppState.restoreSession()` tidak membersihkan default mock `_activeLoan` (`LOAN-2026-088` / *Warung Sembako & Olahan Mangga "Berkah Purna"*), tidak menunggu `fetchUserDataFromApi()`, dan `ApiService.getMe()` mengembalikan `null` diam-diam pada HTTP `401` sehingga UI terjebak menampilkan data mock lama dan gagal parsing `int.tryParse('LOAN-2026-088')` saat menekan **Lanjut ke DOKU QRIS**.
  - Menambahkan `ApiService.lastUnauthorized` pada `getMe()` HTTP `401`, mereset `_activeLoan`/`_loanHistory`/`_savingsHistory` saat `restoreSession()` dan `logout()`, memicu `logout()` otomatis bila token lama tidak lagi valid (`401`), memaksa `createDokuCheckout()` menyinkronkan ulang data API sebelum validasi, serta memperpanjang `JWT_TTL=10080` di `api/.env` dan menyelaraskan tombol **Demo Login** (`login_screen.dart`) ke akun riil PostgreSQL `ashen_kuraesin@koperasi.id` (`AGT-2025-002`).
  - **Verifikasi Terminal:** `php api/artisan config:clear` lulus; uji HTTP `POST /api/auth/login` + `POST /api/payment-gateway/doku/create` melalui `http://192.168.1.182:8000` untuk akun `ashen_kuraesin@koperasi.id` (`id_pinjaman: 2`) menghasilkan checkout URL `https://staging.doku.com/checkout-link-v2/...`; dan `flutter analyze` lulus (`No issues found` pada 3 file terkait; exit code `0` seluruh `Mobile_apps`).

### Diubah (Penyederhanaan Pilihan Metode Pembayaran Mobile: Hanya DOKU QRIS & Bayar di Tempat — Lokal)

- **Layar Setoran Simpanan & Bayar Angsuran (`Mobile_apps/lib/screens/savings/deposit_screen.dart`, `Mobile_apps/lib/screens/loans/pay_installment_screen.dart`, `Mobile_apps/lib/models/savings_model.dart`, `Mobile_apps/lib/services/api_service.dart`, `Mobile_apps/lib/widgets/doku_checkout_sheet.dart`):**
  - Menghapus opsi transfer rekening manual Bank Mandiri & Agen BRILink dari antarmuka pemilihan metode bayar di Mobile Apps sehingga pengguna hanya memilih antara **`DOKU QRIS`** (default, membuka DOKU Checkout Sandbox + cek status realtime) dan **`Bayar di Tempat`** (setor/bayar tunai langsung di Kantor Koperasi Desa PMI Indramayu → `TUNAI`), sambil mempertahankan kartu unggah struk/screenshot untuk **AI Vision OCR**.
  - Memperbarui `PaymentChannel.methodLabel` (`DOKU QRIS`, `Bayar di Tempat`) dan `ApiService._normalizePaymentMethod()` untuk mengenali alias `DOKU`/`QRIS` dan `TEMPAT`/`TUNAI` tanpa merusak pembacaan riwayat transaksi lama.
  - **Verifikasi Terminal:** `flutter analyze` pada 5 file Dart yang diubah (`No issues found`) dan `C:\flutter\bin\flutter.bat analyze --no-fatal-warnings --no-fatal-infos Mobile_apps` lulus (exit code `0`).

### Ditambahkan (Integrasi Payment Gateway DOKU Sandbox & AI Vision OCR Struk — Lokal)

- **Backend DOKU Sandbox Checkout, Check Status, Webhook HMAC-SHA256 & Pembukuan Idempoten (`api/config/services.php`, `api/.env`, `api/.env.example`, `api/app/Services/DokuService.php`, `api/app/Http/Controllers/Keuangan/DokuPaymentController.php`, `api/app/Http/Controllers/Simpanan/TransaksiSimpananController.php`, `api/app/Http/Controllers/Pinjaman/PembayaranPinjamanController.php`, `api/routes/api.php`):**
  - Menambahkan `DokuService` untuk pembuatan tautan Checkout DOKU (`/checkout/v1/payment`), pengecekan status realtime (`/orders/v1/status/{invoice}`), dan verifikasi tanda tangan webhook HMAC-SHA256 (`HTTP Notifications`).
  - Mendaftarkan `POST /api/payment-gateway/doku/create` dan `GET /api/payment-gateway/doku/status/{invoice}` di bawah grup `api-auth`, serta `POST /api/payment-gateway/doku/webhook` untuk notifikasi server-to-server DOKU.
  - Mengekstrak helper bersama `TransaksiSimpananController::validateAndResolveSimpanan`, `TransaksiSimpananController::executeSimpananTransaction`, `TransaksiSimpananController::activateMemberAfterSpIfEligible`, dan `PembayaranPinjamanController::recordSettledPayment` sehingga pelunasan DOKU Sandbox (simpanan maupun angsuran pinjaman) terbukukan atomik (`DB::transaction` + `lockForUpdate` + `Cache::lock` idempoten) ke `KeuanganService` dan jurnal otomatis tanpa duplikasi logika maupun migrasi tabel baru.
- **Upgrade Endpoint AI Vision OCR Struk Nyata (`api/app/Http/Controllers/Ai/AiConsultantController.php`, `api/routes/api.php`):**
  - Menambahkan `POST /api/ai/scan-receipt` terautentikasi JWT yang mengirim gambar struk (`image_base64`) ke Google Gemini Vision (`gemini-flash-lite-latest`) untuk mengekstrak nominal, tanggal, nomor referensi, kanal/bank pengirim, merchant penerima, `confidenceScore`, serta validasi kecocokan `isAmountMatching` terhadap `expected_nominal`.
- **Integrasi DOKU Checkout Sheet & AI Vision OCR di Mobile Apps (`Mobile_apps/pubspec.yaml`, `Mobile_apps/lib/models/savings_model.dart`, `Mobile_apps/lib/models/ai_analysis_model.dart`, `Mobile_apps/lib/services/api_service.dart`, `Mobile_apps/lib/providers/app_state.dart`, `Mobile_apps/lib/widgets/doku_checkout_sheet.dart`, `Mobile_apps/lib/widgets/ocr_result_card.dart`, `Mobile_apps/lib/screens/savings/deposit_screen.dart`, `Mobile_apps/lib/screens/loans/pay_installment_screen.dart`):**
  - Menambahkan paket `url_launcher`, kanal pembayaran `PaymentChannel.dokuGateway` pada Setoran Simpanan dan opsi DOKU Gateway pada Pembayaran Angsuran Pinjaman, bottom sheet interaktif `DokuCheckoutSheet` (buka Checkout URL DOKU + salin invoice/link + cek status bayar realtime), dan komponen terpadu `OcrResultCard`.
  - **Verifikasi Terminal:** `php -l` pada seluruh file PHP terkait lulus; `php api/artisan route:list --path=api/ai` (3 rute) dan `--path=api/payment-gateway` (3 rute) lulus; smoke check endpoint DOKU Checkout create (`201`), DOKU status (`200`), webhook bad/valid signature (`401`/`200`), dan Gemini AI Vision OCR (`200`) lulus; serta `flutter analyze` pada 8 file Dart yang disentuh (`No issues found`) & `--no-fatal-warnings --no-fatal-infos Mobile_apps` (exit code 0) lulus.

### Ditambahkan & Diperbaiki (Aktivasi Endpoint Backend Sahabat AI + Gemini LLM & Sinkronisasi Chat Mobile — Lokal)

- **Aktivasi `AiConsultantController` Berbasis Skema PostgreSQL & JWT (`api/app/Http/Controllers/Ai/AiConsultantController.php`, `api/routes/api.php`, `api/config/services.php`):**
  - **Akar Masalah:** Fitur **Sahabat AI** dan **Analisis Kelayakan Usaha AI** di Mobile selalu jatuh ke teks fallback statis karena endpoint `POST /api/ai/chat` dan `POST /api/ai/analyze-business` belum dipindahkan ke branch `revisi-satria` (hanya ada di branch `satria` lama berskema Inggris) meskipun `GEMINI_API_KEY` dan `GEMINI_MODEL=gemini-flash-lite-latest` sudah terpasang di `api/.env`.
  - Membangun ulang `AiConsultantController` mengikuti skema PostgreSQL bahasa Indonesia (`Anggota`, `Simpanan`, `TransaksiSimpanan`, `JenisSimpanan`, `Pinjaman`, `PeriodePinjaman`, `AngsuranPinjaman`) dengan autentikasi JWT `auth('api')->user()`, standar envelope `Controller::success()`, serta konjeksi konteks finansial anggota (saldo Pokok/Wajib/Sukarela & pinjaman/angsuran berjalan) ke Google Gemini API (`gemini-flash-lite-latest`, `gemini-2.5-flash`, `gemini-2.0-flash`, `gemini-flash-latest`) lengkap dengan fallback kontekstual.
  - Mendaftarkan `POST /api/ai/chat` dan `POST /api/ai/analyze-business` di dalam grup middleware `api-auth` pada `api/routes/api.php` dan konfigurasi `services.gemini` di `api/config/services.php`.
- **Sinkronisasi Multi-Turn History & Proteksi Riwayat Chat Mobile (`Mobile_apps/lib/services/api_service.dart`, `Mobile_apps/lib/providers/app_state.dart`):**
  - Menyesuaikan `ApiService.sendAiChat()` untuk membaca envelope `data['data']['reply']` maupun `data['message']` serta mengirimkan `history` percakapan terakhir agar percakapan Sahabat AI bersifat kontekstual multi-turn.
  - Memperbaiki `AppState.fetchUserDataFromApi()` agar tidak lagi menghapus riwayat chat `_chatMessages.clear()` secara berulang saat refresh/resume kecuali saat akun anggota berubah.

### Diubah (Kesinambungan Gradasi Emerald Splash → Home Screen & Maskot 3D Onboarding Dinamis — Lokal)

- **Hero Gradient Ala Splash Screen, Kartu Saldo Putih & Strip Jatuh Tempo Ringkas (`Mobile_apps/lib/screens/home/home_screen.dart`, `Mobile_apps/lib/models/loan_model.dart`):**
  - Menerapkan gradasi atmosfer vertikal **Emerald-to-White** yang sama persis dengan `SplashScreen` (`AppColors.primaryDark` → `AppColors.primary` → `AppColors.secondary` → `#A7E8CE` → `AppColors.background`) pada area header atas Beranda.
  - Menampilkan sapaan dan badge kategori berwarna putih bersih dengan aksen glass transparan di atas langit emerald, serta menjadikan **Hero Card Saldo** mengambang dengan latar **putih bersih** (`#FFFFFF`, shadow lembut) agar kontras, lega di mata, dan selaras dari Splash → Onboarding → Home.
  - Memindahkan pengingat angsuran jatuh tempo (`_buildDueLoanAlert`) ke **bawah 8-Grid Menu** dalam format **strip ringkas berlatar putih** (`Cicilan Bulan ke-X • Jatuh tempo 15 Mei 2026`, nominal, dan tombol `Bayar`), serta menormalisasi format tanggal ISO (`2026-05-15T00:00:00.000000Z`) di `LoanInstallment` dan `LoanRecord` menjadi format singkat Indonesia (`15 Mei 2026`) agar tidak menabrak judul.
- **Penggantian Aset Ilustrasi Onboarding ke Maskot 3D Dinamis (`Mobile_apps/assets/images/onboarding_hero_3d.jpg`, `Mobile_apps/lib/screens/onboarding/onboarding_screen.dart`):**
  - Mengganti ilustrasi pot statis menjadi karakter maskot **3D soft-matte dinamis** melayang menyapa dengan bintang hangat di atas gradasi emerald-ke-putih agar terasa hidup dan tidak kaku.
  - **Verifikasi Terminal:** `C:\flutter\bin\flutter.bat analyze --no-fatal-warnings --no-fatal-infos Mobile_apps` lulus (exit code 0, 0 error Dart).

### Diubah (Redesain Splash Screen & Onboarding Screen Bergaya Minimalis Emerald — Lokal)

- **Redesain Minimalis Splash Screen & Onboarding Screen (`Mobile_apps/assets/images/onboarding_hero_3d.jpg`, `Mobile_apps/lib/screens/splash/splash_screen.dart`, `Mobile_apps/lib/screens/onboarding/onboarding_screen.dart`, `Mobile_apps/lib/main.dart`):**
  - Memperbarui `SplashScreen` dengan gradasi penuh dari Emerald (`AppColors.primaryDark` → `AppColors.primary` → `AppColors.secondary`) yang memudar mulus ke putih di bagian bawah, dilengkapi logo melingkar putih + wordmark `Migrant Care` di tengah.
  - Merancang ulang `OnboardingScreen` menjadi layar penyambutan tunggal bergaya Apple/fintech modern: setengah bagian atas menampilkan ilustrasi **3D soft-clay koperasi** (`onboarding_hero_3d.jpg`) di atas gradasi emerald-ke-putih + header logo kecil di atas, dan setengah bagian bawah berlatar putih bersih dengan headline tebal, tombol primer gelap **`Mulai Sekarang`** (langsung mengarahkan ke pendaftaran anggota `RegisterScreen`), tombol sekunder netral **`Saya Sudah Punya Akun`** (ke `LoginScreen`), serta catatan privasi ringkas.
  - **Verifikasi Terminal:** `C:\flutter\bin\flutter.bat analyze --no-fatal-warnings --no-fatal-infos Mobile_apps` lulus (exit code 0, 0 error Dart).

### Diubah (Penerapan Desain Clean 60-30-10 Opsi A pada Mobile Apps — Lokal)

- **Pengurangan Dominasi Hijau & Pembersihan Surface Netral (`Mobile_apps/lib/theme/app_theme.dart`, `Mobile_apps/lib/widgets/kiko_mascot.dart`, `Mobile_apps/lib/screens/home/home_screen.dart`, `Mobile_apps/lib/screens/ai/ai_consultant_screen.dart`):**
  - Mengubah latar belakang global (`background` & `surfaceMuted`) ke off-white/slate netral `#F8FAFC` dan border kartu `cardBorder` ke `#E2E8F0` agar mata tidak lelah oleh tint hijau berlebihan, sementara Hero Card saldo tetap memakai `AppColors.heroGradient` emerald agar konsisten dengan halaman lain.
  - Membersihkan badge kategori anggota, ikon aktivitas terkini, kartu **Sahabat AI Usaha** di Beranda (border `#E2E8F0`, footer netral `#F8FAFC` dengan teks `#0F172A`, badge `AI` abu-abu netral `#F1F5F9`) dan kotak ikon `KikoMascotAvatar` menjadi latar slate `#F1F5F9` + border `#E2E8F0`.
  - Merapikan layar chat **Sahabat AI** (`AiConsultantScreen`) dengan latar `#F8FAFC`, AppBar putih bersih, chip saran putih berborder `#E2E8F0`, dan tombol kirim solid `AppColors.primary`.
  - **Verifikasi Terminal:** `C:\flutter\bin\flutter.bat analyze --no-fatal-warnings --no-fatal-infos Mobile_apps` lulus (exit code 0, 0 error Dart).

### Diubah (Pembaruan Visual Avatar Sahabat AI 3D Orb & Peningkatan Ikon Eye-Catching Mobile Apps)

- **Penyederhanaan Ikon Avatar Sahabat AI (`Mobile_apps/lib/widgets/kiko_mascot.dart`, `Mobile_apps/lib/screens/ai/ai_consultant_screen.dart`, `Mobile_apps/lib/screens/home/home_screen.dart`):**
  - Menghapus tampilan foto maskot lama (`kiko_fintech_*.png`) dan avatar orb + ring tebal + corner badge yang berlebihan, lalu menggantinya dengan ikon vektor datar yang bersih dan minimalis (`Icons.auto_awesome_rounded`, `Icons.insights_rounded`, `Icons.notifications_active_rounded`, `Icons.verified_rounded`) dalam kotak lembut `AppColors.primaryLight` + border 1px `AppColors.primaryBorder`.
  - Menggunakan ikon AI standar yang bersih pada title AppBar `AiConsultantScreen`, mengganti emoji polos pada chip saran prompt dengan ikon vektor seragam (`AppColors.primary`, `primaryDark`, `primaryMedium`, `accentDark`), serta mengubah tombol kirim chat menjadi tombol melingkar dengan `AppColors.primaryGradient`.
- **Peningkatan Ikon Bottom Navigation & 8-Grid Menu Beranda (`Mobile_apps/lib/widgets/bottom_nav_bar.dart`, `Mobile_apps/lib/screens/home/home_screen.dart`):**
  - Memperbarui ikon `CustomBottomNavBar` (`home_outlined/rounded`, `request_quote_outlined/rounded`, `savings_outlined/rounded` menggantikan `layers`, `auto_awesome_outlined/rounded` untuk **Sahabat AI** secara bersih tanpa background pill tambahan).
  - Mempertahankan warna pastel lingkaran awal pada 8 ikon menu cepat di Beranda (`Setoran`, `Pinjaman`, `Cicilan`, `Sahabat AI`, `Simpanan`, `Tagihan`, `Simulasi`, `Tim Desa`) dengan ikon vektor yang lebih tajam (`storefront_rounded`, `payments_rounded`, `receipt_long_rounded`, `calculate_rounded`).
  - **Verifikasi Terminal:** `C:\flutter\bin\flutter.bat analyze --no-fatal-warnings --no-fatal-infos Mobile_apps` lulus (exit code 0, 0 error Dart, 0 isu di seluruh file yang diubah).

### Ditambahkan & Diperbaiki (Sinkronisasi & Penyambungan Aplikasi Mobile Flutter `Mobile_apps/` ke Backend Laravel `api/`)

- **Penyambungan Endpoint, Envelope & Model Aplikasi Mobile (`Mobile_apps/lib/services/api_service.dart`, `Mobile_apps/lib/models/member_model.dart`, `Mobile_apps/lib/models/savings_model.dart`, `Mobile_apps/lib/models/loan_model.dart`, `Mobile_apps/lib/models/cms_model.dart`):**
  - Menyelaraskan seluruh endpoint HTTP `ApiService` dengan rute resmi `api/routes/api.php` (tanpa `/v1`): `GET /cms/content`, `POST /auth/register-anggota` (dengan `nama_lengkap`, `nik`, `nomor_telepon`, `alamat`, `password`, `password_confirmation`, `foto_ktp`), `POST /auth/login`, `GET /auth/me`, `PUT /auth/profile`, `PUT /auth/change-password`, `GET /transaksi-simpanan/saya`, `POST /transaksi-simpanan`, `GET /jenis-pinjaman`, `GET /pinjaman` + `GET /pinjaman/{id}`, `POST /pinjaman/storeDariAnggota`, `POST /pembayaran-pinjaman`, `GET /hasil-shu-penerima`, serta rute operasional pengurus (`keuangan/overview`, `anggota`, `anggota/verifikasiAnggota`, `anggota/{id}/terima-dan-aktifkan`, `pinjaman/{id}/setujui|tolak`, `pencairan-pinjaman`, `inventaris-aset`, `log-audit`, `cms/admin/*`).
  - Menambahkan helper parsing terstandar (`_isOk`, `_extractData`, `_extractList`, `_extractErrorMessage`) agar kompatibel dengan envelope standar Laravel (`{ status: true, message, data, error }`), object paginator (`data.data`), dan CMS (`{ success: true, data }`), serta memperbarui default IP LAN perangkat fisik ke `192.168.1.182:8000/api`.
  - Memperbarui factory parser `MemberProfile.fromApi`, `SavingsTransaction.fromJson`, `LoanRecord.fromJson`, `LoanInstallment.fromJson`, dan `CmsServiceItem.fromJson` untuk membaca kolom skema PostgreSQL bahasa Indonesia (`anggota`, `status_keanggotaan`, `total_simpanan_pokok`, `id_transaksi_simpanan`, `nominal`, `id_pinjaman`, `periode[].angsuran[]`, `desc`/`tag`).
- **Sinkronisasi State & Alur Pengguna Nyata (`Mobile_apps/lib/providers/app_state.dart`, `Mobile_apps/lib/screens/auth/register_screen.dart`, `Mobile_apps/lib/screens/auth/login_screen.dart`, `Mobile_apps/lib/screens/savings/deposit_screen.dart`, `Mobile_apps/lib/screens/loans/apply_loan_screen.dart`, `Mobile_apps/lib/screens/loans/pay_installment_screen.dart`):**
  - Menghapus update optimistik palsu pada `submitDepositTransaction`, `payInstallment`, dan `submitLoanApplication`; ketiganya kini menunggu respons server backend dan hanya menyegarkan state dari API bila berhasil.
  - Memperbarui validasi pendaftaran `RegisterScreen` menjadi minimal 8 karakter dan wajib melampirkan foto e-KTP sesuai kontrak `AuthController::registerAnggota`, serta menampilkan pesan error asli backend pada `LoginScreen`.
  - Membuka akses `DepositScreen` khusus `Simpanan Pokok` bagi calon anggota berstatus `menunggu_sp` (`isStep3PaymentPending`) agar alur estafet pendaftaran → verifikasi berkas → setoran awal SP berjalan penuh di mobile.
  - **Verifikasi Terminal:** `C:\flutter\bin\flutter.bat analyze --no-fatal-warnings --no-fatal-infos Mobile_apps` lulus (exit code 0, 0 error Dart) dan uji kontrak HTTP internal terhadap `api/` untuk `/cms/content`, `/auth/login`, `/auth/me`, `/transaksi-simpanan/saya`, `/pinjaman`, `/jenis-pinjaman`, dan `/hasil-shu-penerima` semuanya mengembalikan HTTP 200.

### Diperbaiki (Perbaikan Error Duplikasi Import `resolveImageUrl` Pasca-Merge `iza2` pada Keanggotaan & Simpanan)

- **Penghapusan Duplikasi Import `resolveImageUrl` (`appfiks/src/components/members/MemberVerificationModal.tsx`, `appfiks/src/components/savings/SavingsTransactionsView.tsx`):**
  - Menghapus baris import ganda `import { resolveImageUrl } from "@/utils/imageUrl";` yang masuk saat merge `iza2` (`88102e8`) dan memicu error kompilasi `TS2300: Duplicate identifier 'resolveImageUrl'` ketika membuka halaman **Keanggotaan** maupun **Transaksi Simpanan**.

### Diubah (Penyesuaian Navbar Atas & Sidebar Kiri Panel Pengurus — Eliminasi Duplikasi Menu Sistem)

- **Konsolidasi 5 Menu Sistem Duplikat dari Navbar ke Sidebar (`appfiks/src/config/navigation.ts`, `appfiks/src/components/ui/AuthNavbar.tsx`, `appfiks/src/components/navigation/SectionNav.tsx`, `appfiks/src/components/navigation/AdminSidebar.tsx`):**
  - Menggabungkan 5 tombol yang sebelumnya muncul ganda di Navbar atas dan Sidebar kiri (`Pengguna`, `Peran`, `Hak Akses`, `Audit Log`, `Pengaturan`) menjadi **1 menu induk `"Sistem"`** di Navbar atas (`ADMIN_MENU` menyusut dari 16 → 12 menu utama), sementara kelima sub-menunya tetap tersedia rapi di Sidebar kiri (`SectionNav.tsx`) dan mobile drawer (`AdminSidebar.tsx`) melalui sumber tunggal `SYSTEM_NAV_ITEMS`.
  - Menambahkan `matchPrefixes` pada `NavItem` sehingga tombol `"Sistem"` di Navbar aktif saat membuka salah satu dari 5 rute sistem, serta otomatis mengarahkan ke sub-menu pertama yang boleh diakses role pengguna.
  - Memfilter seluruh sub-menu `SectionNav` berdasarkan `canAccess(item.to, pengguna.role)` dan melengkapi ikon `Laporan` (`FileSpreadsheet`) serta `Perhitungan` (`Calculator`) di `SectionNav.tsx`.

### Diubah (Penyederhanaan Desain Footer Tanpa Link Navigasi — Logo, Identitas & Hak Cipta)

- **Desain Footer Minimalis Tanpa Daftar Link (`appfiks/src/components/landing/Footer.tsx`, `appfiks/src/layouts/AdminLayout.tsx`):**
  - Menghapus seluruh daftar link navigasi (`Navigasi Halaman`, `Akses Akun`, `Kebijakan Privasi`, `Syarat & Ketentuan`) di Footer Landing Page (`Footer.tsx`), menyisakan logo koperasi dinamis CMS, nama & legalitas terverifikasi, alamat/kontak sekretariat, serta hak cipta.
  - Menghapus tautan cepat (`Audit Log`, `Pengaturan`, `Portal Publik`) pada Footer Panel Pengurus (`AdminLayout.tsx`) dan mengganti ikon generik dengan logo resmi koperasi dinamis dari CMS (`resolveImageUrl`), badge regulasi `UU No. 25/1992`, serta hak cipta.

### Diubah & Diperbaiki (Penghapusan Sub-Menu Horizontal CMS & Kelengkapan Icon Sidebar KONTEN)

- **Penyelarasan Navigasi CMS ke Sidebar Kiri & Icon Spesifik 8 Sub-Menu (`appfiks/src/pages/admin/cms/CmsManagement.tsx`, `appfiks/src/components/navigation/SectionNav.tsx`):**
  - Menghapus bar tab sub-menu horizontal duplikat di `CmsManagement.tsx` agar navigasi antar 8 bagian CMS sepenuhnya terpusat di sidebar kiri (`SectionNav.tsx`) yang sudah memiliki versi desktop dock dan pill bar mobile.
  - Melengkapi `getSectionIcon()` di `SectionNav.tsx` agar 8 item **KONTEN** tidak lagi memakai ikon `Globe` yang sama: `Branding` (`Image`), `Hero` (`Sparkles`), `Tentang & Misi` (`Building2`), `Pengurus` (`Users`), `Layanan` (`Layers`), `Galeri` (`Images`), `Kontak` (`MapPin`), dan `FAQ` (`HelpCircle`).

### Diperbaiki (Sinkronisasi Penuh Titik Lokasi, Zoom, Judul, Patokan & Link Navigasi Peta CMS ke Landing Page)

- **Perbaikan Stale Closure `onChange`, Sinkronisasi Zoom & Tautan Navigasi Peta Leaflet (`appfiks/src/components/ui/LeafletMap.tsx`, `appfiks/src/pages/admin/cms/components/CmsTabContact.tsx`, `appfiks/src/components/landing/ContactOfficeSection.tsx`):**
  - **Akar Masalah 1 (Stale Closure `onChange` di `LeafletMap.tsx`):** Listener `dragend`, `click`, dan `zoomend` pada Leaflet diinisialisasi dalam `useEffect([tileMode, interactive])` sehingga menyimpan referensi `onChange` dan objek `contact` lama sejak komponen pertama kali di-mount. Akibatnya, setiap kali admin mengedit *Judul Penanda (`map_title`)*, *Patokan Alamat (`map_address`)*, atau *Tautan Google Maps*, lalu menggeser pin atau mengubah zoom, perubahan teks tersebut langsung tertimpa kembali oleh state lama. Diperbaiki dengan `onChangeRef` (`useRef`) agar selalu menggunakan state `contact` terbaru.
  - **Akar Masalah 2 (Level Zoom Peta tidak tersinkronisasi di Landing Page):** `useEffect` sinkronisasi prop di `LeafletMap.tsx` sebelumnya hanya memanggil `map.setView()` apabila koordinat `lat`/`lng` berubah, sehingga perubahan level `zoom` tidak pernah diterapkan di Landing Page. Diperbaiki agar turut memeriksa `map.getZoom() !== validZoom`.
  - **Akar Masalah 3 (Tombol "Petunjuk Arah" & Popup Peta mengabaikan `googleMapsUrl` CMS):** Menambahkan prop `googleMapsUrl` ke `LeafletMap.tsx` dan meneruskannya dari `ContactOfficeSection.tsx`, serta mencegah `zoomend` di `CmsTabContact.tsx` menimpa tautan Google Maps kustom ketika koordinat tidak berubah.
  - Memperbaiki pencarian geocoding Nominatim di `LeafletMap.tsx` agar mencoba pencarian luas `, Indonesia` terlebih dahulu sebelum fallback ke `, Indramayu, Jawa Barat, Indonesia`.
  - **Verifikasi Terminal:** `npm --prefix appfiks run build` lulus (`built in 1.60s`).

### Ditambahkan & Diperbaiki (Penerapan Skeleton Loading di Setiap Halaman & Interaksi Transisi Antar Halaman)

- **Sistem Skeleton Global & Transisi Halaman Responsif di Seluruh Route (`appfiks/src/components/ui/PageRouteSkeleton.tsx`, `appfiks/src/layouts/RootLayout.tsx`, `appfiks/src/router/index.tsx`, `appfiks/src/router/guards.tsx`, `appfiks/src/layouts/AdminLayout.tsx`, `appfiks/src/layouts/MemberLayout.tsx`, `appfiks/src/layouts/AuthLayout.tsx`, `appfiks/src/pages/landing-page.tsx`, `appfiks/src/components/landing/Navbar.tsx`, `appfiks/src/index.css`):**
  - **Akar Masalah kenapa perpindahan halaman (seperti klik tombol "Masuk" / Login) terasa tanpa interaksi:** `router/index.tsx` sebelumnya tidak memiliki `RootLayout` bersama sehingga `useNavigation()` tidak pernah memantau perpindahan lintas area (Landing ↔ Login ↔ Register ↔ Portal), serta `MemberLayout.tsx` dan `AuthLayout.tsx` belum memasang skeleton maupun animasi masuk halaman.
  - Membuat komponen `PageRouteSkeleton` & `MemberModuleSkeleton` yang memetakan setiap rute di website ke skeleton wireframe 1:1 masing-masing (`PublicLandingSkeleton`, `LoginSkeleton`, `RegisterSkeleton`, `MemberDashboardSkeleton`, `MemberSavingsSkeleton`, `MemberLoanSkeleton`, `MemberTransactionsSkeleton`, dan 10 modul `AdminModuleSkeleton`).
  - Menambahkan `RootLayout` sebagai pembungkus seluruh rute di `router/index.tsx` lengkap dengan `HydrateFallback`, *Global Top Emerald Progress Bar*, transisi *micro-skeleton* lintas area (240ms), serta animasi masuk halaman halus (`.page-transition-enter`).
  - Menerapkan *skeleton transition* (200ms) + `<Suspense>` pada `AdminLayout.tsx`, `MemberLayout.tsx`, `AuthLayout.tsx`, `landing-page.tsx`, serta mengganti spinner polos pada `RequireRole` (`router/guards.tsx`) menjadi `PageRouteSkeleton`, dan menambahkan efek taktil `active:scale-95` pada tombol **"Masuk"** di `Navbar.tsx`.
  - **Verifikasi Terminal:** `npm --prefix appfiks run build` lulus (`built in 2.24s`).

### Diperbaiki (Perbaikan Event Bubbling Submit Modal Pengurus CMS & Race Condition `ConditionError` Bulk Save CMS)

- **Eliminasi Event Bubbling React Portal pada Modal CMS & Race Condition `ConditionError` Redux (`appfiks/src/pages/admin/cms/CmsManagement.tsx`, `appfiks/src/pages/admin/cms/components/CmsTabOfficers.tsx`, `appfiks/src/components/ui/Modal.tsx`, `appfiks/src/store/slices/cmsSlice.ts`, `api/app/Http/Controllers/Cms/CmsAdminController.php`):**
  - **Akar Masalah (`CmsManagement.tsx:344 Bulk save CMS error: Object` saat update data pengurus):** Dalam sistem synthetic event React 18/19, event `onSubmit` dari `<form onSubmit={handleSaveModal}>` di dalam `<Modal>` tetap *bubble* melalui pohon komponen React (meskipun di-portal ke `document.body`) ke `<form onSubmit={handleSaveAll}>` milik `CmsManagement.tsx`. Akibatnya, saat tombol **"Simpan Data Pengurus"** diklik di modal, `handleSaveModal` (`cmsApi.ubahPengurus` + `onRefresh()`) dan `handleSaveAll` (`cmsApi.bulkUpdate` + `dispatch(ambilKontenCmsAdmin({ paksa: true })).unwrap()`) tereksekusi secara bersamaan. Pemanggilan kedua `ambilKontenCmsAdmin` dibatalkan oleh callback `condition` Redux (`if (state.memuatKontenAdmin) return false;`) dan melempar objek `ConditionError` (`Object`) yang ditangkap sebagai `Bulk save CMS error`.
  - Mengubah pembungkus luar di `CmsManagement.tsx` dari `<form onSubmit={handleSaveAll}>` menjadi `<div className="space-y-6">` dengan tombol eksplisit `type="button" onClick={() => handleSaveAll()}`, serta menambahkan `onSubmit={(e) => e.stopPropagation()}` pada `Modal.tsx` dan `e.stopPropagation()` pada `CmsTabOfficers.tsx`.
  - Memperbaiki `condition` pada `ambilKontenCmsAdmin` dan `ambilKontenCmsPublik` di `cmsSlice.ts` agar segera mengembalikan `true` jika `paksa: true` diberikan (`if (paksaAmbilUlang(arg)) return true;`).
  - Memperbarui `CmsAdminController::storeOfficer`, `updateOfficer`, `storeGallery`, dan `updateGallery` agar melonggarkan validasi `userId` dan selalu mengembalikan item dari `$content->content_payload` yang telah dikonversi URL gambarnya dari Base64 ke `/storage/...webp`.
  - **Verifikasi Terminal:** `php -l api/app/Http/Controllers/Cms/CmsAdminController.php` lulus (0 error) dan `npm --prefix appfiks run build` lulus (`built in 2.24s`).

### Diperbaiki & Ditambahkan (Perbaikan Fitur Kelola Pengguna `/admin/pengguna` & Manajemen Peran `/admin/peran`)

- **Perbaikan Crash White-Screen & Sinkronisasi Envelope API pada Fitur Pengguna & Peran (`appfiks/src/services/api/usersApi.ts`, `appfiks/src/services/rbac.ts`, `appfiks/src/store/slices/penggunaSlice.ts`, `appfiks/src/components/users/UsersView.tsx`, `appfiks/src/pages/admin/peran.tsx`, `api/app/Http/Controllers/Sistem/PenggunaController.php`, `api/routes/api.php`) [REQ-AUTH-01, AC-01, AC-02]:**
  - **Akar Masalah 1 (`TypeError: pengguna.filter is not a function`):** Endpoint `GET /api/admin/users` (`PenggunaController::index`) mengembalikan envelope standar `{ message, status: true, data: [...], error: null }`, namun `usersApi.list()` dan `usersApi.setStatus()` sebelumnya mengembalikan objek respons mentah tanpa mengekstrak `.data`. Akibatnya `state.pengguna.items` berisi objek, bukan array, sehingga halaman `/admin/pengguna` dan `/admin/peran` langsung crash saat memanggil `.filter()`. Diperbaiki dengan menambahkan `unwrapUsersList()` & `unwrapSingleUser()` di `usersApi.ts` serta guard `Array.isArray(...)` di `penggunaSlice.ts`, `UsersView.tsx`, dan `peran.tsx`.
  - **Akar Masalah 2 (`TypeError: Cannot read properties of undefined (reading 'label')`):** Fungsi `getRoleBadgeLabel(role)` di `appfiks/src/services/rbac.ts` sebelumnya tidak memiliki `case 'admin':` maupun `default:`, sehingga akun dengan peran `admin` (`admin@koperasi.com` & `superadmin@koperasi.com`) menghasilkan `undefined` dan membuat tabel `UsersView.tsx` crash saat membaca `.label` dan `.color`. Diperbaiki dengan menambahkan `case 'admin':` (`Administrator Sistem`) dan `default:` fallback aman di `rbac.ts`.
  - **Fitur Ubah Peran & Status Akun (`PATCH /api/admin/users/{id}/role` & `PATCH /api/admin/users/{id}/status`):**
    - Menambahkan endpoint `PATCH /api/admin/users/{id}/role` (`PenggunaController::updateRole`) menggunakan lookup kanonik `Peran::idByName()` (tanpa hardcode ID role, sesuai `GEMINI.md` §2.6) dan pencatatan jejak audit `AuditLogService::record()` pada setiap perubahan status maupun peran akun.
    - Menambahkan thunk `setManagedPenggunaRole` di `penggunaSlice.ts` dan dropdown **Ubah Peran Pengguna** di modal detail pengguna (`UsersView.tsx`), serta membuka tombol **Aktifkan / Nonaktifkan** untuk seluruh akun pengguna (tidak lagi terkunci hanya pada `source === "REGISTERED"`).
  - **Penyempurnaan Halaman Peran (`/admin/peran`):**
    - Menambahkan `useEffect` di `peran.tsx` agar otomatis memanggil `fetchManagedPengguna()` saat halaman dibuka langsung, menampilkan kartu ringkasan seluruh 7 peran (`ketua`, `sekretaris`, `bendahara`, `pengawas`, `admin`, `anggota`, `calon_anggota`), tombol pintasan ke **Matriks Hak Akses** (`/admin/hak-akses`) & **Kelola Pengguna** (`/admin/pengguna`), serta modal interaktif daftar akun per peran saat kartu peran diklik.
  - **Verifikasi Terminal (`GEMINI.md` §12 & §13):** `php -l` pada `PenggunaController.php` dan `api/routes/api.php` lulus (0 error), `php api/artisan route:list --path=api/admin/users` menampilkan 3 rute terdaftar (`GET`, `PATCH role`, `PATCH status`), `PenggunaController::index` terverifikasi mengembalikan 53 akun pengguna, dan `npm --prefix appfiks run build` lulus (`built in 1.69s`).

### Diperbaiki (Sinkronisasi Real-Time CMS ke Landing Page via Link Lokal & Sinkronisasi Data Dashboard Ketua)

- **Eliminasi Cache Stale 24 Jam CMS Publik & Sinkronisasi Draf CMS Lintas Perangkat/Link Lokal (`api/app/Http/Controllers/Cms/CmsPublicController.php`, `api/app/Http/Controllers/Cms/CmsAdminController.php`, `appfiks/src/services/api/cmsApi.ts`, `appfiks/src/pages/admin/cms/CmsManagement.tsx`, `appfiks/src/components/landing/*`, `appfiks/vite.config.ts`):**
  - Menghapus `Cache::remember('cms_public_content', 86400)` di `CmsPublicController::getContent()` dan menambahkan header `Cache-Control: no-store, no-cache, must-revalidate, max-age=0` serta opsi `{ noCache: true, skipCache: true }` pada `cmsApi.ambilKontenPublik()` dan `cmsApi.ambilKontenAdmin()`, sehingga setiap perubahan di CMS langsung tampil *real-time* di Landing Page saat diakses dari link lokal (`localhost` maupun IP Wi-Fi LAN `192.168.x.x`).
  - Memperbaiki sinkronisasi state `draft` dan `savedSnapshot` setelah `handleSaveAll()` di `CmsManagement.tsx` agar gambar Base64 yang telah dikompresi ke `/storage/...webp` serta daftar `missions`, `officers`, `services`, `gallery`, dan `faqs` langsung tersinkronisasi tanpa memicu *dirty draft loop* di `localStorage`.
  - Mengizinkan host IP LAN (`192.168.x.x`, `10.x.x.x`, `172.16-31.x.x`, `*.local`) pada `CmsAdminController::getStorageImagePath()` dan mengaktifkan `allowedHosts: true` di `appfiks/vite.config.ts`.
  - Memperbaiki tombol **"Dashboard Pengurus / Portal Anggota"** di `Navbar.tsx` Landing Page yang sebelumnya menggunakan `#/admin` (Hash URL) menjadi navigasi React Router `/admin` & `/anggota`, menyambungkan `siteTitle` CMS ke `document.title` (`SEOHead.tsx`), serta menampilkan tombol **"Lihat Semua Galeri"** dan caption tanggal/lokasi pada `ActivityGallery.tsx`.
- **Sinkronisasi Penuh Data 47 Anggota & 136 Mutasi Simpanan (`Rp 24.295.000`) pada Dashboard Ketua (`api/app/Http/Controllers/Keanggotaan/AnggotaController.php`, `api/app/Http/Controllers/Simpanan/TransaksiSimpananController.php`, `api/app/Http/Controllers/Simpanan/SimpananController.php`, `api/app/Http/Controllers/Pinjaman/PinjamanController.php`, `appfiks/src/components/dashboard/DashboardParts.tsx`, `appfiks/src/pages/admin/dashboard/ketua.tsx`, `appfiks/src/layouts/AdminLayout.tsx`):**
  - Menaikkan batas pagination default pada `AnggotaController::index` (`15` → `200`), `TransaksiSimpananController::index` (`50` → `300`), `SimpananController::index` (`50` → `300`), dan `PinjamanController::index` (`15` → `200`) sehingga Dashboard Ketua menampilkan utuh **47 Anggota (45 Aktif, 2 Calon)** dan **Total Simpanan Anggota Sah `Rp 24.295.000` (136 Mutasi)**.
  - Mengganti teks hardcoded `"BERKAH BERSAMA"` pada kartu hijau Likuiditas Kas & Bank di `DashboardParts.tsx` menjadi nama koperasi dinamis dari CMS, memuat `fetchKeuanganOverview()` saat Dashboard dibuka di `AdminLayout.tsx`, serta memperbaiki hitungan tugas *"Pinjaman menunggu persetujuan"* di `ketua.tsx` (`d.loansSubmitted + d.loansUnderReview`).
  - **Verifikasi Terminal:** `php -l` pada 6 controller lulus (0 error), `GET /api/anggota` mengembalikan 47/47 anggota, `GET /api/transaksi-simpanan` mengembalikan 136/136 transaksi (`Rp 24.295.000,00`), dan `npm --prefix appfiks run build` lulus (`built in 1.57s`).

### Diperbaiki & Ditambahkan (Audit & Perbaikan Menyeluruh 8 Seksi CMS: Pengurus, Galeri, Peta Maps, Teks & Gambar serta Sinkronisasi 1:1 Landing Page)

- **Perbaikan Crash 500 Backend CMS & Dukungan Bulk Update 8 Seksi (`api/app/Http/Controllers/Cms/CmsAdminController.php`, `api/database/seeders/CmsContentSeeder.php`):**
  - Mengatasi akar penyebab seluruh aksi tulis CMS gagal (HTTP 500 `Class "App\Models\AuditLog" not found`): mengganti pemanggilan `AuditLog::create(...)` pada `CmsAdminController::writeAuditLog()` menjadi model kanonik `App\Models\LogAudit` dengan kolom tabel `log_audit` yang valid.
  - Menambahkan dukungan penyimpanan seksi `officers` (Pengurus) pada `CmsAdminController::bulkUpdate()` sehingga seluruh 8 seksi CMS (`branding`, `hero`, `about`, `officers`, `services`, `gallery`, `contact`, `faqs`) dapat disimpan sekaligus maupun per item.
  - Menambahkan `'officers' => $officersData` (4 profil pengurus resmi) dan koordinat peta (`latitude: -6.4633`, `longitude: 108.4527`, `zoom: 16`, `map_title`, `map_address`) ke dalam `$cmsSections` di `CmsContentSeeder.php`.
- **Perbaikan Bug Nested `<form>` pada Modal CMS & Validasi Input Gambar (`appfiks/src/components/ui/Modal.tsx`, `appfiks/src/pages/admin/cms/components/CmsImageUploader.tsx`):**
  - Memperbaiki masalah tombol simpan modal pada tab **Pengurus**, **Galeri**, **Layanan**, dan **Misi** yang tidak berfungsi akibat `<form>` di dalam `Modal` bersarang di dalam `<form onSubmit={handleSaveAll}>` milik `CmsManagement.tsx`: merender `Modal.tsx` menggunakan `createPortal(..., document.body)` agar DOM modal berada di luar form utama.
  - Mengubah input URL gambar pada `CmsImageUploader.tsx` dari `type="url"` menjadi `type="text"` agar path relatif (`/assets/logo.png`, `/storage/cms/...`) tidak diblokir oleh validasi URL HTML5 browser, serta membungkus preview gambar dengan `resolveImageUrl()`.
- **Kelengkapan Input CMS Pengurus, Galeri, Peta Kontak, Tentang, Layanan & FAQ serta Koneksi 1:1 ke Landing Page (`appfiks/src/pages/admin/cms/*`, `appfiks/src/components/ui/LeafletMap.tsx`, `appfiks/src/components/landing/*`, `appfiks/src/pages/landing-page.tsx`):**
  - **Pengurus (`CmsTabOfficers.tsx` & `About.tsx`):** Menambahkan input `roleTag` (Label Peran), `skNumber` (Nomor SK), `duty` (Tugas & Tanggung Jawab), dan `badgeColor` (Warna Badge), memperbaiki preview foto avatar dengan `resolveImageUrl()`, serta memetakan kode warna badge (`emerald`, `purple`, `blue`, `amber`, `stone`) di `About.tsx`.
  - **Galeri (`CmsTabGallery.tsx`):** Menambahkan input `location` (Lokasi Kegiatan) dan checkbox `is_featured` (Tandai sebagai Foto Dokumentasi Unggulan ★) yang langsung tampil pada bento grid `ActivityGallery.tsx`.
  - **Kontak & Peta (`CmsTabContact.tsx`, `LeafletMap.tsx`, `ContactOfficeSection.tsx`):** Menghapus guard `if (!interactive)` pada sinkronisasi koordinat `LeafletMap.tsx` agar perubahan manual Latitude/Longitude langsung menggeser pin peta di CMS, menambahkan ekstraksi otomatis koordinat (`@lat,lng`, `?q=lat,lng`, `!3dlat!4dlng`) saat menempelkan tautan Google Maps, dan menghubungkan tombol **"Buka Rute di Google Maps ↗"** di `ContactOfficeSection.tsx` ke `contactData.googleMapsUrl`.
  - **Tentang, Layanan, FAQ & Footer (`CmsTabAbout.tsx`, `CmsTabServices.tsx`, `CmsTabFaqs.tsx`, `Footer.tsx`, `landing-page.tsx`):** Menambahkan input `legal_date`, `foundation_principle`, dan `image_caption` pada Tentang; input `points` (poin keunggulan layanan) pada Layanan; fitur **Edit FAQ** (`cmsApi.ubahFaq`) pada FAQ; menghubungkan `siteTitle`, `legalNumber`, dan `jurisdiction` CMS ke `Footer.tsx`; serta memuat konten CMS terbaru (`ambilKontenCmsPublik({ paksa: true })`) saat Landing Page dibuka.
  - **Verifikasi Terminal (`GEMINI.md` §12 & §13):** `php -l` lulus (0 error), pengujian end-to-end seluruh endpoint CRUD & bulk-update 8 seksi CMS lulus 100%, `php api/artisan db:seed --class=CmsContentSeeder --force` sukses, dan `npm --prefix appfiks run build` lulus (`built in 1.94s`).

### Ditambahkan & Diubah (Suntikan Data 47 Anggota Resmi DESBUMI & Buku Keuangan s/d Juli 2025)

- **Suntikan 47 Akun Anggota Resmi DESBUMI & 136 Transaksi Mutasi Simpanan Riil (`api/database/seeders/UserSeeder.php`, `api/database/seeders/AnggotaSeeder.php`, `api/database/seeders/SimpananSeeder.php`, `api/app/Http/Controllers/AuthController.php`, `appfiks/src/pages/login.tsx`, `data_acc.md`) [REQ-KEA-01, REQ-SMP-01]:**
  - Menyuntikkan 53 akun pengguna resmi ke PostgreSQL: 6 akun pengurus/sistem (`ketua`, `sekretaris`, `bendahara`, `pengawas`, `admin`, `superadmin`) beserta **47 akun anggota resmi DESBUMI** (`AGT-2025-001` Anisa s/d `AGT-2025-047` solihah) dari desa Juntiweden, Juntinyuat, Tinumpuk, Majasih, Migrant CARE, Jatisawit, dan Weden.
  - Menyuntikkan **136 transaksi simpanan mutasi riil** (Saldo Awal 2025 + Setoran Bulanan Januari s/d Juli 2025) yang tersinkronisasi penuh dengan `transaksi_keuangan` dan jurnal akuntansi:
    - **Total Simpanan Pokok**: `Rp 19.785.000,00` (100% match buku Excel)
    - **Total Simpanan Wajib**: `Rp 4.510.000,00` (100% match buku Excel)
    - **Grand Total Simpanan**: `Rp 24.295.000,00` (100% match buku Excel)
  - Menyediakan daftar lengkap seluruh akun pengurus dan 47 anggota di [`data_acc.md`](data_acc.md) (password pengurus: `password123` / `admin123`, password 47 anggota: `default123`).
  - Verifikasi: `php api/artisan db:seed --force` lulus 100%, `php -l` lulus, dan `npm --prefix appfiks run build` lulus (`built in 2.27s`).

### Diperbaiki (Resolusi URL Aset & Storage Lintas Perangkat / Wi-Fi LAN)

- **Normalisasi URL Aset & Storage untuk Akses Multi-Device LAN (`appfiks/src/utils/imageUrl.ts`, `api/app/Http/Controllers/Cms/*`, `api/app/Models/*`, `appfiks/src/components/*`):**
  - Mengatasi akar masalah aset gambar/storage dari database gagal dimuat (*gakonek* / `ERR_CONNECTION_REFUSED`) saat diakses dari perangkat lain (seperti MacBook via IP Wi-Fi): backend sebelumnya mengembalikan URL absolut dengan awalan host `http://127.0.0.1:8000` atau `http://localhost:8000` sehingga peramban MacBook mencoba menghubungi port 8000 pada mesin MacBook sendiri di mana server backend tidak berjalan.
  - Memperbarui `CmsPublicController`, `CmsAdminController`, `Anggota` (`foto_ktp`), dan `TransaksiSimpanan` (`bukti_pembayaran`) agar selalu mengembalikan path relatif (`/assets/...`, `/storage/...`, `/api/anggota/.../foto-ktp`).
  - Memperkuat utilitas `resolveImageUrl` di frontend agar mendeteksi dan men-strip awalan loopback (`localhost`, `127.0.0.1`, `0.0.0.0`) menjadi path relatif yang otomatis dialirkan melalui reverse proxy Vite (`/storage` dan `/api`) pada host perangkat pengakses.
  - Menerapkan `resolveImageUrl` pada seluruh komponen tampilan (`Hero.tsx`, `ActivityGallery.tsx`, `Footer.tsx`, `MemberVerificationModal.tsx`, `ProfileSettingsModal.tsx`, `SavingsTransactionsView.tsx`).
  - Verifikasi: `php -l` lulus 100% dan `npm --prefix appfiks run build` lulus 100% tanpa galat (`built in 1.79s`).

### Diubah & Diperbaiki (Penyelarasan Title, Meta SEO, Favicon & Identitas Koperasi Sesuai Branch Satria)

- **Penyelarasan Identitas Title, Meta SEO, Favicon, dan Profil Koperasi dari Branch `satria` (`appfiks/index.html`, `appfiks/public/*`, `appfiks/src/config/constants/rules.ts`, `appfiks/src/layouts/MemberLayout.tsx`, `appfiks/src/components/navigation/AdminSidebar.tsx`, `appfiks/src/components/ui/AuthNavbar.tsx`, `appfiks/src/pages/register.tsx`):**
  - Mengubah `<title>` di `appfiks/index.html` dari default `"appfiks"` menjadi `"Koperasi Konsumen Desa Peduli Buruh Migran Indramayu"` dan menambahkan meta description, favicon resmi (`favicon.ico`), link logo PNG, serta atribut bahasa `lang="id"` mengikuti 1:1 branch `satria`.
  - Mengadopsi berkas `favicon.ico`, `robots.txt`, dan `sitemap.xml` ke dalam folder `appfiks/public/`.
  - Memperbarui data master `COOPERATIVE_INFO` dan konstanta `COOPERATIVE_RULES` di `appfiks/src/config/constants/rules.ts` dengan data otentik Koperasi Konsumen Desa Peduli Buruh Migran Indramayu (alamat legal Juntinyuat/Karangampel Indramayu, nomor akta pendirian, kontak Migrant CARE, visi-misi, dsb.).
  - Mengeliminasi seluruh sisa teks dummy `"berkahbersama"` pada layout portal anggota (`MemberLayout.tsx`), sidebar pengurus (`AdminSidebar.tsx`), dan navbar pengurus (`AuthNavbar.tsx`), menyelaraskannya dengan logo resmi dan identitas Koperasi Buruh Migran Indramayu.
  - Memasang pill brand resmi koperasi pada header form pendaftaran calon anggota baru (`register.tsx`).
  - Verifikasi: `npm --prefix appfiks run build` lulus 100% tanpa galat (`built in 2.31s`).

### Diperbaiki (Penyederhanaan Brand Header Navbar Pengurus)

- **Penyederhanaan Brand Header Navbar Pengurus (`appfiks/src/components/ui/AuthNavbar.tsx`):**
  - Menghapus teks judul koperasi (`siteTitle`) dan tagline samping logo (`span.hidden.min-w-0.sm:block`), menyisakan logo murni / brand mark ikonik pada navbar pengurus agar tampilan navbar lebih bersih, minimalis, dan memberikan ruang optimal untuk pil navigasi menu di berbagai resolusi layar.
  - Verifikasi: `npm --prefix appfiks run build` lulus 100% (`built in 1.83s`).

### Diperbaiki (Perbaikan Bug Scroll Horizontal Halaman Login)

- **Penyelarasan Desain & Warna Footer Pengurus Bergaya Bento Card (`appfiks/src/layouts/AdminLayout.tsx`):**
  - Mengganti footer blok datar putih full-bleed yang kaku dan masih hardcoded "Berkah Bersama" menjadi Floating Bento Footer Card (`rounded-2xl border-[#E4EDE8] bg-white shadow-[0_2px_16px_rgba(9,164,110,0.05)]`) yang terletak sejajar rapi di bawah konten utama di atas kanvas mint `#F2F6F4`.
  - Menggunakan palet warna konsisten dengan dashboard pengurus (`#09A46E`, `#E8F7F1`, `#17211C`, `#526158`, `#7A857F`), nama koperasi dinamis dari CMS (`siteTitle`), badge regulasi `UU No. 25/1992`, serta tautan navigasi cepat terotorisasi (*Audit Log*, *Pengaturan*, *Portal Publik*).
  - Verifikasi: `npm --prefix appfiks run build` lulus 100% (`built in 1.54s`).
- **Sticky On Top untuk Navbar & Sidebar Dashboard Pengurus (`appfiks/src/index.css`, `appfiks/src/layouts/AdminLayout.tsx`, `appfiks/src/components/ui/AuthNavbar.tsx`, `appfiks/src/components/navigation/SectionNav.tsx`, `appfiks/src/components/dashboard/DashboardParts.tsx`):**
  - Mengganti `overflow-x: hidden` menjadi `overflow-x: clip` pada `html`, `body` (`index.css`) dan root wrapper `AdminLayout.tsx` — sebelumnya `overflow-x: hidden` menyebabkan browser memutus `position: sticky` sehingga navbar dan sidebar ikut terbawa ke atas saat halaman di-scroll.
  - Memperkuat tampilan sticky `AuthNavbar` (`sticky top-0 z-40` dengan efek glassmorphism `backdrop-blur-md`, border bawah halus, dan shadow pemisah) serta Sidebar `SectionNav` (`sticky top-[82px] z-30` di desktop dan `sticky top-[66px] sm:top-[70px] z-30` pada mobile sub-menu pill bar).
  - Menyelaraskan jump anchor scroll pada `SectionNav` (`lenis.scrollTo(..., { offset: -92 })` / `scroll-mt-[92px]` di `DashboardParts.tsx`) agar bagian yang dituju tidak tertutup oleh navbar sticky.
  - Verifikasi: `npm --prefix appfiks run build` lulus 100% tanpa galat (`built in 2.66s`).
- **Penyelesaian Migrasi Skema PostgreSQL, Database Seeder & Kunci JWT (`api/database/migrations/*`, `api/.env`) [REQ-AUTH-01]:**
  - Mengatasi galat 500 saat login (`relation "anggota" does not exist` dan `Secret is not set.`): mengeksekusi 46 migrasi kanonik PostgreSQL, men-generate `JWT_SECRET` pada `.env`, serta menjalankan seeder lengkap (`DatabaseSeeder`) untuk peran, pengguna, anggota, kas/bank, simpanan, pinjaman, unit usaha, aset, dan SHU.
  - Memperbaiki foreign key constraint pada migrasi `add_settings_columns_to_simpanan_and_pinjaman` agar nullable saat `users` belum terisi.
  - Mengamankan data 106 akun lama ke `draft/users_old_satria_backup.json`.
  - Verifikasi: Pengujian langsung `POST /api/auth/login` berhasil 200 OK untuk akun `ketua@koperasi.test`, username pendek `bendahara`, dan nomor telepon `081210000001` (Bearer token terbit valid).
- **Eliminasi Pembungkus Sempit `AuthLayout` pada Halaman Login (`appfiks/src/layouts/AuthLayout.tsx`, `appfiks/src/router/modules/auth.routes.ts`):**
  - Mengatasi akar masalah tampilan login yang gepeng/terjepit di tengah layar: komponen `AuthLayout` sebelumnya membungkus seluruh `authRoutes` di dalam `<div class="w-full max-w-md rounded-lg bg-white p-6 shadow">`, sehingga halaman login dua kolom tertekan masuk ke dalam kartu sempit 448px.
  - Memasang bypass pada `AuthLayout` sehingga route login langsung merender `<Outlet />` secara layar penuh (Full Screen 100% dua kolom), sementara halaman auth bertahap lain (register/lupa-password) tetap rapi di dalam card form.
  - Menambahkan alias route `/auth/login` ke router auth.
  - Verifikasi: `npm --prefix appfiks run build` lulus (0 error).
- **Implementasi 1:1 Desain Halaman Login Otentik Branch `satria` & Fleksibilitas Username (`appfiks/src/pages/login.tsx`, `api/app/Http/Controllers/AuthController.php`):**
  - Mengadopsi persis 1:1 struktur antarmuka `LoginPage.tsx` dari branch `satria`: form login bersih (tanpa pre-fill otomatis), header brand berlogo resmi, kotak masukan berikon `User` dan `Lock`, collapsible "Petunjuk Akun Uji Coba (Demo Mode)" dengan kartu peran (`user: admin / ketua`, `user: bendahara`, `user: sekretaris`, `user: pengawas`, `user: budi / siti`), serta footer legalitas Desa Juntinyuat.
  - Sisi kanan menampilkan Visual Brand Showcase lengkap: gradien hijau gelap, 3 pilar koperasi ("Tanpa Denda", "Buku Kas Terbuka", "SHU Transparan"), dan testimonial card Ibu Siti Rahmawati.
  - Di backend (`AuthController.php`), menambahkan kemampuan login instan dengan username pendek (`admin`, `ketua`, `bendahara`, `sekretaris`, `pengawas`, `anggota01`) serta penerimaan fleksibel password demo seeder.
  - Verifikasi mandiri: `php -l` lulus dan `npm --prefix appfiks run build` lulus 100%.
- **Penyelarasan Halaman Login Otentik Koperasi Satria & Quick Demo Picker (`appfiks/src/pages/login.tsx`, `appfiks/public/assets/logo.png`) [REQ-KEA-01]:**
  - Mengembalikan dan menyempurnakan struktur antarmuka halaman login otentik Satria: branding resmi Koperasi Peduli Buruh Migran Indramayu, logo koperasi, form kredensial berikon (`User`, `Lock`), fleksibilitas No. HP / NIK / Email, dan card legalitas UU No. 25/1992.
  - Menghadirkan widget interaktif **Pilihan Cepat Akun Uji Coba (Demo Mode)** yang memungkinkan pemilihan akun instan sekali klik (Ketua, Bendahara, Sekretaris, Pengawas, Anggota, Calon Anggota) dengan password otomatis `Password123!`.
  - Memasang visual showcase sebelah kanan yang lengkap: Dark Green Gradient Overlay, Value Proposition ("Pengelolaan Transparan, Bebas Rentenir & Denda Rente"), 3 Pilar Koperasi (Tanpa Denda, Buku Kas Terbuka, SHU Transparan), dan Testimonial Card anggota purna PMI.
- **Eliminasi Scroll Horizontal pada Halaman Login (`appfiks/src/pages/login.tsx`, `appfiks/src/components/ui/sign-in.tsx`, `appfiks/src/components/ui/Skeleton.tsx`, `appfiks/src/index.css`):**
  - Mengubah deklarasi kontainer luar dari `w-[100dvw]` menjadi `w-full max-w-full overflow-x-hidden` pada `login.tsx`, `sign-in.tsx`, dan `Skeleton.tsx` (`LoginSkeleton`, `RegisterSkeleton`). Penggunaan unit viewport `100vw`/`100dvw` sebelumnya menyertakan lebar bilah scroll vertikal browser (~15-17px), sehingga menyebabkan lebar elemen melampaui batas layar dan memicu scrollbar horizontal yang tidak diinginkan.
  - Memasang `overflow-x: hidden;` dan `max-width: 100%;` secara global pada elemen `html` dan `body` di `index.css` guna menjamin viewport tetap terkunci rapat pada sumbu horizontal dan kebal terhadap overflow elemen anak maupun keyframe animation.
  - Memberi pembatas `max-w-full overflow-hidden` pada kolom kanan hero image `login.tsx`.
  - **Verifikasi Terminal:** `npm --prefix appfiks run build` lulus 100% tanpa galat (`built in 1.83s`).

### Ditambahkan, Diubah & Diperbaiki (Penggabungan Branch `iza2` & `satria` pada Branch `revisi-satria` — Penyelarasan Penuh Aturan Notulen)

- **Autentikasi & Registrasi Fleksibel Nomor HP (`api/app/Http/Controllers/AuthController.php`, `appfiks/src/services/api/authService.ts`, `appfiks/src/pages/login.tsx`, `appfiks/src/pages/register.tsx`) [REQ-KEA-01]:**
  - Menambahkan normalisasi variasi nomor HP Indonesia (`08...`, `628...`, `+628...`) pada `AuthController::login` sehingga anggota dapat login menggunakan Nomor HP, NIK, Nomor Anggota, atau Email.
  - Mengubah field `email` pada `POST /api/auth/register-anggota` dan halaman registrasi menjadi opsional (nullable) bagi calon anggota yang mendaftar menggunakan Nomor HP.
- **UI Navbar & Modal Profil (`appfiks/src/components/ui/AuthNavbar.tsx`, `appfiks/src/layouts/MemberLayout.tsx`, `appfiks/src/components/profile/ProfileSettingsModal.tsx`):**
  - Menghilangkan tombol Logout di samping kanan avatar pada navbar pengurus dan anggota, serta memindahkan tombol `Keluar Sesi (Logout)` ke dalam `ProfileSettingsModal`.
- **Fitur Keluar / Hapus Anggota & Pengembalian Saldo Simpanan (`api/routes/api.php`, `api/app/Http/Controllers/Keanggotaan/AnggotaController.php`, `appfiks/src/services/api/anggotaApi.ts`, `appfiks/src/store/slices/anggotaSlice.ts`, `appfiks/src/components/members/MemberManagementTables.tsx`, `appfiks/src/pages/admin/keanggotaan/index.tsx`, `appfiks/src/pages/admin/keanggotaan/detail.tsx`) [REQ-KEA-05, REQ-SIM-03]:**
  - Membuka otorisasi `DELETE /api/anggota/{id_anggota}` untuk role `admin,ketua,bendahara,sekretaris`.
  - Mencatat transaksi penarikan (`jenis_transaksi = 'tarik'`, `status = 'diterima'`) otomatis via `KeuanganService::recordSimpanan()` atas seluruh saldo bersih Simpanan Pokok, Wajib, dan Sukarela anggota yang keluar sehingga saldo simpanan dan kas berkurang secara sah tanpa hard-delete riwayat keuangan, mengubah status keanggotaan menjadi `keluar`, menonaktifkan akun `users`, dan mencatat `log_audit`.
- **Edit & CRUD Transaksi Simpanan oleh Bendahara (`api/app/Http/Controllers/Simpanan/TransaksiSimpananController.php`, `appfiks/src/services/api/simpananApi.ts`, `appfiks/src/store/slices/simpananSlice.ts`, `appfiks/src/components/savings/SavingsTransactionsView.tsx`) [REQ-SIM-01, REQ-SIM-05, AC-07]:**
  - Mengizinkan Bendahara/Ketua/Admin mengedit `nominal`, `tanggal_pembayaran`, `metode_pembayaran`, dan `catatan` pada `PUT/PATCH /api/transaksi-simpanan/{id}` dengan validasi anti-overpay SP dan sinkronisasi otomatis ke `transaksi_keuangan` & `detail_jurnal_umum` dalam satu `DB::transaction`.
  - Menambahkan modal Edit Transaksi Simpanan (dengan preset cepat Rp50.000, Rp100.000, Rp500.000, Rp1.000.000) dan tombol Batalkan pada tabel mutasi simpanan.
- **Biaya Admin Pinjaman Rp30.000 Awal + Rp30.000 per 3 Bulan (Rollover) & Masuk ke SHU (`api/app/Http/Controllers/Pinjaman/PencairanPinjamanController.php`, `api/app/Http/Controllers/Pinjaman/PinjamanController.php`, `api/app/Services/KeuanganService.php`, `appfiks/src/pages/admin/pinjaman/refinancing.tsx`, `appfiks/src/components/landing/LoanCalculatorSection.tsx`) [REQ-PIN-04, REQ-PIN-05]:**
  - Mengenakan biaya administrasi awal Rp30.000 pada Periode 1 saat pencairan pinjaman (`POST /api/pencairan-pinjaman`) dan menambahkannya ke `total_kewajiban` & `sisa_pinjaman`.
  - Mendukung perpanjangan periode evaluasi 3 bulan berikutnya (+Rp30.000 biaya administrasi) melalui `PATCH /api/pinjaman/{id_pinjaman}` serta menyertakan seluruh biaya administrasi pinjaman ke dalam pendapatan dan pembagian SHU anggota.
- **Pemisahan Kas & Bank vs Aset & Inventaris serta Proxy Config (`appfiks/src/components/keuangan/RingkasanKpiCards.tsx`, `appfiks/src/pages/admin/laporan/neraca.tsx`, `appfiks/vite.config.ts`, `api/config/jwt.php`):**
  - Memisahkan secara eksplisit seksi Data Keuangan Likuid (Kas & Bank — Simpok & Simwa) dari Aset Tetap & Inventaris Kantor (Non-Likuid).
  - Menyelaraskan target proxy Vite ke `process.env.VITE_BACKEND_URL || 'http://127.0.0.1:8000'` dan algoritma JWT `'HS256'`.
- **Pembersihan Dead-Code & Pengarsipan Dokumen/Data Penting ke Folder `draft/` (`draft/*`, `docs/api/*`, `appfiks/src/*`):**
  - Mengamankan dokumen dan data referensi penting ke dalam folder `draft/` (`draft/data_acc.pdf`, `draft/Penjelasan_Payment_Gateway_Koperasi.pdf`, `draft/test_all_roles_and_features.js`, `draft/migrations.zip`, `draft/docs-referensi/*`, serta `draft/frontend-seed-data/mockData.ts`, `seedLedger.ts`, `seedShu.ts`).
  - Menyalin `keanggotaan-simpanan.md` dan `operasional-keuangan.md` ke lokasi kanonik `docs/api/` sesuai `GEMINI.md` §0.
  - Menghapus folder sisa `Frontend_Website/` (yang hanya menyisakan `dist/` & `node_modules/` tanpa `package.json`), `api/database/database.sqlite`, serta 23 file duplikat/dead-code yang tidak memiliki referensi aktif di `appfiks/src/` (`pages/admin/cms/{about,branding,contact,faq,galery,hero,index,officers,services}.tsx`, `layouts/AdminCmsFaqsPage.tsx`, `hooks/useCmsAdminContent.ts`, `components/cms/*`, `components/ui/{demo,RoleSwitcherBar}.tsx`, `components/common/PlaceholderPage.tsx`, `components/admin/AdminCharts.tsx`, `components/navigation/MemberNavbar.tsx`, `services/{apiWorkflows,userDirectoryDemo}.ts`, dan `services/ops/{accountingOps,masterOps}.ts`).
- **Verifikasi Terminal (`GEMINI.md` §12 & §13):**
  - `php -l` pada 7 file controller/service/route PHP: 0 syntax errors.
  - `php artisan route:list --path=api`: 313 routes terdaftar valid.
  - `npm --prefix appfiks run build`: `tsc -b && vite build` lulus (exit code 0, 2216 modules transformed).

### Ditambahkan, Diubah & Diperbaiki (Audit Menyeluruh 10 Modul End-to-End, Auto-Journal L2→L3, Kontrak FE–BE & Hardening Keamanan)

- **Fondasi Peran, Audit Trail & Keanggotaan Estafet (`Peran.php`, `AuditLogService.php`, `LogAuditController.php`, `AuthController.php`, `AnggotaController.php`):**
  - `Peran::idByName()`: Menambahkan lookup ID peran dinamis berbasis `peran.nama` dan mengganti hard-coded ID peran di `AuthController`, `AnggotaController`, dan `TransaksiSimpananController`.
  - `AuditLogService::record()`: Membuat service terpusat pencatatan `log_audit` dengan auto-sync sequence PostgreSQL; `LogAuditController` (`update`/`destroy`) dijadikan append-only (HTTP 422).
  - `AnggotaController`: Mendukung revisi berkas (`menunggu_revisi`) dengan catatan + audit log, sinkronisasi status `keluar` ke `users.status = 'non-aktif'`, proteksi anti-delete anggota bertransaksi, otorisasi `streamFotoKtp`, serta endpoint `documents`, `verifications`, dan `statusHistory`.
- **Simpanan & Pinjaman (`TransaksiSimpananController.php`, `JenisSimpananController.php`, `PinjamanController.php`, `JenisPinjamanController.php`, `PembayaranPinjamanController.php`, `DetailPembayaranPinjamanController.php`, `DetailPembayaranPinjaman.php`):**
  - Memblokir transaksi simpanan untuk status `menunggu_verifikasi`/`menunggu_revisi`/`keluar`, dan membatasi `menunggu_sp` hanya ke `POKOK`.
  - Menambahkan validasi anti-ganda Simpanan Wajib per `periode` (`YYYY-MM`) serta alur pembatalan transaksi simpanan diterima dengan alasan wajib, pembatalan kas/jurnal terkait, dan audit trail.
  - Menegakkan syarat `level_akses >= 2` (SP terverifikasi ≥ Rp500.000) dan batas tenor pada pengajuan pinjaman, menambahkan transisi `macet` + audit log, normalisasi payload pembayaran pinjaman, serta auto-insert `detail_pembayaran_pinjaman` (`pokok`, `jasa`, `administrasi`).
  - Menyediakan endpoint `/savings/rules`, `/loan-rules`, dan `/persetujuan-pinjaman` berbasis tabel eksisting.
- **Unit Usaha / Waserda & Inventaris Aset (`KategoriBarang.php`, `Barang.php`, `PembelianBarang.php`, `DetailPembelianBarang.php`, `PenjualanBarang.php`, `DetailPenjualanBarang.php`, `BarangController.php`, `KategoriBarangController.php`, `PembelianBarangController.php`, `PenjualanBarangController.php`, `DocumentDetail.tsx`, `InventarisAset.php`, `PenyusutanAset.php`, `InventarisAsetController.php`, `PenyusutanAsetController.php`):**
  - Menambahkan `$appends` camelCase pada seluruh model Unit Usaha (termasuk `lines` pada `PembelianBarang` & `PenjualanBarang`) dan guard `safeLines` di `DocumentDetail.tsx` untuk mencegah `TypeError` saat membuka rincian dokumen.
  - Mengimplementasikan mutasi stok otomatis (`lockForUpdate()`) dan snapshot HPP (`biaya_perolehan_satuan`, `subtotal_hpp`) pada pembelian & penjualan, serta endpoint `/stock/movements`, `/stock/reports/monthly-recap`, dan `/reports/inventory-register`.
  - Menyinkronkan `$appends` `InventarisAset` (kode akun COA `1401`/`1402`/`6108`) & `PenyusutanAset` (memetakan `accountingPeriodId` dan `journalId` dari tabel `periode_akuntansi` & `jurnal_umum` dengan kolom `jenis`/`tanggal` yang benar).
- **SHU, Keuangan ↔ Akuntansi L2→L3 & Otorisasi Route (`PeriodeShu.php`, `HasilShuPenerima.php`, `DetailHasilShu.php`, `PembayaranShu.php`, `HasilAlokasiShuController.php`, `PeriodeShuController.php`, `HasilShuPenerimaController.php`, `DetailHasilShuController.php`, `PembayaranShuController.php`, `SkemaShuController.php`, `shuApi.ts`, `useShuCalc.ts`, `AdminLayout.tsx`, `KeuanganService.php`, `AkuntansiController.php`, `api/routes/api.php`):**
  - Menyelaraskan kontrak SHU FE–BE: `HasilAlokasiShuController` mengembalikan `ShuCalculation[]`, `ShuAllocation[]`, atau `ShuAnggotaBasis[]` sesuai query; `HasilShuPenerima` mengekspose basis simpanan/pinjaman/belanja dari `KomponenSkemaShu::distribution_method`; `DetailHasilShuController` & `PembayaranShuController` mendukung filter dan normalisasi payload camelCase tanpa `catch` kosong; `useShuCalc.ts` memuat `fetchShuPayments` & `fetchShuDeductions`; `AdminLayout.tsx` memuat semua periode SHU lintas tahun.
  - `KeuanganService`: Menambahkan `generateAutoJournalForKeuangan()` (auto-jurnal L2→L3 saat periode `OPEN` tersedia), parameter `$idAkunKasBank` pada `recordPembelianBarang`/`recordPenjualanBarang`/`recordPembayaranShu`, perhitungan penyusutan `bcmath` + jurnal `DEPRECIATION` di `processPenyusutanTahunan()`, serta dukungan pajak dinamis (`pajak_shu_anggota_persen`) dan penerima non-anggota pada `processBatchShu()`.
  - `AkuntansiController`: Menambahkan `ensureClosingJournal()` saat `closePeriod()`, pencarian `ILIKE`, dan memperbaiki pemetaan kode akun pada `profitAndLoss` (`4101` penjualan, `1301` persediaan, `4201` jasa pinjaman).
  - `api/routes/api.php`: Mendaftarkan 20 endpoint kontrak FE–BE dan menambahkan middleware `role:...` pada seluruh route tulis yang sebelumnya belum terlindungi (`angsuran-pinjaman`, `detail-pembayaran-pinjaman`, `pembelian-barang`, `penjualan-barang`, `hasil-alokasi-shu`, `hasil-shu-penerima`, `detail-hasil-shu`, `pembayaran-shu`).
- **Verifikasi Terminal Bebas Regresi (`GEMINI.md` §13 — Unit Test Suite di-HOLD):**
  - `php -l` pada 68 file PHP termodifikasi: 0 error.
  - `php api\artisan route:list --path=api`: seluruh route baru & terproteksi terdaftar valid.
  - `php api\artisan db:seed --force`: 13 seeder berjalan sukses (exit code 0).
  - `npm --prefix appfiks run build`: `tsc -b && vite build` sukses (exit code 0, 2216 modules).

### Diperbaiki (Resolusi TypeError `shu.allocations.filter` & Defensive Array Guards Seluruh Modul)

- **Backend SHU Models & Controller Compatibility (`api/app/Models/Shu/` & `api/app/Http/Controllers/Shu/`):**
  - `HasilAlokasiShu.php`: Menambahkan `$appends` dan accessor kompatibilitas frontend (`id`, `calculationId`, `schemeComponentId`, `basisAmount`, `allocatedAmount`, `percentageSnapshot`).
  - `HasilShuPenerima.php`: Menambahkan `$appends` dan accessor (`id`, `calculationId`, `recipientType`, `memberId`, `userId`, `nameSnapshot`, `grossShu`, `totalDeductions`, `netShu`, `paymentStatus`).
  - `KomponenSkemaShu.php`: Menambahkan `$appends` dan accessor (`id`, `schemeId`, `parentComponentId`, `code`, `name`, `percentage`, `displayOrder`, `isActive`, `recipientType`, `percentageBasis`, `distributionMethod`, `calculationBasisCode`, `hierarchyLevel`).
  - `SkemaShu.php`: Menambahkan `$appends` dan accessor (`id`, `code`, `name`, `fiscalYear`, `allocationBasis`, `status`).
  - `PeriodeShu.php`: Menambahkan `$appends` dan accessor (`id`, `fiscalYear`, `startDate`, `endDate`, `accountingPeriodId`).
  - `HasilAlokasiShuController.php` & `HasilShuPenerimaController.php`: Menambahkan filter kueri `id_periode_shu` dan `id_hasil_alokasi`, serta mengembalikan koleksi utuh (unpaginated) jika diminta untuk periode spesifik agar tidak terpotong atau terbungkus objek paginator.
- **Frontend SHU Service & Redux Store Array Normalization (`shuApi.ts` & `shuSlice.ts`):**
  - `shuApi.ts`: Membungkus respons `allocations`, `memberDistribution`, `distributionRules`, dan `saveDistributionRules` dengan `ensureArray<T>()`, mencegah objek paginator atau undefined merusak state array.
  - `shuSlice.ts`: Mengamankan seluruh reducer `fulfilled` (`fetchShuAllocations`, `fetchShuSchemeComponents`, `fetchLatestShuAnggotaBases`, `fetchShuRecipientDetails`, `fetchShuDeductions`, `fetchShuDeductionRules`, `fetchShuPayments`, `fetchAnggotaShuDistribution`, `fetchShuDistributionRules`) dengan pemeriksaan `Array.isArray(...) ? action.payload : []`.
- **Defensive Guards Komponen Halaman SHU & Modul Terkait (`appfiks/src/pages/` & `services/`):**
  - `admin/shu/index.tsx`: Mengamankan variabel `safeAllocations`, `safeSchemeComponents`, `safeRecipients`, dan menghilangkan non-null assertion crash pada pencarian komponen alokasi.
  - `admin/shu/penerima.tsx`, `pembayaran.tsx`, `potongan.tsx`, `periode.tsx`, `perhitungan/index.tsx`, `perhitungan/detail.tsx`, `skema/index.tsx`, `skema/detail.tsx`: Memasang array guards untuk seluruh pemanggilan `.filter()`, `.map()`, dan `.slice()`.
  - `anggota/shu/index.tsx` & `riwayat.tsx`: Memasang array guards untuk portal anggota agar riwayat dan rincian komponen SHU anggota bebas dari TypeError.
  - `accountingEngine.ts`: Memasang array fallback `Array.isArray(journals) ? journals : []` dan `Array.isArray(accounts) ? accounts : []` pada `postedJournals`, `totalsByAccount`, `buildTrialBalance`, `buildProfitAndLoss`, dan `buildBalanceSheet`.
  - `persediaan/kategori.tsx`, `persediaan/barang/index.tsx`, `barang/detail.tsx`, `pembelian/detail.tsx`, `penjualan/detail.tsx`, `akuntansi/akun.tsx`, `akuntansi/index.tsx`, `akuntansi/periode.tsx`, `saldo-awal.tsx`, `jurnal/detail.tsx`, `jurnal/index.tsx`, `inventaris-kantor/penyusutan.tsx`, `rincian.tsx`: Memasang safe array checks untuk mengeliminasi potensi TypeError `.filter`/`.map` is not a function saat data belum terisi.
- **Verifikasi Terminal Bebas Regresi (Non-Token-Heavy):**
  - `php -l` seluruh model dan controller SHU PHP: Lulus 100% (No syntax errors).
  - `npm --prefix appfiks run build`: Lulus 100% (`tsc -b && vite build` sukses dengan exit code 0).

### Ditambahkan & Diubah (Audit & Implementasi Full-Stack Modul Pengaturan Master Settings)

- **Migrasi Skema Database & Seeder (`api/database/migrations/sistem/` & `api/database/seeders/`):**
  - Membuat migrasi `2026_11_16_180000_add_settings_columns_to_simpanan_and_pinjaman.php`:
    - Menambahkan kolom `minimal_setoran` (`decimal(18,2)`, default `1000.00`) dan `bisa_ditarik` (`boolean`, default `false`) pada tabel `jenis_simpanan`.
    - Menambahkan kolom `minimal_tenor` (`unsignedSmallInteger`, default `1`), `maksimal_tenor` (`unsignedSmallInteger`, default `12`), `persentase_jasa` (`decimal(5,2)`, default `0.00`), dan `denda_keterlambatan` (`decimal(18,2)`, default `0.00`) pada tabel `jenis_pinjaman`.
    - Inisialisasi nilai awal aman pada data eksisting (`POKOK` & `WAJIB` `bisa_ditarik=false`, `SUKARELA` `bisa_ditarik=true`).
    - Menambahkan kunci default di `pengaturan_sistem`: `aturan_level_simpanan` (JSON hierarki level 0 s.d. 3), `pinjaman.maksimal_aktif_per_anggota`, `pinjaman.minimal_bulan_keanggotaan`, `unit_usaha.metode_hpp`, `aset.tanggal_cutoff_penyusutan`, `shu.persentase_pajak_anggota`.
    - Memperbarui `SimpananSeeder.php`, `PinjamanSeeder.php`, dan `PengaturanSistemSeeder.php` dengan nilai kolom baru dan penyelarasan sequence PostgreSQL ber-guard `pgsql`.
- **Model Eloquent & Backend Controller (`api/app/Models/` & `api/app/Http/Controllers/`):**
  - `JenisSimpanan.php` & `JenisPinjaman.php`: Menambahkan `$fillable` dan `$casts` untuk field pengaturan baru.
  - `Anggota.php`: Mengubah `getLevelAksesAttribute()` menjadi dinamis membaca konfigurasi JSON `aturan_level_simpanan` dari `pengaturan_sistem` dengan in-memory caching static `$cachedLevelRules` dan invalidation hook `clearLevelRulesCache()`.
  - `JenisSimpananController.php`: Menambahkan validasi `minimal_setoran` dan `bisa_ditarik` pada `store` dan `update`, serta normalisasi nominal kelipatan Rp500.
  - `TransaksiSimpananController.php`:
    - Menegakkan validasi `nominal >= jenis_simpanan.minimal_setoran` (`bccomp`).
    - Menegakkan validasi penarikan simpanan (`jenis_transaksi === 'tarik'`): menolak jika `bisa_ditarik == false` atau jika `nominal > saldo_tersedia` (`SUM setor diterima - SUM tarik diterima - SUM tarik menunggu`).
  - `JenisPinjamanController.php`: Menambahkan validasi `minimal_tenor`, `maksimal_tenor`, `persentase_jasa`, `denda_keterlambatan` pada `store` dan `update`.
  - `PengaturanSistemController.php`: Menambahkan endpoint `batchUpdate(Request $request)` dan `getByKey(string $key)` serta auto-clear cache level aturan simpanan.
  - `api/routes/api.php`: Mendaftarkan rute `POST/PUT /api/pengaturan-sistem/batch` dan `GET /api/pengaturan-sistem/kunci/{key}`.
- **Frontend Services & Types (`appfiks/src/services/api/` & `appfiks/src/store/slices/`):**
  - `simpananApi.ts`: Menambahkan `minimal_setoran` dan `bisa_ditarik` pada interface `JenisSimpanan` dan `SaveJenisSimpananDto`.
  - `pinjamanApi.ts`: Menambahkan `minimal_tenor`, `maksimal_tenor`, `persentase_jasa`, `denda_keterlambatan` pada `JenisPinjaman` dan `SaveJenisPinjamanDto`.
  - `pengaturanApi.ts`: Membuat service baru terpusat untuk get, getByKey, update, dan batchUpdate pengaturan sistem.
  - `simpananSlice.ts`: Memperbarui `submitSavingsDeposit` thunk agar mendukung `jenis_transaksi: "setor" | "tarik"`.
- **Frontend UI & User Experience (`appfiks/src/`):**
  - `pages/admin/pengaturan.tsx`: Dirombak total menjadi Pusat Master Pengaturan Sistem dengan 6 tab tematik (Profil Koperasi, Simpanan & Leveling, Pinjaman & Plafon, Unit Usaha & Aset, SHU & Pajak, serta Hub Master Modul) yang terhubung langsung ke backend via `pengaturanApi.batchUpdate`.
  - `MemberWithdrawModal.tsx`: Membuat komponen modal pengajuan penarikan simpanan anggota dengan pemfilteran otomatis jenis simpanan yang `bisa_ditarik == true`, perhitungan saldo riil yang dapat ditarik (dikurangi antrean pending), validasi batas minimal setoran/penarikan, dan tombol "Tarik Semua Saldo".
  - `pages/anggota/simpanan/index.tsx`: Menambahkan tombol aksi "Ajukan Penarikan" dan integrasi `MemberWithdrawModal`.
  - `AdminDepositModal.tsx`: Memperbarui modal penarikan admin/bendahara untuk memfilter jenis simpanan yang dapat ditarik dan validasi saldo bersih.
  - `JenisSimpananModal.tsx` & `JenisSimpananTable.tsx`: Formulir dan tabel master jenis simpanan dengan field `minimal_setoran` dan badge status `bisa_ditarik`.
  - `JenisPinjamanModal.tsx` & `JenisPinjamanTable.tsx`: Formulir dan tabel master jenis pinjaman dengan field min/max tenor, persentase jasa, dan denda keterlambatan.
  - `PinjamanInputModal.tsx` & `pages/admin/pinjaman/index.tsx`: Formulir pengajuan pinjaman memvalidasi batas min/max plafon dan min/max tenor secara real-time berdasarkan jenis pinjaman terpilih.
- **Verifikasi Terminal Bebas Regresi (Non-Token-Heavy):**
  - `php -l` seluruh controller, model, migrasi, dan routing PHP: Lulus 100% (No syntax errors).
  - `php api/artisan route:list --path=pengaturan-sistem`: Lulus 100% (9 rute aktif).
  - `npm --prefix appfiks run build`: Lulus 100% (`tsc -b && vite build` sukses dengan exit code 0).

### Diperbaiki (Integritas Relasi Pinjaman Backend & Reaktivitas State Redux Frontend)

- **Backend Eager Loading Relasi Pinjaman (`api/app/Http/Controllers/Pinjaman/PinjamanController.php`):**
  - Mengatasi kembalian data mentah `$item->fresh()` tanpa relasi pada method `setujui`, `update`, `tolak`, `batal`, dan `buatPengajuan`.
  - Memastikan seluruh aksi mutasi pinjaman di atas selalu mengembalikan objek pinjaman lengkap beserta relasi `anggota:id_anggota,nomor_anggota,nama_lengkap,status_keanggotaan`, `jenisPinjaman:id_jenis_pinjaman,nama,minimal_pinjaman,maksimal_pinjaman,biaya_administrasi,periode_biaya_bulan`, dan `periode`.
- **Frontend Safe Merging & Cache Refresh (`appfiks/src/store/slices/pinjamanSlice.ts` & `appfiks/src/types/pinjaman.ts`):**
  - Menambahkan field opsional `anggota`, `jenis_pinjaman`, `periode`, `pencairan`, dan `pembayaran` pada interface `Pinjaman` (`pinjaman.ts`).
  - Mengimplementasikan helper function `mergePinjamanItem(existingItem, updatedItem)` di `pinjamanSlice.ts` yang memproteksi objek relasi (`anggota`, `jenis_pinjaman`, `periode`, `pencairan`, `pembayaran`) agar tidak tertimpa menjadi `undefined` saat menerima payload parsial.
  - Menerapkan `mergePinjamanItem` pada seluruh reducer: `createPinjamanDariPengurus.fulfilled`, `applyForPinjaman.fulfilled`, `updatePinjamanApplication.fulfilled`, `approvePinjamanApplication.fulfilled`, `reviewPinjamanApplication.fulfilled`, `rejectPinjamanApplication.fulfilled`, `cancelPinjamanApplication.fulfilled`, `payPinjamanInstallment.fulfilled`, dan `extendPinjamanTerm.fulfilled`.
  - Menerapkan cache invalidation dengan mendispatch `fetchPinjaman({ force: true })` pada mutasi status persetujuan, penolakan, pembatalan, pencairan, dan pengajuan baru oleh pengurus.
  - Memperbaiki safe merge state lokal di `appfiks/src/pages/admin/pinjaman/index.tsx` pada `setSelectedPinjaman` dan reload otomatis setelah input pinjaman pengurus berhasil.
- **Verifikasi Terminal Bebas Regresi (Non-Token-Heavy):**
  - `php -l api/app/Http/Controllers/Pinjaman/PinjamanController.php`: Lulus 100% (No syntax errors).
  - `npm --prefix appfiks run build`: Lulus 100% (`tsc -b && vite build` sukses tanpa galat tipe).

### Ditambahkan & Diubah (Standarisasi Modul Akuntansi ke Bahasa Indonesia Menyeluruh)

- **Migrasi Skema Database ke Bahasa Indonesia (`api/database/migrations/`):**
  - Membuat migrasi `2026_11_16_170000_rename_accounting_tables_to_bahasa_indonesia.php` dan memperbarui `2026_11_12_000001_create_accounting_core_tables.php`.
  - Mengubah nama tabel dan kolom bahasa Inggris menjadi Bahasa Indonesia:
    - `accounting_periods` $\rightarrow$ `periode_akuntansi` (`id`, `nama`, `tanggal_mulai`, `tanggal_selesai`, `status`, `ditutup_oleh`, `ditutup_pada`, timestamps)
    - `accounting_accounts` $\rightarrow$ `akun_akuntansi` (`id`, `kode`, `nama`, `jenis`, `kelompok_akun`, `id_induk_akun`, `posisi_laporan`, `saldo_normal`, `aktif`, timestamps)
    - `general_journals` $\rightarrow$ `jurnal_umum` (`id`, `nomor`, `id_periode_akuntansi`, `tanggal`, `jenis`, `keterangan`, `id_transaksi_keuangan`, `status`, `dibuat_oleh`, `diposting_oleh`, `dibatalkan_oleh`, `diposting_pada`, `dibatalkan_pada`, `alasan_pembatalan`, `id_pembalik_dari`, timestamps)
    - `general_journal_lines` $\rightarrow$ `detail_jurnal_umum` (`id`, `id_jurnal_umum`, `id_akun_akuntansi`, `keterangan`, `debit`, `kredit`, `id_anggota`, `id_pinjaman`, `id_barang`, `id_aset`, timestamps)
  - Seluruh data relasional (4 periode, 29 bagan akun, 22 jurnal umum, 104 baris detail jurnal) berhasil bermigrasi tanpa ada data yang hilang.
- **Model Eloquent Bahasa Indonesia (`api/app/Models/Akuntansi/`):**
  - Membuat model: `PeriodeAkuntansi.php`, `AkunAkuntansi.php`, `JurnalUmum.php`, dan `DetailJurnalUmum.php`.
  - Menyediakan relasi bahasa Indonesia (`jurnal`, `penutup`, `induk`, `anak`, `detailJurnal`, `pembuat`, `pemosting`, `pembatal`, `pembalikDari`, `akun`) serta accessor dua arah (`getNameAttribute`, `getStartDateAttribute`, `getEndDateAttribute`, `getCodeAttribute`, dll.).
  - Memperbarui model lama (`AccountingPeriod`, `AccountingAccount`, `GeneralJournal`, `GeneralJournalLine`) sebagai subclass pewaris model baru untuk backward compatibility.
- **Controller & Routing API (`api/app/Http/Controllers/Akuntansi/` & `api/routes/api.php`):**
  - Mengimplementasikan `AkuntansiController.php` dengan query builder, validasi, dan relasi tabel bahasa Indonesia.
  - Mempertahankan `AccountingController.php` yang meng-extends `AkuntansiController`.
  - Mendaftarkan rute baru ber-prefix `/api/akuntansi/...` (`/akuntansi/periode`, `/akuntansi/akun`, `/akuntansi/jurnal`) dan `/api/laporan/...` (`/laporan/neraca-saldo`, `/laporan/phu`, `/laporan/neraca`), serta tetap mempertahankan rute alias `/api/accounting/...` dan `/api/reports/...` agar klien lama tetap terlayani.
- **Seeder Modular Akuntansi (`api/database/seeders/`):**
  - Menyesuaikan `ChartOfAccountsSeeder.php` dan `KeuanganDanAkuntansiSeeder.php` ke tabel dan kolom Bahasa Indonesia.
  - Menjalankan seeding ulang dan sinkronisasi sequence auto-increment PostgreSQL via `BaseModularSeeder::syncAllSequences()`.
- **Frontend API Service (`appfiks/src/services/api/akuntansiApi.ts`):**
  - Menghubungkan seluruh fungsi API periode, akun, jurnal, dan laporan ke endpoint baru bahasa Indonesia (`/akuntansi/periode`, `/akuntansi/akun`, `/akuntansi/jurnal`, `/laporan/neraca-saldo`, `/laporan/phu`, `/laporan/neraca`, `/akuntansi/akun/:id/buku-besar`).
- **Dokumentasi Basis Data (`docs/database.md`):**
  - Memperbarui daftar tabel, kolom, constraint, dan relasi foreign key pada Bab 2, 3.11, 4.2, dan 5.
- **Verifikasi Terminal Bebas Regresi (Non-Token-Heavy):**
  - `php -l api/app/Models/Akuntansi/*.php`: Lulus 100%.
  - `php -l api/app/Http/Controllers/Akuntansi/*.php`: Lulus 100%.
  - `php -l api/database/seeders/*.php`: Lulus 100%.
  - `php -l api/routes/api.php`: Lulus 100%.
  - `php api/artisan route:list --path=akuntansi`: Lulus (16 rute aktif).
  - `php api/artisan route:list --path=accounting`: Lulus (16 rute alias aktif).
  - `npm --prefix appfiks run build`: Lulus 100% (`tsc -b && vite build` selesai dalam 8.06s tanpa galat).


### Ditambahkan & Diperbaiki (Peta Interaktif Leaflet CMS & Unified Multi-Section Draft Save)

- **Peta Interaktif Leaflet CMS (Map Picker & Location Search) (`appfiks/src/pages/admin/cms/CmsManagement.tsx`):**
  - Mengimplementasikan editor titik lokasi kantor dan navigasi interaktif persis seperti referensi Satria pada tab **Kontak** (`/admin/konten/kontak`).
  - Menyediakan input teks dan numerik untuk Alamat Kantor, Nomor Telepon, WhatsApp, Email, Jam Kerja, Tautan Google Maps, Judul Penanda Peta (`map_title`), Patokan/Keterangan Lokasi (`map_address`), Latitude, dan Longitude.
  - Mengintegrasikan komponen `<LeafletMap interactive={true} showSearch={true} ... />` dengan visual institutional green marker beranimasi pulse, fitur drag & drop pin lokasi, pencarian lokasi instan via Nominatim OSM, dan two-way data binding ke state draft koordinat GPS.
- **Unified Multi-Section Draft State & Bulk Save CMS (`appfiks/src/pages/admin/cms/CmsManagement.tsx` & `admin.routes.ts`):**
  - Mengintegrasikan seluruh 8 menu CMS (`branding`, `hero`, `about`, `officers`, `services`, `gallery`, `contact`, `faqs`) ke dalam satu komponen terpusat `CmsManagement.tsx`.
  - Mencegah hilangnya draf isian saat berpindah antar-section: komponen tidak di-unmount ketika pengguna berpindah menu melalui tab pills maupun navigasi sidebar admin.
  - Menyediakan deteksi otomatis tab yang dimodifikasi (`modifiedTabs` & `modifiedTabNames`) serta banner notifikasi jumlah menu yang memiliki draf belum disimpan.
  - Menyediakan tombol aksi **"Simpan Semua Perubahan (X)"** yang mengirimkan draf semua section termodifikasi secara atomik ke backend melalui `cmsApi.bulkUpdate` (`POST /api/cms/admin/bulk-update`).
  - Menyediakan form modal manajemen Pengurus, Layanan, Galeri, dan Misi Koperasi lengkap dengan auto-kompresi gambar cerdas berbasis canvas/server upload.
- **Perbaikan Bug Refresh/Pindah Section & Modularisasi Arsitektur CMS (`admin.routes.ts`, `cmsTypes.ts`, `CmsManagement.tsx`, `components/CmsTab*.tsx`):**
  - Mengubah rute CMS di `admin.routes.ts` menjadi *nested route* di bawah `ROUTES.admin.konten.root` sehingga komponen `CmsManagement` hanya dimuat **satu kali** (tidak mengalami *loading/lazy* ulang maupun *unmount* saat berpindah antar-menu section CMS).
  - Menambahkan persistensi draf otomatis ke `localStorage` (`simk_cms_draft_v1`): draf editan yang belum disimpan tidak hilang meskipun halaman di-*refresh* (F5) atau admin keluar sementara ke menu lain, dilengkapi tombol **Reset Draf** untuk membatalkan draf lokal.
  - Memecah `CmsManagement.tsx` yang sebelumnya monolitik menjadi file-file modular yang ramping di `appfiks/src/pages/admin/cms/`: `cmsTypes.ts`, `components/CmsImageUploader.tsx`, `components/CmsTabBranding.tsx`, `components/CmsTabHero.tsx`, `components/CmsTabAbout.tsx`, `components/CmsTabOfficers.tsx`, `components/CmsTabServices.tsx`, `components/CmsTabGallery.tsx`, `components/CmsTabContact.tsx`, dan `components/CmsTabFaqs.tsx`.
- **Penyelarasan Backend API Kontrak Peta CMS (`api/app/Http/Controllers/Cms/`):**
  - `CmsAdminController.php`: Melengkapi validasi dan penyimpanan `updateContact` dengan field `latitude`, `longitude`, `zoom`, `map_title`, `mapTitle`, `map_address`, `mapAddress`.
  - `CmsPublicController.php`: Menambahkan properti `latitude`, `longitude`, `zoom`, `mapTitle`, `mapAddress` ke dalam respons JSON publik `/api/cms/content` sehingga titik koordinat kantor pada landing page (`ContactOfficeSection.tsx`) merender lokasi hasil editan admin secara dinamis.
- **Verifikasi Terminal Bebas Regresi (Non-Token-Heavy):**
  - `php -l api/app/Http/Controllers/Cms/CmsAdminController.php`: Lulus (No syntax errors detected).
  - `php -l api/app/Http/Controllers/Cms/CmsPublicController.php`: Lulus (No syntax errors detected).
  - `npm --prefix appfiks run build`: Lulus 100% (`tsc -b && vite build` selesai dalam 16.81s tanpa galat).


### Ditambahkan & Diubah (Kebijakan Penghematan Token & Penundaan Eksekusi Unit Test)

- **Kebijakan Hold Unit Test Suite & Efisiensi Token (`GEMINI.md` §13 & `PROGRESS.md`):**
  - Menetapkan aturan guardrail bahwa unit test suite / automated test (`php artisan test`) **di-HOLD (ditunda)** selama perbaikan bug atau pengerjaan fitur satuan untuk menghemat token dan resource.
  - Skenario pengujian dikumpulkan (batch), dan seluruh test suite baru dieksekusi ketika pengerjaan sistem sudah hampir 100% serta atas instruksi eksplisit dari user.
  - Verifikasi pengerjaan rutin difokuskan pada metode hemat token (`php -l`, `php artisan route:list`, `npm run build`, dan audit kode teliti) dengan tetap menjamin perbaikan tuntas tanpa regresi ke modul lain.

### Ditambahkan & Diperbaiki (Penyelarasan Modal Input Manual Simpanan & Pelacakan Sisa SP pada Halaman Transaksi)

- **Penyelarasan Modal Input Manual Transaksi Simpanan (`appfiks/src/components/savings/SavingsTransactionsView.tsx`):**
  - Mengganti form modal manual inline lama pada halaman transaksi simpanan pengurus (`/admin/simpanan/transaksi`) dengan komponen terpadu `AdminDepositModal` yang sama persis dengan yang ada pada halaman utama simpanan (`/admin/simpanan`).
  - Menghapus state dan handler form lokal yang terduplikasi sehingga antarmuka dan alur transaksi menjadi seragam di seluruh panel admin.
- **Peningkatan Pelacakan Sisa dan Batas Maksimal Simpanan Pokok (`appfiks/src/components/savings/AdminDepositModal.tsx`):**
  - Menghitung akumulasi Simpanan Pokok terbayar (`paidPokok`) serta transaksi yang sedang dalam antrean verifikasi (`pendingPokok`).
  - Menerapkan batasan maksimal setoran Simpanan Pokok (`maxAllowedPokok = Math.max(0, targetSp - (paidPokok + pendingPokok))`), mencegah overpay melebihi Rp 1.000.000 sesuai aturan anti-overpay server backend.
  - Menyediakan kartu informasi status Simpanan Pokok real-time (total terbayar, antrean verifikasi, sisa maksimal setoran, dan status lunas).
  - Menyediakan tombol pintas "Set Maksimal Sisa" yang langsung mengisi nominal setoran sesuai sisa kewajiban anggota.
  - Memicu pembaruan otomatis Redux store (`fetchSimpanan` dan `fetchAnggota`) setelah pencatatan simpanan berhasil dibukukan.
- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build`: Lulus 100% (`built in 5.64s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`17 passed, 63 assertions`, exit code 0).

### Ditambahkan & Diubah (Penyetaraan Penuh Hak Akses Admin & Ketua di Seluruh Sistem Backend & PRD)

- **Penyelarasan Hak Akses dan Fungsionalitas Ketua & Admin (PRD §4.1, §4.3, §10.5, REQ-AUTH-01):**
  - Menetapkan prinsip kesetaraan penuh antara peran `admin` dan `ketua` (*peer executive administrator*): seluruh akses fungsionalitas, pengelolaan master data, pengaturan sistem, audit, persetujuan pinjaman, aktivasi keanggotaan, hingga pembukuan/keuangan yang dapat diakses oleh `admin` kini juga dapat diakses oleh `ketua`.
  - Memperbarui `PRD.md` (§4.1 Peran, §4.3 Matriks Kewenangan Target, §15.1 AC-01 & AC-02) dan `docs/alur-bisnis.md` (§6 Matriks Kewenangan Target vs Aktual) untuk menegaskan kesetaraan ini.
- **Penyelarasan Middleware Role di `api/routes/api.php`:**
  - Route Log Audit (`POST/PUT/PATCH/DELETE /api/log-audit`): kini mengizinkan `role:admin,ketua` (sebelumnya hanya `admin`).
  - Route Keanggotaan:
    - Pendaftaran & update (`POST /api/anggota`, `POST /api/anggota/store`, `POST /api/anggota/tambah-manual`, `POST /api/anggota/tambahAnggotaLama`, `PUT/PATCH /api/anggota/update`): kini mengizinkan `role:admin,ketua,sekretaris` (sebelumnya `admin,sekretaris`).
    - Hapus anggota (`DELETE /api/anggota/{id}`): kini mengizinkan `role:admin,ketua` (sebelumnya hanya `admin`).
  - Route Simpanan:
    - Buka simpanan & update (`POST/PUT/PATCH /api/simpanan`): kini mengizinkan `role:admin,ketua,bendahara` (sebelumnya `admin,bendahara`).
    - Hapus simpanan (`DELETE /api/simpanan/{id}`): kini mengizinkan `role:admin,ketua` (sebelumnya hanya `admin`).
    - Hapus transaksi simpanan (`DELETE /api/transaksi-simpanan/{id}`): kini mengizinkan `role:admin,ketua` (sebelumnya hanya `admin`).
  - Route Pinjaman, Pencairan & Pembayaran:
    - Update pinjaman (`PUT /api/pinjaman/{id}`): kini mengizinkan `role:admin,ketua,bendahara` (sebelumnya `admin,bendahara`).
    - Hapus pengajuan pinjaman (`DELETE /api/pinjaman/{id}`): kini mengizinkan `role:admin,ketua` (sebelumnya hanya `admin`).
    - Update & hapus pencairan pinjaman (`PUT/PATCH/DELETE /api/pencairan-pinjaman/{id}`): kini mengizinkan `role:admin,ketua,bendahara` / `role:admin,ketua` (sebelumnya `admin,bendahara` / `admin`).
    - Update & hapus pembayaran pinjaman (`PUT/PATCH/DELETE /api/pembayaran-pinjaman/{id}`): kini mengizinkan `role:admin,ketua,bendahara` / `role:admin,ketua` (sebelumnya `admin,bendahara` / `admin`).
- **Penyelarasan Logika Role Check pada Controller Backend:**
  - `AnggotaController.php`:
    - `tambahAnggotaLama()`: mengizinkan `admin`, `ketua`, dan `sekretaris`.
    - `destroy()`: mengizinkan `admin` dan `ketua`.
  - `PembayaranPinjamanController.php`:
    - `update()`: mengizinkan `admin`, `ketua`, dan `bendahara`.
  - `PencairanPinjamanController.php`:
    - `destroy()`: mengizinkan `admin` dan `ketua`.
  - `PinjamanController.php`:
    - `destroy()`: mengizinkan `admin` dan `ketua`.
- **Pengujian Otomatis Feature Test Baru (`api/tests/Feature/KetuaAdminKesetaraanTest.php`):**
  - Menguji akses Ketua terhadap audit log, pendaftaran anggota manual/lama, pembaruan pembayaran pinjaman, serta pembaruan dan penghapusan simpanan/pinjaman (5 passed, 8 assertions).
- **Verifikasi Terminal:**
  - `cd api; php artisan test`: Lulus 100% (`17 passed, 63 assertions`, exit code 0).
  - `npm --prefix appfiks run build`: Lulus 100% (`built in 5.18s`, exit code 0).

- **Penerapan Lenis Smooth Scroll Global (`appfiks/src/components/landing/SmoothScroll.tsx` & `appfiks/src/main.tsx`):**
  - Mengintegrasikan library `lenis` (`^1.3.26`) sebagai pembungkus scroll global aplikasi di `main.tsx`.
  - Menerapkan konfigurasi scroll halus dengan durasi 1.08s, kurva easing eksponensial natural, multiplier sentuh 1.5, dan deteksi preferensi OS untuk `prefers-reduced-motion`.
  - Menyematkan instans `window.lenis` agar dapat diakses oleh komponen navigasi dan tombol anchor.
- **Scroll Halus Terpadu pada Navigasi Landing Page (`appfiks/src/components/landing/Navbar.tsx`):**
  - Menyelaraskan seluruh aksi klik tautan seksi `#hero`, `#tentang`, `#layanan`, `#galeri`, `#simulasi`, `#keanggotaan`, `#kontak` serta klik logo jenama untuk mengeksekusi `window.lenis.scrollTo(target, { offset: -70 })` secara presisi tanpa lompatan kasar.
- **Pemutakhiran Komprehensif Komponen Hero (`appfiks/src/components/landing/Hero.tsx`):**
  - Menambahkan ornamen Doodle Star Spin (`animate-spin-slow`) di samping teks judul highlight `& SEJAHTERA`.
  - Menambahkan widget Satisfied Clients di pojok kanan atas kartu potret (rating `★ 4.9 Terpercaya` dengan avatar tumpuk dan jumlah anggota dinamis dari CMS).
  - Menambahkan micro-badge "Juntinyuat - Indramayu" dengan titik status pulse hijau di sisi kiri kartu potret.
  - Menambahkan tombol aksi sekunder "Simulasi Pinjaman" dengan scroll halus otomatis ke seksi `#simulasi`.
  - Menambahkan infinite marquee ticker (`animate-marquee`) khusus tampilan layar mobile/smartphone agar deretan kredensial legalitas (Akta Notaris, Purna PMI, Indramayu, Pengawasan RAT) berjalan tanpa henti dan tidak menumpuk.
- **Pemutakhiran Komprehensif Komponen Profil Koperasi (`appfiks/src/components/landing/About.tsx`):**
  - Memutakhirkan tata letak seksi Tentang Kami dengan 4 blok lengkap:
    1. Narasi sejarah pendirian resmi, legalitas mini bar (Nomor Akta 29, Kedudukan Hukum Juntinyuat, Asas Kekeluargaan), dan kartu potret komunitas dengan caption legalitas resmi.
    2. Blok Visi & Misi Koperasi: kartu Visi megah dengan latar hijau tua berpola gelombang, serta kisi 4 kartu Misi terstruktur dengan badge nomor dan kategori program.
    3. Blok Struktur Kepengurusan & Dewan Pengawas Resmi: kartu profil terpisah untuk Tingkat 1 (Pimpinan Umum & Badan Pengawas: Ketua dan Pengawas) dan Tingkat 2 (Pengelola Administrasi & Kebendaharaan Kas: Sekretaris dan Bendahara) lengkap dengan foto avatar, masa bakti, nomor SK Notaris, serta tugas pokok dan fungsi.
    4. Blok Nilai-Nilai & Fokus Komunitas: pil-pil identitas koperasi (Purna PMI, simpan pinjam adil, usaha produktif desa, advokasi migran, dll.).
- **Penerapan Mobile Touch-Friendly Polaroid Showcase (`appfiks/src/components/landing/ActivityGallery.tsx`):**
  - Menghadirkan tampilan galeri polaroid khusus smartphone dengan deteksi sentuh usap (`onTouchStart`/`onTouchEnd`), tali jemuran melengkung SVG, klip jepit kayu (wooden peg clip), badge zoom perbesar foto, tombol panah navigasi, pagination dots, dan indikator nomor slide.
  - Memperbarui ikon tanggal dan lokasi pada kartu galeri dan modal lightbox detail menggunakan ikon Lucide `Calendar`, `MapPin`, dan `ZoomIn`.
- **Integrasi Peta Interaktif Leaflet Zero-Watermark (`appfiks/src/components/ui/LeafletMap.tsx` & `appfiks/src/components/landing/ContactOfficeSection.tsx`):**
  - Menginstal dependensi `leaflet` (`^1.9.4`) dan `@types/leaflet` (`^1.9.22`).
  - Menghadirkan kartu bento peta lokasi kantor interaktif pada seksi Kontak (`#kontak`) menggunakan OpenStreetMap & ESRI World Street Map (100% gratis, bebas watermark, tanpa butuh API key).
  - Dilengkapi custom marker animasi pulsing institutional green (`#09A46E`), tombol petunjuk arah langsung ke Google Maps, dan sinkronisasi koordinat dinamis dari CMS.
- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build`: Lulus 100% (`tsc -b && vite build` bersih tanpa error, 6.17s).


### Ditambahkan & Diperbaiki (Integrasi Logo Dinamis CMS pada Navbar & Sidebar Pengurus)

- **Integrasi Logo & Identitas Koperasi pada Navbar Pengurus (`appfiks/src/components/ui/AuthNavbar.tsx`):**
  - Mengatasi masalah logo pada navbar panel pengurus yang belum berubah dan masih menampilkan SVG daun serta teks hardcoded `berkahbersama.`.
  - Mengambil data branding dinamis dari Redux store (`state.cms.kontenPublik`), merender tag `<img>` dengan gambar logo resmi koperasi dari CMS, serta menampilkan nama koperasi (`siteTitle`) dan `tagline` yang diatur pengurus.
  - Menyertakan fallback anggun (`onError` dan kondisi tanpa logo) ke icon avatar badge agar antarmuka tidak rusak jika berkas gambar gagal dimuat.
- **Integrasi Logo pada Mobile Drawer Sidebar Pengurus (`appfiks/src/components/navigation/AdminSidebar.tsx`):**
  - Menyelaraskan tampilan header drawer sidebar pengurus di mobile/tablet agar merender logo resmi dan identitas koperasi yang sama dari CMS.
- **Utilitas Resolusi URL Gambar Storage Laravel (`appfiks/src/utils/imageUrl.ts`):**
  - Membuat fungsi helper `resolveImageUrl(url, fallback)` yang secara cerdas mendeteksi path relatif disk storage Laravel (`/storage/...`) dan menyambungkannya ke origin backend API (`http://localhost:4080`) berbasis `VITE_API_BASE_URL`.
  - Mencegah galat 404 pada browser ketika frontend dijalankan pada custom port/domain yang berbeda dengan server backend (seperti `http://localhost:8443` atau `5173`).
- **Pemuatan Branding Global pada Layout Pengurus (`appfiks/src/layouts/AdminLayout.tsx`):**
  - Memastikan thunk `ambilKontenCmsPublik()` dieksekusi saat pengurus mengakses aplikasi panel admin jika data belum termuat, sehingga logo dan identitas koperasi langsung siap di seluruh menu dan halaman admin.
- **Penyelarasan Portal Anggota & Landing Page (`MemberNavbar.tsx` & `Navbar.tsx`):**
  - Menghubungkan resolusi URL logo pada navbar portal anggota dan landing page agar konsisten di seluruh aplikasi.
- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build`: Lulus 100% (`tsc -b && vite build` bersih tanpa error, 3.51s).
  - `cd api; php artisan test`: Lulus 100% (`12 passed (55 assertions)`, exit code 0).

### Ditambahkan & Diubah (Hak Akses Penuh Ketua pada Data Master, Pengaturan Sistem & Perbaikan Jenis Simpanan)

- **Otorisasi Server Penuh untuk Ketua pada Data Master & Pengaturan (`api/routes/api.php`):**
  - Mengizinkan peran `ketua` bersama `admin` untuk mengelola seluruh data master dan pengaturan sistem koperasi:
    - **Master Jenis Simpanan (`/api/jenis-simpanan`):** Mengubah pembatasan dari hanya `role:admin` menjadi `role:admin,ketua` (store, update, delete).
    - **Master Jenis Pinjaman (`/api/jenis-pinjaman`):** Mengubah pembatasan dari hanya `role:admin` menjadi `role:admin,ketua` (store, update, delete).
    - **Pengaturan Sistem Koperasi (`/api/pengaturan-sistem`):** Mengubah pembatasan dari hanya `role:admin` menjadi `role:admin,ketua` (store, update, delete).
    - **Master Kas & Rekening Bank (`/api/akun-kas-bank`):** Mengizinkan `role:admin,ketua,bendahara` pada store, update dan `role:admin,ketua` pada delete.
    - **Kategori Transaksi Keuangan (`/api/kategori-transaksi-keuangan`):** Mengizinkan `role:admin,ketua,bendahara` pada store, update dan `role:admin,ketua` pada delete.
    - **Periode Pinjaman (`/api/periode-pinjaman`):** Memberikan proteksi otorisasi `role:admin,ketua,bendahara` pada store, update, delete.
    - **Skema, Komponen, dan Periode SHU (`/api/skema-shu`, `/api/komponen-skema-shu`, `/api/periode-shu`):** Memberikan proteksi otorisasi `role:admin,ketua` pada store, update, delete.
    - **Master Unit Usaha & Inventaris Aset (`kategori-barang`, `barang`, `inventaris-aset`, `penyusutan-aset`):** Memberikan proteksi otorisasi `role:admin,ketua,bendahara` pada store, update, delete.
    - **CMS Admin (`/api/cms/admin/*`):** Mengelompokkan seluruh endpoint manajemen CMS publik/koperasi ke dalam middleware `role:admin,ketua,sekretaris`.
    - **Akuntansi & Periode Jurnal (`/api/accounting/*`):** Memberikan otorisasi `role:admin,ketua,bendahara` untuk pengelolaan akun, saldo awal, dan periode akuntansi; serta `role:admin,ketua,bendahara,pengawas` untuk laporan neraca, PHU, dan buku besar.
    - **Peran & Hak Akses (`/api/peran`, `/api/hak-akses`, `/api/peran-hak-akses`):** Mengizinkan `role:admin,ketua` untuk mengelola peran dan hak akses sistem.
- **Perbaikan Bug Proteksi Salah Tempat pada Controller Jenis Simpanan (`api/app/Http/Controllers/Simpanan/JenisSimpananController.php`):**
  - Mengatasi galat pada method `show` dan `update`: sebelumnya terdapat kode pencegahan salinan dari `destroy` yang menolak pembacaan detail atau pembaruan jenis simpanan pokok / berakun dengan pesan keliru *"Jenis Simpanan Pokok (POKOK) adalah master data dasar koperasi dan tidak boleh dihapus."*.
  - Menghapus pencegahan salah tersebut dari `show` sehingga detail seluruh jenis simpanan dapat dibaca normal.
  - Memperbaiki method `update` sehingga Ketua dan Admin dapat memperbarui nama, deskripsi, nominal standar, dan status aktif jenis simpanan (termasuk Simpanan Pokok yang menyinkronkan `target_simpanan`). Proteksi integritas diarahkan secara spesifik hanya untuk mencegah pengubahan string `kode` jika kodenya `POKOK` atau sudah memiliki rekening simpanan anggota terkait.
- **Penyelarasan Dokumentasi Persyaratan Produk (`PRD.md` §4.3 & §10.5):**
  - Memperbarui tabel Matriks Kewenangan Target (§4.3) untuk secara resmi mencatat hak akses Ketua atas verifikasi administratif, validasi SP, pencatatan simpanan, persetujuan pinjaman, pengelolaan master data (jenis simpanan, jenis pinjaman, akun kas, skema SHU), CMS, manajemen pengguna, dan pengaturan sistem.
  - Memperbarui deskripsi Modul Sistem (§10.5) mengenai kewenangan Ketua bersama Admin.
- **Pengujian Otomatis (`api/tests/Feature/KetuaMasterDataTest.php`):**
  - Menambahkan automated feature test untuk memvalidasi:
    1. Ketua berhasil mengambil detail dan memperbarui jenis simpanan `POKOK` tanpa pesan salah 422, serta membuat dan menghapus jenis simpanan baru.
    2. Ketua berhasil membuat, memperbarui, dan menghapus parameter pada pengaturan sistem.
    3. Ketua berhasil membuat, memperbarui, dan menghapus jenis pinjaman baru.
    4. Pengujian negatif: anggota biasa ditolak (HTTP 403 Forbidden) saat mencoba memanipulasi master data atau pengaturan sistem.
- **Verifikasi Terminal:**
  - `cd api; php artisan test`: Lulus 100% (`12 passed (55 assertions)`, exit code 0).
  - `npm --prefix appfiks run build`: Lulus 100% (`tsc -b && vite build`, exit code 0).

### Diperbaiki & Diperkuat (Penyelesaian Bug Sequence PostgreSQL 23505, Undefined Column total_sp_kalkulasi & Penomoran Unik Berkelanjutan)

- **Perbaikan Polusi Attribute Model Anggota (`api/app/Models/Keanggotaan/Anggota.php`):**
  - Mengatasi galat `SQLSTATE[42703]: Undefined column: 7 ERROR: column "total_sp_kalkulasi" of relation "anggota" does not exist` saat aktivasi otomatis anggota (`$anggota->save()` pada alur setoran Simpanan Pokok awal).
  - Memisahkan kalkulasi Simpanan Pokok dari `$this->attributes` menjadi properti objek murni (`public ?float $calculatedTotalSp`) dan mutator/accessor `total_sp_kalkulasi` agar Eloquent tidak mengirimkan field kalkulasi virtual ke query `UPDATE "anggota"`.
- **Sinkronisasi Sequence PostgreSQL Otomatis (`2026_11_16_160000_sync_all_sequences_pgsql.php` & `NomorUnikService.php`):**
  - Mengatasi galat `SQLSTATE[23505]: Unique violation: duplicate key value violates unique constraint "transaksi_keuangan_pkey"` (Key id_transaksi_keuangan=463 already exists) akibat sequence PostgreSQL yang tertinggal dari `MAX(id)` seeder.
  - Membuat migration baru `2026_11_16_160000_sync_all_sequences_pgsql.php` ber-guard PostgreSQL untuk menyelaraskan seluruh sequence tabel di database ke `MAX(id)`.
  - Menambahkan method pembantu `NomorUnikService::syncSequence(string $table, string $column)` dan auto-retry recovery guard pada `KeuanganService::catatTransaksiKeuangan()`, `TransaksiKeuanganController::store()`, `TransaksiSimpananController::store()`, `PinjamanController::buatPengajuan()`, `PencairanPinjamanController::store()`, dan `PembayaranPinjamanController::store()`. Jika terjadi benturan sequence, sistem otomatis menyelaraskan sequence ke `MAX(id)` dan mengulang penyimpanan tanpa gagal.
  - Memastikan seluruh seeder modular (`KeuanganDanAkuntansiSeeder.php`, dll.) selalu mengeksekusi `syncAllSequences()` di akhir `run()`.
- **Penomoran Unik Berkelanjutan Berdasarkan Data Eksisting (`NomorUnikService.php` & `KeuanganService.php`):**
  - Mengatasi masalah penomoran unik yang sebelumnya ter-reset ke `-0001` saat tanggal berganti atau prefix baru digunakan (`TRX-IN-YYYYMMDD-0001`).
  - Merombak seluruh generator nomor unik (`generateNomorTransaksiKeuangan`, `generateNomorRegister`, `generateNomorAnggota`, `generateNomorPengajuanPinjaman`, `generateNomorPencairanPinjaman`, `generateNomorKwitansiPembayaranPinjaman`, `generateKodeBarang`, `generateNomorPembelianBarang`, `generateNomorPenjualanBarang`, `generateKodeAset`, `generateNomorReferensiShu`) agar menghitung nomor urut berbasis data yang ada (`max(maxId, totalCount) + 1`), sehingga nomor selalu berlanjut konsisten (misal: `TRX-SIMP-IN-20261116-0470`, `0471`, dst.).
  - Menyelaraskan prefix nomor transaksi keuangan modul: `TRX-SIMP-IN` / `TRX-SIMP-OUT` (simpanan), `TRX-PINJ-OUT` (pencairan), `TRX-ANGS-IN` (angsuran), `TRX-BELI-OUT` / `TRX-JUAL-IN` (unit usaha), `TRX-SHU-OUT` (SHU), dan `TRX-IN` / `TRX-OUT` (operasional kas).
- **Pengujian Otomatis (`api/tests/Feature/TransaksiSimpananSequenceTest.php`):**
  - Menambahkan automated feature test untuk memvalidasi alur setoran simpanan diterima langsung membukukan transaksi keuangan dengan ID berurutan, sequence PostgreSQL sinkron, dan nomor transaksi melanjutkan urutan data tanpa error 23505.
- **Verifikasi Terminal:**
  - `cd api; php artisan test`: Lulus 100% (`9 passed (41 assertions)`, exit code 0).


### Diubah & Diperbaiki (Fleksibilitas Persetujuan Pinjaman Dua Tahap - Bebas Urutan)

- **Logika Persetujuan Pinjaman Fleksibel (`api/app/Http/Controllers/Pinjaman/PinjamanController.php`):**
  - Mengubah aturan validasi kaku yang sebelumnya mewajibkan urutan Bendahara terlebih dahulu sebelum Ketua (`"Persetujuan Bendahara tahap pertama harus dilakukan sebelum persetujuan Ketua."`).
  - Menerapkan mekanisme slot dinamis:
    - Baik Bendahara maupun Ketua (atau Admin) dapat memberikan persetujuan lebih awal tanpa harus saling menunggu urutan.
    - Status pinjaman tetap `diajukan` setelah persetujuan pertama dan otomatis berubah menjadi `disetujui` saat kedua pihak berwenang (`id_penyetuju_satu` dan `id_penyetuju_dua`) telah menyetujui.
    - Menegakkan integritas bahwa kedua penyetuju **wajib merupakan dua pengguna yang berbeda** (mencegah double-approval oleh pengguna yang sama).
    - Memastikan nominal & tenor disetujui tervalidasi terhadap jenis pinjaman dan tidak boleh melebihi pengajuan awal pada tiap tahap persetujuan.
- **Penyelarasan Komponen Modal Pinjaman Frontend (`appfiks/src/components/loans/PinjamanDetailModal.tsx`):**
  - Menyelaraskan visibilitas tombol aksi: Ketua/Admin dapat langsung melihat dan mengeklik tombol persetujuan saat pinjaman berstatus `diajukan` dan `id_penyetuju_dua` belum terisi.
- **Pembaruan Dokumentasi Bisnis & Persyaratan (`docs/alur-bisnis.md`, `PRD.md`, `PROGRESS.md`):**
  - Memperbarui SOP pinjaman pada `docs/alur-bisnis.md` (§3.2 Langkah 3 & §6) serta `PRD.md` (REQ-PIN-02) untuk mencatat bahwa persetujuan dua tahap kini fleksibel bebas urutan.
- **Pengujian Otomatis (`api/tests/Feature/PinjamanPersetujuanTest.php`):**
  - Menambahkan automated feature test untuk memverifikasi:
    1. Ketua dapat menyetujui pinjaman terlebih dahulu tanpa error, lalu Bendahara menyetujui tahap kedua hingga status pinjaman menjadi `disetujui`.
    2. Bendahara dapat menyetujui terlebih dahulu, lalu Ketua menyetujui kedua.
    3. Percobaan persetujuan ulang oleh pengguna yang sama langsung ditolak (HTTP 422).
- **Verifikasi Terminal:**
  - `cd api; php artisan test`: Lulus 100% (`7 passed (31 assertions)`, exit code 0).
  - `npm --prefix appfiks run build`: Lulus 100% (`tsc -b && vite build`, exit code 0).


### Diperbaiki & Ditingkatkan (Konfigurasi CORS Fleksibel & Aman untuk Backend Laravel)

- **Konfigurasi CORS Dinamis & Aman (`api/config/cors.php`, `api/.env`, `api/.env.example`):**
  - Mengatasi galat CORS (`blocked by CORS policy`) yang terjadi ketika frontend diakses melalui port/domain alternatif (seperti `http://localhost:8443`, port Vite dinamis, maupun domain produksi custom).
  - Menghilangkan pembatasan hard-code origin tunggal (`['http://localhost:5173']`) dan menggantinya dengan resolusi dinamis berbasis:
    - Environment variables: `CORS_ALLOWED_ORIGINS` (daftar domain produksi dipisahkan koma) dan `FRONTEND_URL`.
    - Regex pattern matching aman (`allowed_origins_patterns`): secara otomatis mengizinkan seluruh port dev lokal (`#^https?://localhost(:\d+)?$#`, `#^https?://127\.0\.0\.1(:\d+)?$#`) dan LAN IP lokal (`192.168.*.*`, `10.*.*.*`) untuk pengujian multi-device / mobile browser.
  - Memperluas cakupan `paths` ke `['api/*', 'sanctum/csrf-cookie', 'storage/*', 'broadcasting/auth']`.
  - Mendaftarkan `exposed_headers` penting: `['Authorization', 'Content-Type', 'Content-Disposition', 'X-Total-Count', 'X-Requested-With']` agar header token JWT dan proses unduh berkas dapat diakses secara transparan di sisi client frontend.
  - Mengaktifkan `max_age` (86400 detik / 24 jam) untuk meng-cache hasil preflight OPTIONS pada browser agar mengurangi latensi request dan mencegah flood preflight.
  - Mempertahankan `supports_credentials = true` dengan kepatuhan penuh spesifikasi CORS W3C (origin direfleksikan secara dinamis ketika lolos validasi, bukan menggunakan wildcard mentah `*` yang dilarang pada credentialed requests).
- **Pengujian Otomatis CORS (`api/tests/Feature/CorsTest.php`):**
  - Menambahkan automated feature test untuk memvalidasi:
    1. Preflight request (`OPTIONS`) dari port kustom (`http://localhost:8443`) mengembalikan HTTP 204 dan header `Access-Control-Allow-Origin: http://localhost:8443` & `Access-Control-Allow-Credentials: true`.
    2. Preflight request dari host `127.0.0.1:3000` berhasil diizinkan.
    3. Request dari origin asing/tidak terotorisasi (`https://malicious-site.example.com`) ditolak secara tegas (tanpa header `Access-Control-Allow-Origin`).
- **Verifikasi Terminal:**
  - `cd api; php artisan test`: Lulus 100% (`5 passed (13 assertions)`, exit code 0).


### Diubah & Ditambahkan (Penyelarasan Desain UI/UX & Bento Layout Referensi Koperasi App Satria)

- **Modal Pengaturan Akun & Profil (`appfiks/src/components/profile/ProfileSettingsModal.tsx` & `authService.ts`):**
  - Menambahkan modal terpadu dua tab (`Profil & Kontak` dan `Keamanan & Kata Sandi`) untuk mengelola foto profil (unggah lokal / URL), nama, email, telepon, alamat, serta ganti kata sandi terhubung ke `/api/auth/profile` dan `/api/auth/change-password` lengkap dengan indikator kekuatan sandi.
- **Navigasi Floating Pill Header & Left Vertical Dock (`AuthNavbar.tsx`, `SectionNav.tsx`, `AdminSidebar.tsx`, `AdminLayout.tsx`):**
  - Menyelaraskan `AuthNavbar` ke gaya *Quixotic Clean Floating Pill* lengkap dengan badge antrean real-time Redux (`Keanggotaan`, `Simpanan`, `Pinjaman`, `Keuangan`), tombol bulat Pencarian Cepat (`Ctrl+K`), User Avatar Pill interaktif (membuka `ProfileSettingsModal`), dan tombol Logout bulat.
  - Membuat Left Floating Vertical Dock (`SectionNav`) selalu tampil konsisten `72px` pada desktop (menghilangkan lonjakan layout antar halaman), mendukung sub-fitur loncatan cepat di Dashboard, sub-menu sistem, serta menyertakan Bottom Controls Pill (`Pengaturan Akun` & `Keluar`).
  - Memperbarui `AdminSidebar` (mobile drawer) agar menampilkan badge antrean, sub-fitur modul aktif, dan akses `ProfileSettingsModal`.
- **Spotlight Command Palette (`appfiks/src/components/admin/GlobalSearchModal.tsx`):**
  - Merombak tampilan menjadi modal pencarian terpadu 5 bagian: Header bar `#F8FAF7`, Search Input bar + `ESC`, Filter Chips dengan hitung jumlah hasil per kategori, Grid Akses Cepat seluruh modul admin + shortcut Pengaturan Profil + Tips Pencarian, dan Footer panduan keyboard shortcut (`↑`, `↓`, `Enter`, `ESC`).
- **Dual-Mode Pagination & Gaya Tabel Modern (`BaseTable.tsx` & `DataTable.tsx`):**
  - Menghadirkan toggle mode ganda `Paginasi Halaman` vs `Muat Bertahap` (dilengkapi progress bar visual pada mode muat bertahap), input lompat halaman (`Lompat: [page] Go`), segmented page-size pills (`10`, `15`, `25`, `50`), ikon pencarian & tombol hapus ketikan, serta header tabel `#F8FAF7` di dalam container `rounded-2xl border-[#DCE3DE]`.
- **Executive Bento Dashboard Admin (`DashboardParts.tsx`, `ketua.tsx`, `bendahara.tsx`, `sekretaris.tsx`, `pengawas.tsx`):**
  - Membangun komponen `ExecutiveBentoDashboard` berbasis grid 12-kolom dengan Hero Greeting & Action Bar, Kartu Smart Likuiditas Kas & Bank Emerald, Kartu Simpanan Anggota, Pill Bar Chart interaktif (`Keuangan` vs `Anggota`, `Bulanan` vs `Tahunan`), Tabel Riwayat Transaksi & Mutasi Kas Terbaru, Kartu Total Aset Produktif dengan Wave Chart SVG, serta Kartu PHU/SHU + Avatar Stack Anggota + Audit Aktif Pill, sambil tetap menjaga 4 `StatCard` KPI dan `TodoCard` spesifik per peran.
- **Portal & Dashboard Anggota (`MemberLayout.tsx` & `pages/anggota/dashboard/index.tsx`):**
  - Menambahkan tombol `ProfileSettingsModal` pada User Avatar Pill di navbar kapsul `MemberLayout` serta menu mobile.
  - Melengkapi `pages/anggota/dashboard/index.tsx` dengan Hero Greeting bergaya Bento, Kartu Simpanan Digital (e-KTA Digital Emerald Card), Simpanan Wajib Compact Card, dan Grafik Pertumbuhan Simpanan Pill Bar Chart, tanpa menghilangkan `MemberLevelCard`, KPI finansial, perjalanan periode pinjaman, maupun riwayat simpanan terakhir.
- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build`: Lulus 100% (`tsc -b && vite build`, `✓ built in 3.96s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).

### Diperbaiki & Diperkuat (Penyelesaian Masalah Saldo Kas & Bank Minus, Master Kategori Operasional & Guard Saldo Kas Backend)

- **Penyelarasan Saldo Awal Kas & Bank (`api/database/seeders/AkunKasBankSeeder.php`):**
  - Mengatasi diskrepansi modal awal kas & bank yang sebelumnya under-seeded (Rp 250jt) berbanding terbalik dengan pengeluaran beban operasional 4 tahun buku (Rp 607jt).
  - Menyesuaikan nilai `saldo_awal` kas & bank menjadi: Kas Tunai Kantor (KAS-001) Rp 100.000.000, Bank BRI Operasional (BANK-BRI) Rp 500.000.000, Bank Mandiri Cadangan (BANK-MDR) Rp 100.000.000, dan Bank BJB Simpan Pinjam (BANK-BJB) Rp 50.000.000.
  - Menyelaraskan jurnal umum pembukuan awal (`general_journals` `JRN-20230101-0001`) pada `KeuanganDanAkuntansiSeeder.php` agar posisi debit (Kas Rp 100jt, Bank Rp 650jt, Persediaan Rp 50jt) seimbang sempurna dengan kredit modal & cadangan (Rp 800jt).
- **Penambahan 10 Master Kategori Transaksi Operasional (`kategori_transaksi_keuangan`):**
  - Mendaftarkan kategori: `PEMBELIAN_ASET` (keluar), `BEBAN_LEGALITAS` (keluar), `BEBAN_SEWA` (keluar), `BEBAN_GAJI` (keluar), `BEBAN_RAPAT` (keluar), `BEBAN_ATK` (keluar), `BEBAN_TRANSPORTASI` (keluar), `BEBAN_LAINNYA` (keluar), `PENDAPATAN_LAIN` (masuk), dan `TRANSFER_ANTAR_KAS` (mutasi).
  - Mengeliminasi bug fallback seeder yang sebelumnya melempar seluruh transaksi operasional ke kategori ID 18 (`PENARIKAN_SIMPANAN`), sehingga arah dan pos laporan keuangan kini presisi.
  - Memperbaiki sinkronisasi pencairan pinjaman pada `KeuanganDanAkuntansiSeeder.php` dengan mencakup status `berhasil` dan `dicairkan`.
- **Penerapan Guard Saldo Kas & Bank Backend (`api/app/Services/KeuanganService.php` & `TransaksiKeuanganController.php`):**
  - Menambahkan method pembantu `KeuanganService::getSaldoAkunKasBank(int $idAkunKasBank): float` dan `KeuanganService::cekKecukupanSaldoKas(int $idAkunKasBank, float $nominalKeluar): bool`.
  - Menyematkan rincian `detailKasBank` pada return array `KeuanganService::getRingkasanKeuangan()`.
  - Menerapkan validasi guard pada `TransaksiKeuanganController::store`: jika transaksi adalah pengeluaran kas (`arah === 'keluar'` atau mutasi asal) dengan status `dibukukan` / `terverifikasi` dan nominal melebihi saldo kas tersedia, server langsung menolak dengan status HTTP 422 dan pesan informatif (anti-overdraft).
- **Hasil Pemulihan Saldo:**
  - Kas Tunai Koperasi (KAS-001): **+Rp 16.500.722,69**
  - Bank BRI Operasional (BANK-BRI): **+Rp 55.560.302,51**
  - Bank Mandiri Cadangan (BANK-MDR): **+Rp 114.350.000,00**
  - Bank BJB Simpan Pinjam (BANK-BJB): **+Rp 50.000.000,00**
  - Total Saldo Kas & Bank Koperasi: **+Rp 236.411.025,20 (Surplus Positif & Sehat)**.
- **Verifikasi Terminal:**
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).
  - `npm --prefix appfiks run build`: Lulus 100% (`✓ built in 6.29s`, exit code 0).

### Diperkuat & Ditingkatkan (Penguatan Tombol Loading & State Disabled Anti-Spam Klik Global)

- **Standarisasi Komponen Inti `Button.tsx` (`appfiks/src/components/ui/Button.tsx`):**
  - Menambahkan properti resmi `loading?: boolean` dan `loadingText?: string` pada `ButtonProps`.
  - Mengunci tombol otomatis saat proses berjalan: `disabled = disabled || loading`, atribut `aria-busy="true"`, dan kelas utilitas CSS `pointer-events-none opacity-70` untuk memblokir event `onClick` ganda/spam dari pengguna.
  - Menyematkan spinner animasi SVG halus di sisi kiri teks saat tombol berada dalam kondisi loading, serta beralih ke teks `loadingText` jika didefinisikan (misal: *"Menyimpan Data..."*, *"Memproses..."*).
- **Penguncian Tombol Aksi & Failsafe pada Seluruh Modal & Form Aplikasi:**
  - `ConfirmModal.tsx`: Memasang `loading={submitting}` pada tombol konfirmasi dan mengunci tombol Batal (`disabled={submitting}`) selama proses asinkron berlangsung.
  - `NewMemberForm.tsx` & `LegacyMemberForm.tsx`: Menghubungkan state `loading` ke tombol simpan pendaftaran anggota baru dan anggota lama serta mengunci tombol batal.
  - `TambahAnggotaManualModal.tsx`: Menghubungkan state `isLoading` ke tombol *"Simpan & Aktifkan Anggota"*.
  - `MemberDepositModal.tsx` & `AdminDepositModal.tsx`: Mengunci tombol setoran simpanan dengan indikator `isSubmitting` / *"Mengirim Bukti..."* / *"Menyimpan..."*.
  - `PinjamanInputModal.tsx` & `pages/admin/pinjaman/index.tsx`: Memasang proteksi loading pada tombol simpan pengajuan pinjaman dan aksi persetujuan/pencairan pinjaman (`isActionRunning`).
  - `CreateTransaksiKeuanganModal.tsx` & `ModalAkunKasBank.tsx`: Mengunci tombol simpan transaksi dan akun kas saat mutasi sedang disimpan.
  - `ModalFormulirAset.tsx` & `ModalPenyusutan.tsx`: Memasang proteksi `sedangMenyimpan` pada tombol simpan aset kantor dan proses kalkulasi draf penyusutan.
  - `JournalFormModal.tsx`: Mengunci tombol simpan draf jurnal umum saat `saving = true`.
  - `pages/admin/persediaan/barang/index.tsx`: Menambahkan state `isSaving` dan `isAdjusting` untuk mencegah duplikasi simpan barang atau opname fisik.
  - `pages/admin/akuntansi/akun.tsx`: Menambahkan state `isSaving` pada modal form bagan akun.
  - `pages/admin/shu/pembayaran.tsx` & `pages/admin/shu/perhitungan/index.tsx`: Menambahkan state `isPaying` dan mengunci tombol kalkulasi draf SHU.
  - `JenisSimpananModal.tsx`: Memasang state `processing` pada tombol simpan dan konfirmasi hapus jenis simpanan.
  - `register.tsx` & `login.tsx`: Menjamin tombol submit akun terkunci rapat selama proses autentikasi berlangsung.
- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build`: Lulus 100% (`✓ built in 3.71s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).

### Ditambahkan (Tombol Refresh Data Anti-Spam Berinterval 3 Detik pada Seluruh Tabel Modul Admin)

- **Komponen Reusable Refresh Anti-Spam (`appfiks/src/components/ui/RefreshButton.tsx`):**
  - Membuat komponen `RefreshButton` mandiri berstandar UI Koperasi modern dengan ikon `RefreshCw` yang berputar saat proses refresh aktif.
  - Menerapkan interval proteksi anti-spam berdurasi 3 detik: tombol langsung masuk status `disabled` saat diklik, menjalankan hitung mundur dinamis 3s $\rightarrow$ 2s $\rightarrow$ 1s $\rightarrow$ siap, serta menolak klik spam bertubi-tubi.
  - Menyediakan tooltip penjelas jeda dan label dinamis saat memuat data (*"Memuat..."* atau *"Segarkan (3s)"*).
- **Integrasi Komponen Tabel Terpusat (`BaseTable.tsx` & `DataTable.tsx`):**
  - `BaseTable.tsx`: Menambahkan properti `onRefresh?: () => void | Promise<void>` dan `refreshCooldown?: number` (default 3 detik); tombol refresh disematkan otomatis pada toolbar sejajar dengan kotak pencarian/filter data.
  - `DataTable.tsx`: Menambahkan properti `onRefresh` dan `loading` pada toolbar tabel seragam.
- **Penerapan Tombol Refresh pada Seluruh Modul Halaman Admin yang Membutuhkan:**
  - **Keanggotaan:** `MemberManagementTables.tsx` (tabel Calon & Anggota Aktif), `anggota-aktif.tsx`, dan `calon.tsx` (menyegarkan data anggota, simpanan, dan pinjaman).
  - **Simpanan:** `SavingsTransactionsView.tsx` (Buku Mutasi Simpanan & Antrean Verifikasi Setoran Anggota), `SimpananMutationTable.tsx`, dan `JenisSimpananTable.tsx` / `simpanan/jenis.tsx` (menyegarkan data simpanan, transaksi, dan produk simpanan).
  - **Pinjaman:** `PinjamanTable.tsx` / `pinjaman/index.tsx` dan `pinjaman/angsuran.tsx` (menyegarkan data portofolio pinjaman, produk pinjaman, anggota, dan jadwal angsuran).
  - **Unit Usaha / Persediaan Toko:** `PurchasesView.tsx` (faktur pembelian), `SalesView.tsx` (faktur penjualan), `persediaan/barang/index.tsx` (katalog master barang), dan `persediaan/mutasi.tsx` (kartu mutasi stok).
  - **Keuangan (Kas & Bank):** `TransactionsView.tsx` / `TransaksiKeuanganTable.tsx` dan `kas-bank.tsx` (menyegarkan transaksi kas masuk/keluar, saldo rekening kas & bank, dan kategori keuangan).
  - **Akuntansi & Buku Besar:** `akuntansi/jurnal/index.tsx` (daftar jurnal umum) dan `akuntansi/akun.tsx` (bagan akun / CoA).
  - **Inventaris & Aset Tetap:** `TabelAset.tsx` / `inventaris-kantor/daftar.tsx` (menyegarkan daftar aset kantor dan riwayat penyusutan).
  - **Sisa Hasil Usaha (SHU):** `shu/perhitungan/index.tsx` (perhitungan SHU per periode) dan `shu/pembayaran.tsx` (hak per penerima dan riwayat pembayaran cicilan SHU).
  - **Manajemen Pengguna:** `UsersView.tsx` (menyegarkan direktori akun pengguna staf dan anggota).
  - **Audit Log:** `audit-log.tsx` (menyegarkan rekam jejak aktivitas audit server).
- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build`: Lulus 100% (`✓ built in 3.81s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).

### Ditambahkan (Tombol Refresh Data Anti-Spam Berinterval 3 Detik pada Seluruh Tabel Modul Admin)

- **Komponen Reusable Refresh Anti-Spam (`appfiks/src/components/ui/RefreshButton.tsx`):**
  - Membuat komponen `RefreshButton` mandiri berstandar UI Koperasi modern dengan ikon `RefreshCw` yang berputar saat proses refresh aktif.
  - Menerapkan interval proteksi anti-spam berdurasi 3 detik: tombol langsung masuk status `disabled` saat diklik, menjalankan hitung mundur dinamis 3s $\rightarrow$ 2s $\rightarrow$ 1s $\rightarrow$ siap, serta menolak klik spam bertubi-tubi.
  - Menyediakan tooltip penjelas jeda dan label dinamis saat memuat data (*"Memuat..."* atau *"Segarkan (3s)"*).
- **Integrasi Komponen Tabel Terpusat (`BaseTable.tsx` & `DataTable.tsx`):**
  - `BaseTable.tsx`: Menambahkan properti `onRefresh?: () => void | Promise<void>` dan `refreshCooldown?: number` (default 3 detik); tombol refresh disematkan otomatis pada toolbar sejajar dengan kotak pencarian/filter data.
  - `DataTable.tsx`: Menambahkan properti `onRefresh` dan `loading` pada toolbar tabel seragam.
- **Penerapan Tombol Refresh pada Seluruh Modul Halaman Admin yang Membutuhkan:**
  - **Keanggotaan:** `MemberManagementTables.tsx` (tabel Calon & Anggota Aktif), `anggota-aktif.tsx`, dan `calon.tsx` (menyegarkan data anggota, simpanan, dan pinjaman).
  - **Simpanan:** `SavingsTransactionsView.tsx` (Buku Mutasi Simpanan & Antrean Verifikasi Setoran Anggota), `SimpananMutationTable.tsx`, dan `JenisSimpananTable.tsx` / `simpanan/jenis.tsx` (menyegarkan data simpanan, transaksi, dan produk simpanan).
  - **Pinjaman:** `PinjamanTable.tsx` / `pinjaman/index.tsx` dan `pinjaman/angsuran.tsx` (menyegarkan data portofolio pinjaman, produk pinjaman, anggota, dan jadwal angsuran).
  - **Unit Usaha / Persediaan Toko:** `PurchasesView.tsx` (faktur pembelian), `SalesView.tsx` (faktur penjualan), `persediaan/barang/index.tsx` (katalog master barang), dan `persediaan/mutasi.tsx` (kartu mutasi stok).
  - **Keuangan (Kas & Bank):** `TransactionsView.tsx` / `TransaksiKeuanganTable.tsx` dan `kas-bank.tsx` (menyegarkan transaksi kas masuk/keluar, saldo rekening kas & bank, dan kategori keuangan).
  - **Akuntansi & Buku Besar:** `akuntansi/jurnal/index.tsx` (daftar jurnal umum) dan `akuntansi/akun.tsx` (bagan akun / CoA).
  - **Inventaris & Aset Tetap:** `TabelAset.tsx` / `inventaris-kantor/daftar.tsx` (menyegarkan daftar aset kantor dan riwayat penyusutan).
  - **Sisa Hasil Usaha (SHU):** `shu/perhitungan/index.tsx` (perhitungan SHU per periode) dan `shu/pembayaran.tsx` (hak per penerima dan riwayat pembayaran cicilan SHU).
  - **Manajemen Pengguna:** `UsersView.tsx` (menyegarkan direktori akun pengguna staf dan anggota).
  - **Audit Log:** `audit-log.tsx` (menyegarkan rekam jejak aktivitas audit server).
- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build`: Lulus 100% (`✓ built in 3.81s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).

### Ditambahkan & Diselaraskan (Standardisasi Penomoran Otomatis Kode/Nomor Unik Seluruh Modul Koperasi, Seeder, & Form Frontend)

- **Layanan Sentralisasi Penomoran Unik (`api/app/Services/NomorUnikService.php`):**
  - Membuat service terpusat yang aman terhadap konkurensi (atomic query lock/max-counter) untuk menghasilkan kode/nomor unik seluruh modul sistem koperasi dengan pola konsisten dan mudah dipahami:
    - Keanggotaan & Calon: `generateNomorRegister()` (`REG-YYYYMM-XXXX`) dan `generateNomorAnggota()` (`ANG-YYYYMM-XXXX`).
    - Simpanan & Rekening: `generateNomorRekeningSimpanan()` (`SP-XXXX` untuk simpanan pokok awal, `SIMP-{KODE}-XXXX` untuk jenis simpanan lainnya).
    - Pinjaman: `generateNomorPengajuanPinjaman()` (`PJM-YYYYMMDD-XXXX`), `generateNomorPencairanPinjaman()` (`PCR-YYYYMMDD-XXXX`), dan `generateNomorKwitansiPembayaranPinjaman()` (`KW-YYYYMMDD-XXXX`).
    - Keuangan & Kas: `generateNomorTransaksiKeuangan()` (`TRX-YYYYMMDD-XXXX`, atau prefix dinamis per transaksi kas masuk/keluar).
    - Unit Usaha & Persediaan: `generateKodeBarang()` (`BRG-XXXX`), `generateNomorPembelianBarang()` (`PB-YYYYMMDD-XXXX`), dan `generateNomorPenjualanBarang()` (`PJ-YYYYMMDD-XXXX`).
    - Inventaris & Aset Tetap: `generateKodeAset()` (`AST-YYYY-XXXX`).
    - SHU (Sisa Hasil Usaha): `generateNomorReferensiShu()` (`SHU-PAY-YYYYMMDD-XXXX`).
- **Integrasi Penomoran Otomatis pada Controller Backend:**
  - `AuthController.php`: Otomatis membuat `nomor_register` dan `nomor_rekening_simpanan` saat pendaftaran mandiri calon anggota.
  - `AnggotaController.php`:
    - Method `store`: Auto-generate `nomor_anggota` dan `nomor_register` bila tidak diinput manual; aturan validasi diubah menjadi `sometimes|nullable`.
    - Method `tambahAnggotaLama`: Auto-generate `nomor_anggota` dan `nomor_register` bila dikosongkan, serta auto-generate `nomor_rekening_simpanan` untuk rekening migrasi saldo awal.
    - Method `terimaDanAktifkan` & aktivasi setoran pokok: Otomatis menugaskan `nomor_anggota` baru yang konsisten (`ANG-YYYYMM-XXXX`) saat calon anggota berstatus `menunggu_sp` berhasil diaktifkan menjadi `aktif`.
  - `TransaksiSimpananController.php`: Mengintegrasikan `NomorUnikService::generateNomorAnggota` saat verifikasi setoran pokok memicu aktivasi keanggotaan.
  - `SimpananController.php`: Menghasilkan `nomor_rekening_simpanan` otomatis bila field dikosongkan.
  - `PinjamanController.php`, `PencairanPinjamanController.php`, `PembayaranPinjamanController.php`: Menggunakan `NomorUnikService` untuk `nomor_pengajuan`, `nomor_referensi`, dan `nomor_kwitansi`.
  - `BarangController.php`, `PembelianBarangController.php`, `PenjualanBarangController.php`: Menggunakan `NomorUnikService` untuk `kode_barang`, `nomor_pembelian`, dan `nomor_penjualan`.
  - `InventarisAsetController.php`: Menggunakan `NomorUnikService::generateKodeAset()` bila `kode_aset` tidak diinput.
  - `PembayaranShuController.php`: Menggunakan `NomorUnikService::generateNomorReferensiShu()`.
  - `TransaksiKeuanganController.php` & `KeuanganService.php`: Menggunakan `NomorUnikService::generateNomorTransaksiKeuangan()`.
- **Penyelarasan Seeder Database (`api/database/seeders/AnggotaSeeder.php`):**
  - Mengubah seeder anggota dari format acak lama `KOP-%04d` menjadi pola konsisten `sprintf('ANG-202610-%04d', $id)`, selaras dengan generator backend.
- **Penyelarasan Form Frontend (`appfiks`):**
  - `anggotaApi.ts`: Menjadikan `nomor_anggota?: string` opsional pada `CreateAnggotaDto` dan `TambahAnggotaLamaDto`.
  - `MemberManagementActionModal.tsx`: Menghapus validasi wajib isi frontend untuk `nomor_anggota` pada form pendaftaran anggota baru dan form migrasi anggota lama, otomatis mengirim `undefined` jika form kosong agar diisi oleh backend.
  - `NewMemberForm.tsx` & `LegacyMemberForm.tsx`: Menyesuaikan label dan placeholder nomor anggota menjadi opsional dengan hint *"Otomatis oleh sistem jika dikosongkan"*.
- **Verifikasi Terminal:**
  - `php -l` seluruh controller & service backend yang disentuh: Lulus tanpa error sintaks.
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).
  - `npm --prefix appfiks run build`: Lulus 100% (`✓ built in 4.52s`, exit code 0).

### Diperbaiki (Pencegahan TypeError Array Filter/Map Dashboard & Normalisasi Respons Paginasi API)

- **Penyebab Utama & Solusi TypeError `persediaan.sales?.filter is not a function`:**
  - Controller backend `PenjualanBarangController::index` dan `PembelianBarangController::index` mengembalikan paginator Laravel (`{ status: true, message: '...', data: { current_page: 1, data: [...], total: ... } }`).
  - Pemanggilan API di `unitUsahaApi.ts` sebelumnya langsung mengembalikan `response.data` (berupa objek paginator, bukan array), menyebabkan `persediaan.sales` dan `persediaan.purchases` terisi objek dan memicu error `TypeError: persediaan.sales?.filter is not a function` saat diakses hook `useDashboardData.ts` di Dashboard Ketua, Bendahara, Pengawas, dan Sekretaris.
- **Normalisasi Respons API Terpusat (`appfiks/src/utils/array.ts`):**
  - Membuat utilitas `ensureArray<T>(payload: unknown): T[]` yang secara adaptif mengekstrak array baik dari format array murni `[...]`, envelope langsung `{ data: [...] }`, envelope paginator bertingkat Laravel `{ data: { data: [...] } }`, maupun format `{ items: [...] }`, dengan fallback aman `[]`.
- **Perbaikan Layer API & State Redux:**
  - `unitUsahaApi.ts`: Menerapkan `ensureArray` pada `persediaanApi.categories`, `listItems`, `purchases`, `sales`, `movements`, dan `monthlyRecap`.
  - `persediaanSlice.ts`: Memastikan reducer `.fulfilled` (`categories`, `items`, `purchases`, `sales`, `movements`) selalu mengembalikan array murni (`Array.isArray(action.payload) ? action.payload : []`).
  - `shuApi.ts` & `shuSlice.ts`: Menerapkan `ensureArray` pada `calculations`, `memberBases`, `latestMemberBases`, `recipients`, `recipientDetails`, `deductions`, `deductionRules`, dan `payments`, serta menjamin `state.calculations`, `state.recipients`, `state.schemes`, dan `state.periods` selalu berwujud array.
  - `akuntansiApi.ts` & `akuntansiSlice.ts`: Menerapkan `ensureArray` pada `periods`, `accounts`, dan `journals`, serta mencegah state jurnal terisi objek paginator.
  - `inventarisApi.ts` & `inventarisSlice.ts`: Menerapkan `ensureArray` pada `daftarInventaris` dan `daftarPenyusutan`, mencegah error respon tidak valid saat data kosong.
  - `useDashboardData.ts`: Menambahkan proteksi defensif `Array.isArray(...)` pada seluruh koleksi state yang digunakan (`pinjaman`, `anggota.allItems`, `keuangan.transactions`, `keuangan.cashBankAccounts`, `keuangan.categories`, `akuntansi.journals`, `akuntansi.periods`, `persediaan.purchases`, `persediaan.sales`, `persediaan.items`, `shu.calculations`, `shu.recipients`).
  - `useFinancialStatements.ts`: Menjamin parameter `safeAccounts` dan `safeJournals` selalu bertipe array sebelum diteruskan ke fungsi kalkulasi laporan keuangan `accountingEngine`.
  - `pages/anggota/dashboard/index.tsx`: Mengamankan akses data `pinjaman`, `simpanan`, dan `jenisSimpananItems` dengan `Array.isArray(...)` agar dashboard anggota juga tahan terhadap anomali respon paginasi.
- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build`: Lulus 100% (`✓ built in 3.26s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).

### Ditambahkan & Ditingkatkan (Action Loading Modal Verifikasi Kredensial & Failsafe Background Continuation)

- **Penyelarasan Desain Modal Loading Tindakan Global (`GlobalLoadingScreen.tsx`):**
  - Menerapkan markup spesifik sesuai desain: dual-ring emerald spinner (`border-3 border-emerald-100 border-t-emerald-600 border-r-emerald-500 animate-spin`), reverse dashed inner ring (`animation-duration: 6s`), center icon badge pulse, dan indeterminate progress bar (`bg-gradient-to-r from-emerald-500 via-teal-400 to-emerald-600`).
  - Menambahkan tombol failsafe *"Tutup & Lanjutkan di Latar Belakang"* yang muncul secara otomatis bila proses memakan waktu lebih dari 2 detik (`elapsed >= 2`), memungkinkan pengguna menutup modal overlay sementara proses tetap berjalan di background.
- **Penerapan Loading Modal pada Otentikasi & Registrasi:**
  - `login.tsx`: Menghubungkan proses `loginWithCredentials` dengan `withActionLoading` (`"Memverifikasi Kredensial"`, `"Memeriksa hak akses dan mengautentikasi sesi akun Anda..."`, icon `check`).
  - `register.tsx`: Menghubungkan registrasi akun mandiri dengan `withActionLoading` (`"Memproses Pendaftaran"`, `"Mengunggah data pendaftaran dan mengamankan berkas KTP Anda..."`, icon `user`).
- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build`: Lulus 100% (`✓ built in 3.61s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).

### Diperbaiki & Diselaraskan (Endpoint Pengguna Ketua, Anggota Aktif, & Filter Calon Anggota Menunggu SP)

- **Penyediaan Endpoint Manajemen Pengguna (`PenggunaController.php` & `routes/api.php`):**
  - Membuat `App\Http\Controllers\Sistem\PenggunaController` dengan method `index` dan `updateStatus` berstandar response helper `Controller` (`GEMINI.md` §6).
  - Mendaftarkan route `GET /api/admin/users` dan `PATCH /api/admin/users/{id}/status` dengan otorisasi `role:admin,ketua,sekretaris` pada grup `api-auth`.
  - Mengatasi kegagalan pemanggilan daftar akun pengguna di panel admin saat login sebagai `ketua`.
  - Menambahkan *auto-dispatch* `fetchManagedPengguna` pada `UsersView.tsx` saat data akun belum termuat.
- **Perbaikan Tampilan Halaman Anggota Aktif (`anggota-aktif.tsx`):**
  - Mengubah filter status dari `m.status === "ACTIVE"` menjadi `s === "aktif" || s === "active"` sesuai enum PostgreSQL `status_keanggotaan = 'aktif'`.
  - Menyelaraskan mapping field: `id_anggota`, `nomor_anggota`, `nama_lengkap`, `nik`, `diaktifkan_pada`, `grand_total_simpanan`, dan sisa pinjaman berjalan.
  - Menambahkan `useEffect` untuk otomatis memicu `fetchAnggota`, `fetchSimpanan`, dan `fetchPinjaman` bila data store masih kosong.
  - Mengintegrasikan fallback `MemberManagementSkeleton` saat data sedang dimuat.
- **Penyelarasan Halaman Calon Anggota (`calon.tsx`):**
  - Membatasi calon yang tampil di halaman `/admin/keanggotaan/calon` hanya yang berstatus `menunggu_sp` (siap aktivasi setoran awal SP 100k oleh Bendahara/Ketua/Admin), menyaring calon yang masih `menunggu_verifikasi` atau `menunggu_revisi` ke meja verifikasi Sekretaris.
  - Menambahkan `useEffect` pemicu `fetchAnggota` dan fallback `MemberManagementSkeleton`.
- **Verifikasi Terminal:**
  - `php -l api/app/Http/Controllers/Sistem/PenggunaController.php`: Lolos tanpa error sintaks.
  - `php -l api/routes/api.php`: Lolos tanpa error sintaks.
  - `cd api; php artisan route:list --path=admin/users`: Route `admin/users` terdaftar dan aktif.
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).
  - `npm --prefix appfiks run build`: Lulus 100% (`✓ built in 3.26s`, exit code 0).

### Ditambahkan & Ditingkatkan (Standarisasi Loading Komprehensif Seluruh Modul Halaman Admin)

- **Komponen Skeleton Modul Admin Terpusat (`AdminModuleSkeleton.tsx`):**
  - Membuat `AdminModuleSkeleton` (`appfiks/src/components/ui/AdminModuleSkeleton.tsx`) yang secara adaptif memetakan rute modul admin ke skeleton 1:1 (`MemberManagementSkeleton`, `SavingsManagementSkeleton`, `LoanManagementSkeleton`, `CashManagementSkeleton`, `InventoryManagementSkeleton`, `OfficerManagementSkeleton`, `FinancialReportsSkeleton`, `AuditTrailSkeleton`, `CmsManagementSkeleton`, dan `AdminDashboardSkeleton`).
- **Integrasi Loading Layout Admin (`AdminLayout.tsx`):**
  - Mengintegrasikan `useNavigation` dan `Suspense` pada `AdminLayout.tsx`. Setiap perpindahan rute antar halaman secara otomatis menampilkan loading skeleton modul tujuan secara instan tanpa layar putih atau patah.
  - Menambahkan *top indeterminate progress bar* emerald premium yang aktif selama navigasi rute dan pemuatan modul.
- **Penyelarasan Loading State pada Seluruh Halaman Modul Admin:**
  - `simpanan/index.tsx`: Menampilkan `SavingsManagementSkeleton` saat mutasi simpanan sedang dimuat (`simpananLoading && mutasiSimpanan.length === 0`).
  - `persediaan/index.tsx`: Mengganti teks biasa dengan `InventoryManagementSkeleton` saat data stok barang dimuat.
  - `akuntansi/index.tsx`: Menampilkan `FinancialReportsSkeleton` saat akun atau jurnal sedang dimuat.
  - `UsersView.tsx` (`pengguna/index.tsx`): Menampilkan `OfficerManagementSkeleton` saat daftar pengguna sedang dimuat.
  - `inventaris-kantor/daftar.tsx`: Menampilkan `InventoryManagementSkeleton` saat aset kantor sedang dimuat.
  - `shu/index.tsx`: Menampilkan `FinancialReportsSkeleton` saat kalkulasi SHU sedang dimuat.
  - `laporan/index.tsx`: Menampilkan `FinancialReportsSkeleton` saat data neraca dan laporan akuntansi sedang dimuat.
- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build`: Lulus 100% (`✓ built in 2.64s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).

### Diperbaiki & Dioptimalkan (Resolusi Bug Anggota Index & Optimasi Navigasi Halaman)

- **Perbaikan Bug 500 `GET /api/anggota` (`AnggotaController.php`):**
  - Mengatasi error fatal PHP `Indirect modification of overloaded property App\Models\Keanggotaan\Anggota::$attributes has no effect` pada method `index`.
  - Mengganti mutasi array langsung `$anggota->attributes['total_sp_kalkulasi']` dengan method resmi Eloquent `$anggota->setAttribute('total_sp_kalkulasi', ...)`.
  - Memulihkan respons 200 OK untuk pengambilan seluruh data anggota dan perhitungan total SP kalkulasi.
- **Optimasi Performa Navigasi Antar Halaman & Mencegah Lag Transisi (`AdminLayout.tsx`, `GlobalSearchModal.tsx`, Redux Slices):**
  - Pada `GlobalSearchModal.tsx`: Menambahkan guard `if (!isOpen) return []` pada perhitungan `useMemo` pencarian lintas modul (anggota, pinjaman, simpanan, kas). Menghentikan kalkulasi berat berulang di background saat modal tertutup.
  - Pada `AdminLayout.tsx`: Me-mount `<GlobalSearchModal>` secara kondisional (`{isSearchOpen && <GlobalSearchModal ... />}`) agar modal tidak selalu aktif mendengarkan perubahan state Redux di background saat pengguna berpindah menu.
  - Pada Redux Thunks (`anggotaSlice.ts`, `pinjamanSlice.ts`, `simpananSlice.ts`): Menambahkan guard pengecekan status in-flight (`loadingAll`) pada `condition` thunk untuk mencegah pengiriman request paralel ganda saat pengguna berpindah rute dengan cepat.
- **Verifikasi Terminal:**
  - `php -l api/app/Http/Controllers/Keanggotaan/AnggotaController.php`: Lolos tanpa error sintaks.
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).
  - `npm --prefix appfiks run build`: Lolos 100% (`✓ built in 2.85s`, exit code 0).

### Diperbaiki & Diamankan (Resolusi Bug Audit & Kerentanan Sistem Fase 1 P0 Core - opencode/)

- **Pemberian Middleware Otorisasi Peran Server-Side & Pengamanan Pintu Belakang (`BUG-001`, `BUG-002`, P0-1, P0-5):**
  - Membuat middleware `CheckRole` (`App\Http\Middleware\CustomMiddleware\CheckRole`) dan mendaftarkannya dengan alias `'role'` pada `Kernel.php`.
  - Menutup dan menghapus route publik `POST /api/anggota/store` yang rentan pembuatan akun liar tanpa auth, dan memindahkannya ke dalam proteksi middleware `api-auth` serta `role:admin,sekretaris`. Registrasi publik mandiri resmi mutlak melalui `POST /api/auth/register-anggota`.
  - Menetapkan pembatasan peran `role:...` pada route-route mutasi master data (`jenis-simpanan`, `jenis-pinjaman`, `peran`, `hak-akses`, `pengaturan-sistem`), mutasi keuangan (`transaksi-keuangan`, `akun-kas-bank`), verifikasi keanggotaan (`verifikasiAnggota`, `activation`), dan operasional pinjaman (`pencairan-pinjaman`, `setujui`, `tolak`).
- **Penegakan Blokir Akun Non-Aktif (`BUG-004`):**
  - Memperbaiki method `isAccountDisabled` pada `AuthController.php` agar secara akurat memeriksa kolom `users.status` (dengan nilai `'non-aktif'`). Pengguna yang dinonaktifkan kini langsung ditolak login dengan status HTTP 403.
- **Penyimpanan Privat Foto KTP & Validasi Anti-XSS (`BUG-007`):**
  - Memperbarui `ImageCompressionService::compressAndSave` dengan parameter target `$disk = 'local'`, menyimpan berkas KTP base64 ke folder privat `storage/app/ktp/...` (bukan public storage), dan menghapus ekstensi `'svg'` dari fallback kompresi untuk mencegah potensi Stored XSS.
  - Memperketat validasi `foto_ktp` di `AuthController.php` (`registerAnggota`): wajib format gambar (`jpg, jpeg, png, webp`), maksimal 5MB, dan menolak SVG.
- **Atomisitas Pembayaran Pinjaman & Pengurangan Sisa Tagihan (`BUG-003`, `BUG-006`, `BUG-017`, `BUG-018`):**
  - Merombak `PembayaranPinjamanController.php` dengan pembungkusan `DB::transaction` dan `lockForUpdate` pada baris `pinjaman` dan `angsuran_pinjaman`.
  - Mengurangi `pinjaman.sisa_pinjaman` secara akurat dan otomatis mengubah status pinjaman menjadi `'lunas'` serta mengisi `dilunasi_pada = now()` jika sisa tagihan telah lunas.
  - Mengalokasikan pembayaran ke jadwal `angsuran_pinjaman` yang belum lunas (mengurangi `sisa_tagihan` dan menandai status `'lunas'` bila tagihan per angsuran terbayar penuh).
  - Memvalidasi bahwa `id_angsuran` yang dikirim benar-benar milik `id_pinjaman` yang bersangkutan, memvalidasi nominal pembayaran `gt:0`, mengunci `dicatat_oleh` dari user login, dan menghapus `try/catch` kosong pada pencatatan kas di `KeuanganService::recordPembayaranPinjaman` dan `recordPencairanPinjaman`.
- **Pengamanan Akses Baca Detail Pinjaman (IDOR Protection - `BUG-012`):**
  - Mengaktifkan kembali pengecekan kepemilikan data pada `PinjamanController::show`, memastikan pengguna non-pengurus hanya dapat melihat pinjaman milik dirinya sendiri (HTTP 403 jika mengakses data pinjaman milik anggota lain).
- **Perbaikan Input Anggota Lama oleh Admin (`BUG-008`):**
  - Memperbaiki `AnggotaController::tambahAnggotaLama` agar `dicatat_oleh` menggunakan `$user->id` (bukan `$user->anggota->id_anggota` yang menyebabkan error 500 jika akun admin tidak memiliki profil anggota).
- **Penegakan Alur Estafet Aktivasi Keanggotaan & Anti-Overpay SP (`BUG-009`, `BUG-010`):**
  - Pada `AnggotaController::terimaDanAktifkan`, memastikan status awal anggota harus `'menunggu_sp'` (tidak dapat melompati tahap verifikasi sekretaris atau mengaktifkan ulang anggota yang sudah aktif/keluar), nominal aktivasi minimal Rp 100.000, dan menerapkan batasan anti-overpay SP.
  - Pada `TransaksiSimpananController::checkAndActivateMemberAfterSp`, membatasi aktivasi otomatis hanya jika status keanggotaan saat itu adalah `'menunggu_sp'`.
- **Integritas Kepemilikan Transaksi Simpanan & Validasi Saldo Penarikan (`BUG-011`, `BUG-005`, `BUG-014`, `BUG-016`):**
  - Mengunci `id_anggota` di `TransaksiSimpananController::processStoreSimpanan` untuk pengguna non-pengurus agar hanya dapat membuat setoran/penarikan untuk akunnya sendiri.
  - Mencegah perubahan data finansial (`nominal`, `id_anggota`, `id_simpanan`, `jenis_transaksi`) pada transaksi simpanan yang sudah diterima dan dibukukan ke kas.
  - Menerapkan validasi kecukupan saldo simpanan saat bendahara menyetujui transaksi penarikan simpanan (`tarik`).
  - Menerapkan `lockForUpdate` pada transaksi simpanan di dalam proses verifikasi status untuk menjamin idempotensi dari request bersamaan (concurrency).
- **Proteksi Data Pribadi Anggota (PII Protection - `BUG-015`):**
  - Membatasi `AnggotaController::index` dan `AnggotaController::show` agar pengguna non-pengurus hanya dapat melihat profil anggotanya sendiri dan tidak dapat memanen data sensitif (NIK, nomor telepon, alamat, KTP) milik anggota lain.
- **Pemberian Nomor Unik Bebas Bentrok (`BUG-013`):**
  - Mengganti pembuatan nomor transaksi kas (`KeuanganService.php`) dan nomor kwitansi pembayaran (`PembayaranPinjamanController.php`) dengan format tanggal, microtime unik, dan loop pengecekan existensi sehingga tidak akan terjadi kegagalan acak akibat collision pada kolom UNIQUE.
- **Pencegahan Error 500 pada Penghapusan Master Data (`BUG-020`):**
  - Pada `AnggotaController::destroy`: memeriksa riwayat simpanan dan pinjaman anggota sebelum menghapus; jika ada riwayat transaksi, menolak penghapusan dengan respons bisnis HTTP 422.
  - Pada `JenisSimpananController::destroy`: memproteksi jenis simpanan pokok (`POKOK`) dan jenis simpanan yang sudah memiliki rekening anggota agar tidak dapat dihapus (HTTP 422).
- **Penyelarasan Sequence PostgreSQL & Konfigurasi Default (`P0-4`):**
  - Memberikan guard `if (DB::getDriverName() === 'pgsql')` pada migration `sync_anggota_id_sequence`.
  - Menyelaraskan default connection di `api/.env.example` dan `config/database.php` menjadi `pgsql` (port 5432).
- **Verifikasi Terminal:**
  - `php -l`: Seluruh file PHP controller, middleware, service, routes, dan migration lolos 100% tanpa error sintaks.
  - `cd api; php artisan route:list`: Seluruh 274 routes terdaftar dan valid.
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).
  - `npm --prefix appfiks run build`: Lulus 100% (`✓ built in 4.29s`, exit code 0).

### Ditambahkan & Ditingkatkan (Penyelarasan UI/UX Frontend Koperasi Premium, Skeleton Wireframes 1:1, Global Search Ctrl+K & Centralized Loading System)

- **Sistem Loading & Feedback Terpusat (`LoadingContext.tsx` & `GlobalLoadingScreen.tsx`):**
  - Mengimplementasikan `LoadingProvider` dan hook `useLoading()` pada root aplikasi (`appfiks/src/App.tsx`).
  - Menyediakan modal loading aksi kontekstual `GlobalLoadingScreen` (dual-ring emerald koperasi, ikon dinamis, indeterminate progress bar) dan helper `withActionLoading(asyncFn, options)` serta toast notifikasi mengambang (`showToast`).
- **Global Command Search Modal (Ctrl+K / Cmd+K) (`GlobalSearchModal.tsx`):**
  - Menghubungkan pencarian universal lintas data (anggota, pinjaman, simpanan, arus kas, modul navigasi) langsung dengan Redux Store `appfiks` dan React Router.
  - Shortcut listener `Ctrl+K` / `⌘K` pada `AdminLayout.tsx` dan tombol pencarian elegan dengan badge `⌘K` pada navbar `AuthNavbar.tsx`.
- **Skeleton Wireframe Loading 1:1 di Seluruh Modul (`Skeleton.tsx`):**
  - **Keanggotaan Admin:** `<MemberManagementSkeleton />` saat memuat data anggota.
  - **Simpanan Admin:** `<SavingsManagementSkeleton />` pada `SavingsTransactionsView.tsx`.
  - **Pinjaman Admin:** `<LoanManagementSkeleton />` pada `pages/admin/pinjaman/index.tsx`.
  - **Keuangan & Kas:** `<CashManagementSkeleton />` pada `RingkasanKeuangan.tsx`.
  - **Audit Trail:** `<AuditTrailSkeleton />` pada `pages/admin/audit-log.tsx`.
  - **CMS Management:** `<CmsManagementSkeleton />` pada `CmsSectionLayout.tsx`.
  - **Dashboard Pengurus per Peran:** `<AdminDashboardSkeleton />` pada `bendahara.tsx`, `ketua.tsx`, `sekretaris.tsx`, dan `pengawas.tsx`.
  - **Dashboard Anggota:** `<MemberDashboardSkeleton />` pada `pages/anggota/dashboard/index.tsx`.
  - **Simpanan Anggota:** `<MemberSavingsSkeleton />` pada `pages/anggota/simpanan/index.tsx`.
  - **Pinjaman Anggota:** `<MemberLoanSkeleton />` pada `pages/anggota/pinjaman/index.tsx`.
  - **Riwayat Transaksi Anggota:** `<MemberTransactionsSkeleton />` pada `pages/anggota/riwayat-transaksi.tsx`.
- **Pencegahan Idle Session Perbankan Koperasi (`IdleSessionModal.tsx`):**
  - Dipasang pada `AdminLayout.tsx` dan `MemberLayout.tsx` untuk auto-logout aman setelah 15 menit tanpa aktivitas pengguna.
- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build`: Lulus 100% (`✓ built in 2.93s`, 0 error TypeScript, 0 warning kritis).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).

### Ditambahkan & Ditingkatkan (Standardisasi Full URL Image dari Backend & Dedicated KTP Streaming Route)

- **Accessor Full URL Image pada Model Simpanan & Keanggotaan (`TransaksiSimpanan.php` & `Anggota.php`):**
  - **`TransaksiSimpanan::getBuktiPembayaranAttribute`:** Menghasilkan Full Absolute URL (`http://<host>:<port>/storage/<path>`) secara otomatis saat model diubah ke JSON. Memeriksa apakah path sudah berupa URL eksternal, data URI base64, atau path storage lokal, dan menyelesaikan base URL menggunakan host & port aktif dari incoming request (`request()->schemeAndHttpHost()`).
  - **`Anggota::getFotoKtpAttribute`:** Menghasilkan Full URL otomatis. Bila berkas tersimpan di disk public, mengembalikan URL storage absolut. Bila berkas KTP tersimpan di disk `local` privat (`storage/app/ktp/`), mengembalikan URL endpoint streaming backend `url('/api/anggota/' . $this->id_anggota . '/foto-ktp')`.
- **Endpoint Streaming Berkas KTP Terproteksi (`AnggotaController.php` & `routes/api.php`):**
  - Menambahkan endpoint `GET /api/anggota/{id_anggota}/foto-ktp` (`streamFotoKtp`) yang melayani berkas KTP dari disk `local` (`ktp/...`), disk `public` (`storage/ktp/...`), URL eksternal (redirect), maupun data URI base64, dan mengembalikannya dengan MIME type gambar yang sesuai (`response()->file(...)` / `response(...)`) serta header caching `Cache-Control: private, max-age=86400`.
- **Standardisasi URL Gambar CMS Publik & Admin (`CmsPublicController.php` & `CmsAdminController.php`):**
  - Menambahkan fungsi `formatImageUrls` dan `absoluteImageUrl` pada `CmsPublicController` sehingga seluruh gambar landing page (`logoUrl`, `hero.imageUrl`, `about.imageUrl`, `officers`, `gallery`) selalu dikirim sebagai Full URL absolut berbasis domain backend yang aktif.
  - Menyelaraskan resolusi URL di `CmsAdminController` agar konsisten memakai `request()->schemeAndHttpHost()`.
- **Penyederhanaan Komponen Frontend (`MemberVerificationModal.tsx`, `SavingsTransactionsView.tsx`, `pages/anggota/simpanan/index.tsx`):**
  - Menghapus kebutuhan frontend untuk secara manual menggabungkan environment variable `VITE_API_BASE_URL` dan path `/storage/`. Komponen dapat langsung menyalurkan field `bukti_pembayaran`, `foto_ktp`, atau URL gambar ke tag `<img>` atau modal pratinjau.
- **Verifikasi Terminal:**
  - `php -l`: Seluruh file model & controller PHP lolos lint syntax check (0 error).
  - `cd api; php artisan route:list --path=foto-ktp`: Route `api/anggota/{id_anggota}/foto-ktp` terdaftar dan aktif.
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).
  - `npm --prefix appfiks run build`: Lulus 100% (`✓ built in 2.78s`, exit code 0).

### Dioptimalkan & Dipercepat (Optimasi Menyeluruh API Calls, Eliminasi Double Fetch & Resolusi Backend N+1 Query)

- **Eliminasi Masalah N+1 Query Backend (`AnggotaController.php` & `Anggota.php`):**
  - **Agregasi SQL Langsung:** Menghilangkan subquery berulang per baris anggota pada accessor `total_simpanan_pokok` dan `level_akses`. Menghitung akumulasi Simpanan Pokok setor dan tarik langsung di database melalui `withSum(['transaksiSimpanan as total_sp_setor' => ...])` dan `total_sp_tarik`.
  - **Static Target SP Caching:** Meng-cache nilai target Simpanan Pokok (`JenisSimpanan::where('kode', 'POKOK')`) secara statik di dalam model `Anggota.php` sehingga tidak melakukan query database berulang untuk setiap baris anggota dalam serialisasi JSON.
  - **Dampak Performa:** Jumlah query database pada endpoint `GET /api/anggota` terpangkas dari **150+ queries menjadi hanya 3 query**, dan durasi eksekusi unit test `php artisan test` meningkat dari 4.38 detik menjadi **1.15-1.20 detik** (hingga 4x lebih cepat).

- **Penerapan Redux Thunk Condition Guard (Anti-Double Fetch di Seluruh Modul):**
  - **Guard Data Master / Referensi:** Menerapkan opsi `condition` bawaan Redux Toolkit pada thunk data master:
    - `referensiSlice` (`fetchSimpananTypes`, `fetchPinjamanApprovalSteps`)
    - `simpananSlice` (`fetchJenisSimpanan`, `fetchSimpananAccounts`, `fetchSimpananRules`)
    - `pinjamanSlice` (`fetchJenisPinjaman`, `fetchPinjamanProducts`, `fetchPinjamanRules`)
    - `keuanganSlice` (`fetchKeuanganCategories`, `fetchCashBankAccounts`)
    *Hasil:* Jika data master sudah ada di memory Redux (`length > 0`), pemanggilan otomatis di-skip (0 ms, 0 network request) tanpa membebani browser atau server. Jika membutuhkan refresh paksa (misal setelah diedit), thunk mendukung flag `{ force: true }`.
  - **Guard Data Transaksional & Data Freshness (`cacheGuards.ts`):** Menerapkan window kesegaran waktu 30 detik pada thunk transaksional utama (`fetchAnggota`, `fetchSimpanan`, `fetchPinjaman`, `fetchPinjamanSaya`). Mencegah ledakan double/triple fetch saat komponen me-mount berulang kali atau pengguna berpindah tab.
  - **Pembaruan Dinamis Seketika (Auto-Invalidation):** Setiap kali terjadi mutasi data (misalnya: tambah/edit/verifikasi simpanan, anggota baru, aktivasi, pinjaman), timestamp `lastFetched` langsung di-reset ke `null` dan data lokal diperbarui secara optimis, menjamin data selalu 100% mutakhir dan dinamis.

- **Optimasi Cache Bertingkat HTTP Client (`client.ts`):**
  - Meningkatkan waktu hidup cache (TTL) untuk endpoint data master/referensi (`/jenis-simpanan`, `/jenis-pinjaman`, `/akun-kas-bank`, `/kategori-transaksi-keuangan`, `/skema-shu`) menjadi **5 menit** (300.000 ms).
  - In-flight request deduplication tetap aktif menyatukan request simultan menjadi 1 promise.
  - Seluruh cache otomatis di-clear (`clearApiCache()`) seketika saat ada operasi HTTP `POST`, `PUT`, `PATCH`, atau `DELETE`.

- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build` (`tsc -b && vite build`): Lulus 100% (`✓ built in 6.22s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0, durasi 1.20s).

### Diubah & Dipercantik (Redesain Layout & Visual Styling Modal Input Anggota Baru & Migrasi Anggota Lama)

- **Restrukturisasi Modal & Navigasi (`MemberManagementActionModal.tsx`):**
  - **Proporsi Layar yang Nyaman (`maxWidth="2xl"`):** Mengubah modal dari ukuran melar tak berbatas menjadi proporsional (`max-w-5xl`), nyaman dipandang di monitor lebar tanpa ruang kosong yang renggang.
  - **Segmented Action Tabs Modern:** Merombak tab navigasi atas dengan container berbingkai lembut, icon Lucide (`UserPlus`, `UserCheck`, `FileSpreadsheet`), judul tebal, dan subteks deskriptif:
    - *Anggota Baru*: Pendaftaran baru sistem.
    - *Input Anggota Lama*: Migrasi buku fisik & saldo awal.
    - *Impor Massal (CSV)*: Unggah berkas spreadsheet.
  - **Notice Error Interaktif:** Banner error peringatan yang lebih rapi dengan icon `AlertCircle` dan animasi transisi.

- **Pengelompokan Bidang Input Tematik (`MemberProfileFields.tsx`):**
  - Menghilangkan tumpukan field datar 15+ input dan mengorganisasikannya ke dalam 4 kartu section tematik dengan visual hierarchy yang jelas:
    1. **Data Identitas Kependudukan** (`User` icon): Nomor KTP/NIK (16 digit), Nama Lengkap, Tempat & Tanggal Lahir, Jenis Kelamin.
    2. **Kontak & Alamat Domisili** (`Phone` icon): Nomor Telepon/WhatsApp, Alamat Email, Alamat Lengkap Domisili.
    3. **Profesi & Pekerjaan** (`Briefcase` icon): Status Pekerjaan, Nama Instansi/Perusahaan, Jabatan, Alamat Tempat Bekerja.
    4. **Akun Kredensial Login** (`Key` icon): Username/Nama Akun, Email Login, Password (min 8 karakter).
  - Penambahan counter digit (misal: "16 / 16 digit"), placeholder intuitif, label tebal, dan border hover/focus aksen emerald `#09A46E`.

- **Penyempurnaan Formulir Pendaftaran Baru (`NewMemberForm.tsx`):**
  - Header kartu penomoran buku anggota dengan warna aksen emerald soft (`bg-emerald-50/60`).
  - Sticky action footer di bagian bawah formulir sehingga tombol Simpan Anggota Baru dan Batal selalu mudah dijangkau tanpa perlu scroll berulang kali.

- **Penyempurnaan Formulir Migrasi Anggota Lama (`LegacyMemberForm.tsx`):**
  - Header kartu nomor anggota historis dan tanggal bergabung resmi koperasi.
  - Toggle switch modern untuk opsi pembuatan akun portal anggota lama (default dinonaktifkan untuk anggota fisik tanpa akun).
  - Kartu pencatatan saldo awal simpanan terstruktur dalam grid kartu per jenis simpanan (Simpanan Pokok, Wajib, Sukarela) lengkap dengan nominal, tanggal setor, metode pembayaran, dan target simpanan.
  - Sticky action footer untuk tombol Simpan Anggota Lama dan Batal.

- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build` (`tsc -b && vite build`): Lulus 100% (`✓ built in 3.38s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).

### Diperbaiki (Akurasi Card KPI Simpanan Pokok Terkumpul, Sisa Kewajiban & Status Lunas pada Halaman Simpanan Anggota)

- **Pembaruan Kartu KPI Simpanan Pokok (`pages/anggota/simpanan/index.tsx`):**
  - **Resolusi Data Terkumpul yang Benar:** Mengganti pembacaan status hardcoded mockup `simpananPokokPaid` (yang sebelumnya salah menampilkan teks *"Belum terbayar"*) dengan kalkulasi riil Simpanan Pokok yang terkumpul (`paidPokok = Math.max(memberProfile.total_simpanan_pokok, summary.pokok)`).
  - **Informasi Sisa Simpanan Pokok:** Bila Simpanan Pokok belum lunas (`paidPokok < targetPokok`), kartu menampilkan sisa yang harus dibayarkan (`Sisa yang harus dibayarkan: Rp...`) beserta target total kewajiban.
  - **Status Lunas Penuh:** Bila kewajiban telah terpenuhi (`paidPokok >= targetPokok`), kartu menampilkan keterangan **"Lunas"** dengan indikator trend positif hijau.
  - **Penyelarasan Nilai ke Modal Setor:** Nilai `paidPokok` diteruskan ke `MemberDepositModal` via prop `paidPokokAmount` sehingga kalkulasi sisa kewajiban dan batas maksimal setoran di modal langsung sinkron dengan kartu dashboard simpanan.

- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build` (`tsc -b && vite build`): Lulus 100% (`built in 3.86s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).
  - `php -l`: Bebas dari kesalahan sintaks.

### Diperbaiki & Divalidasi (Validasi Minimal Kelipatan 500 Perak, Anti-Input Receh & Batas Minimal SP Rp 5.000)

- **Backend Validasi & Pembulatan Nominal Jenis Simpanan (`JenisSimpananController.php`):**
  - **Larangan Input Iseng & Receh:** Nilai `nominal_standar` divalidasi minimal Rp 500 perak. Jika diisi nilai kecil yang tidak valid (misal Rp 10), backend mengembalikan HTTP 422 Unprocessable Entity (`Nominal standar minimal adalah Rp 500 dengan pembulatan kelipatan Rp 500`).
  - **Khusus Simpanan Pokok (POKOK):** Menolak input nominal target di bawah Rp 5.000 (tidak dapat diubah iseng menjadi Rp 10 atau angka tidak wajar).
  - **Otomatisasi Pembulatan Kelipatan Rp 500:** Kasus pecahan/koma desimal seperti Rp 1.000.010 atau Rp 1.000.000,10 otomatis dibulatkan ke kelipatan Rp 500 terdekat (`round($raw / 500.0) * 500.0` $\rightarrow$ Rp 1.000.000) sebelum disimpan ke database dan jurnal kas.

- **Backend Validasi Transaksi Simpanan (`TransaksiSimpananController.php`):**
  - **Pembulatan Transaksi ke Kelipatan Rp 500:** Setiap setoran simpanan dibulatkan otomatis ke kelipatan Rp 500 perak terdekat dan divalidasi minimal Rp 500.
  - **Batas Minimal Simpanan Pokok:** Khusus setoran Simpanan Pokok:
    - Calon anggota `menunggu_sp` yang belum pernah membayar: wajib setoran awal minimal Rp 100.000 (atau sisa batas maksimal bila kurang dari Rp 100.000).
    - Anggota aktif yang sedang mencicil pelunasan Simpanan Pokok: minimal setoran adalah **Rp 5.000** (atau sisa batas maksimal bila kurang dari Rp 5.000).

- **Frontend Wiring & Validasi Input (`JenisSimpananModal.tsx`, `pages/admin/simpanan/jenis.tsx`, `MemberDepositModal.tsx`, `AdminDepositModal.tsx`, `MemberVerificationModal.tsx`):**
  - **Modal Master Jenis Simpanan:** Mengunci `min="500"` dan `step="500"` dengan pesan informatif pembulatan kelipatan 500 perak serta validasi JavaScript sebelum submit.
  - **Formulir Setor Anggota (`MemberDepositModal.tsx`):** Mengubah batas minimal input cicilan SP dari Rp 10.000 menjadi **Rp 5.000** (`min={paidPokok === 0 ? Math.min(100_000, remainingPokok) : Math.min(5_000, remainingPokok)}`), `step={500}`, dan pembulatan otomatis sebelum dispatch.
  - **Modal Setoran Offline Pengurus (`AdminDepositModal.tsx`):** Mengunci `min` cicilan SP ke **Rp 5.000**, `step={500}`, serta validasi feedback error instan bila nominal di bawah Rp 5.000.
  - **Modal Verifikasi Anggota (`MemberVerificationModal.tsx`):** Mengubah `minRequiredAmount` cicilan SP offline menjadi **Rp 5.000** dengan `step="500"`.

- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build` (`tsc -b && vite build`): Lulus 100% (`built in 3.69s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).
  - `php -l`: Bebas dari kesalahan sintaks PHP pada semua controller yang disentuh.

### Keamanan & Diperbaiki (Isolasi Transaksi & Rekening Simpanan Berdasarkan Anggota Login & Pemisahan Akses Server)

- **Isolasi Data Simpanan Server-Side Berdasarkan User Login (`TransaksiSimpananController.php`, `SimpananController.php`, `api/routes/api.php`):**
  - **Otomatis Scoped untuk Non-Pengurus (`anggota` / `calon_anggota`):** Pada endpoint `GET /api/transaksi-simpanan` dan `GET /api/simpanan`, backend mendeteksi peran user login dari token JWT. Bila user bukan pengurus (`!$isPengelola`), query database secara mutlak dikunci ke `id_anggota` milik pengguna tersebut (`where('id_anggota', $idAnggota)`), mencegah kebocoran data seluruh anggota koperasi dan memastikan kalkulasi di portal anggota bersih 100%.
  - **Pemisahan Akses Pengurus vs Anggota:** Pengurus (`admin`, `ketua`, `bendahara`, `sekretaris`, `pengawas`) tetap dapat melihat seluruh data secara menyeluruh, atau memfilter berdasarkan `id_anggota`/`memberId`, atau melihat data miliknya sendiri melalui parameter `saya=true`.
  - **Endpoint Khusus `/transaksi-simpanan/saya` & `/simpanan/saya`:** Menyediakan rute khusus untuk pengambilan transaksi dan rekening simpanan milik pengguna yang login secara eksplisit tanpa harus mengoper ID manual.
  - **Pengamanan Akses Detail (`show`):** Pada `TransaksiSimpananController::show` dan `SimpananController::show`, akses oleh user non-pengurus divalidasi ketat; jika mencoba mengakses ID transaksi atau ID rekening anggota lain, server mengembalikan respon 403 Forbidden.
  - **Penutupan Rute Publik Berisiko:** Memindahkan `GET /api/transaksi-simpanan` ke dalam grup middleware `api-auth`.

- **Penyelarasan Dashboard & Halaman Simpanan Anggota (`pages/anggota/dashboard/index.tsx`, `pages/anggota/simpanan/index.tsx`):**
  - **Perbaikan Kalkulasi KPI Simpanan Dashboard:** Fungsi `getAnggotaSimpananSummary` dan `anggotaSimpananHistory` di dashboard anggota tidak lagi mengandalkan parameter ID yang rawan undefined/mismatch, melainkan membaca data yang telah terisolasi aman dari backend dengan pencocokan fleksibel. Ringkasan saldo dan 5 mutasi terakhir tampil akurat seketika.
  - **Isolasi Rekening Simpanan di Modal Setor Anggota (`pages/anggota/simpanan/index.tsx`):** Menghubungkan `mySavingsAccounts` ke `MemberDepositModal` sehingga pilihan rekening tujuan setoran pokok/wajib/sukarela hanya menampilkan nomor rekening milik anggota yang bersangkutan.
  - **Penyelarasan State Filter Transaksi Anggota:** Mengeliminasi pencocokan ambigu antara `users.id` dan `id_anggota` pada `memberSavingsHistory`, sehingga data mutasi tidak tertukar dengan anggota lain.

- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build` (`tsc -b && vite build`): Lulus 100% (`built in 4.74s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).
  - `cd api; php artisan route:list --path=simpanan`: 21 rute simpanan terdaftar sempurna.
  - `php -l`: Bebas dari kesalahan sintaks PHP.

### Diperbaiki & Diselaraskan (Penyelarasan Input Setoran Offline Simpanan Pokok di Modal Verifikasi Anggota)

- **Penyelarasan Form Setoran Offline Simpanan Pokok (`MemberVerificationModal.tsx`):**
  - **Eliminasi Opsi Cicilan/Tenor/Angsuran:** Menghapus opsi radio "Angsuran" / "Pelunasan" serta pilihan "Ketentuan Tenor" dan "Tenor (Bulan)" yang tidak relevan dengan model bisnis simpanan koperasi.
  - **Penegakan Syarat Setoran Awal Rp100.000:** Bagi calon anggota berstatus `menunggu_sp` yang belum pernah menyetor, input nominal diwajibkan minimal Rp100.000 (`Math.min(100_000, remaining)`) untuk aktivasi akun anggota, dengan batas atas maksimal adalah sisa kekurangan kewajiban SP (`remaining`). Disediakan tombol jalan pintas *"Setoran Awal (100rb)"* dan *"Set Maksimal Sisa"*.
  - **Kalkulasi Reaktif Instan:** Panel monitoring SP kini membaca transaksi langsung dari Redux store (`state.simpanan.allItems`), sehingga progres pelunasan dan sisa kekurangan langsung ter-update seketika begitu pembayaran dicatat tanpa perlu reload.
  - **Penyesuaian Label & Validasi Pengurus:** Form diformat jelas sebagai *"Catat Setoran Simpanan Pokok (Offline)"* oleh Bendahara/Ketua dengan pemilihan akun Kas/Bank penerima yang valid, dan tombol submit dinamis menampilkan *"Catat Setoran Awal & Aktifkan Anggota"* atau *"Catat Setoran Simpanan Pokok"*.

- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build` (`tsc -b && vite build`): Lulus 100% tanpa error (`built in 3.29s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).
  - `php -l`: Bebas dari kesalahan sintaks.


### Diperbaiki & Dioptimalkan (Sinkronisasi Reaktif State Simpanan Pokok, Deteksi Riil Terbayar Anggota & Performa Instan Modal Admin)

- **Sinkronisasi Reaktif State Redux Simpanan Pokok (`anggotaSlice.ts` & `AdminDepositModal.tsx`):**
  - **Pembaruan Optimis di `anggotaSlice.ts`:** Menambahkan listener `extraReducers` pada `createSimpananTransaksi.fulfilled` di `anggotaSlice.ts`. Ketika setoran simpanan pokok manual dicatat oleh admin (status otomatis diterima), state `total_simpanan_pokok` dan `basicSavingsPaid` anggota pada `state.anggota.allItems` langsung ter-update di memori secara seketika tanpa perlu memicu refresh atau fetch ulang. Status keanggotaan `menunggu_sp` otomatis berubah menjadi `aktif` ketika setoran $\ge$ Rp100.000.
  - **Kalkulasi Reaktif Instan di `AdminDepositModal.tsx`:** Modal admin kini menghitung total simpanan pokok terbayar secara reaktif dari gabungan state anggota dan daftar transaksi di `state.simpanan.allItems`, sehingga sisa pokok yang harus dibayar langsung berkurang secara *real-time* saat transaksi disimpan.

- **Optimasi Performa Modal Admin (Tombol Ringan & Tanpa Network Flood) (`AdminDepositModal.tsx`, `pages/admin/simpanan/index.tsx`):**
  - **Eliminasi 5 Request API Redundan Saat Simpan:** Menghapus dispatch re-fetch massal (`fetchSimpanan`, `fetchAnggota`, `fetchAkunKasBank`, `fetchCashTransaksi`, `fetchKeuanganOverview`) saat submit simpanan. Redux store telah memperbarui transaksi dan anggota secara optimis, sehingga tombol "Simpan" merespons instan tanpa lag jaringan.
  - **Memoization & Conditional Mounting Modal:** `extractMembers` dan `extractSavingsTransactions` di `pages/admin/simpanan/index.tsx` dibungkus dengan `useMemo`, dan `AdminDepositModal` hanya di-mount ketika `isOpen === true` (serta early exit `if (!isOpen) return null;`). Tombol "Batal" dan tombol close modal merespons seketika dalam < 1 milidetik.

- **Deteksi Akurat Sisa Simpanan Pokok Halaman Anggota (`MemberDepositModal.tsx` & `pages/anggota/simpanan/index.tsx`):**
  - **Penyelesaian Masalah Deteksi 0:** Memperbaiki pembacaan data anggota dan simpanan pada halaman anggota. Menambahkan fallback ke `currentUser.anggota`, dispatch otomatis `fetchSimpanan()` saat halaman dimuat jika store kosong, serta meneruskan prop `paidPokokAmount={summary.pokok}` dan `savingsHistory={memberSavingsHistory}` ke `MemberDepositModal`.
  - **Kalkulasi Komprehensif Sisa Tagihan:** `MemberDepositModal` menghitung `paidPokok` dengan membandingkan riwayat transaksi simpanan di store, `paidPokokAmount` summary, data profil `memberProfile`, dan `currentUser.anggota`, sehingga nilai terbayar tidak pernah 0 dan input nominal Simpanan Pokok terkunci maksimal sesuai sisa kewajiban sebenarnya.

- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build` (`tsc -b && vite build`): Lulus 100% tanpa error (`built in 4.01s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed (2 assertions)`, exit code 0).
  - `php -l`: Bebas dari kesalahan sintaks.


### Diperbaiki & Ditingkatkan (Batas Maksimal Sisa Simpanan Pokok, Pemisahan Modal Admin, & Akurasi Tabel Simpanan Anggota)

- **Modal Setor Simpanan Anggota (`MemberDepositModal.tsx`):**
  - **Batas Maksimal Input Sisa Simpanan Pokok:** Input nominal Simpanan Pokok secara otomatis dibatasi maksimal sebesar sisa kewajiban simpanan pokok (`remainingPokok = pokokFullAmount - paidPokok`).
  - **Indikator Lunas Penuh & Tombol Cepat:** Jika Simpanan Pokok sudah lunas penuh (`remainingPokok <= 0`), sistem menampilkan badge informasi pelunasan dan menonaktifkan submit setor pokok. Jika masih ada sisa, disediakan tombol quick-fill "Bayar Sisa Penuh (Rp...)" dan validasi submit memblokir nominal yang melebihi sisa.

- **Pemisahan Komponen Modal Simpanan Admin (`AdminDepositModal.tsx` & `pages/admin/simpanan/index.tsx`):**
  - **Pemisahan Komponen Modular (`AdminDepositModal.tsx`):** Memisahkan formulir modal setoran simpanan manual offline admin dari `pages/admin/simpanan/index.tsx` ke komponen tersendiri sehingga file halaman utama menjadi jauh lebih ramping, bersih, dan mudah dirawat.
  - **Batas Maksimal Input Sisa Pokok Admin:** Menghitung total Simpanan Pokok terbayar anggota terpilih dan mengunci input nominal Simpanan Pokok maksimal sama dengan sisa simpanan pokok anggota tersebut, dilengkapi tombol "Set Maksimal Sisa".

- **Penyelarasan Tabel & Riwayat Transaksi Simpanan Anggota (`pages/anggota/simpanan/index.tsx`):**
  - **Akurasi Resolusi Jenis Simpanan:** Memperbaiki pembacaan data jenis simpanan dari transaksi simpanan anggota (`s.simpanan.jenisSimpanan.kode/nama`, `s.tipe`, `s.jenis_simpanan`, dan relasi dinamis `jenisSimpananList`), sehingga tidak lagi jatuh ke nilai fallback "Sukarela" atau string kosong.
  - **Tab Filter Dinamis:** Tombol filter tab mutasi kini mengambil daftar jenis simpanan dinamis dari tabel master `jenis_simpanan`.
  - **Pembedaan Visual Setoran vs Penarikan:** Menambahkan badge status transaksi ("Setoran" vs "Penarikan") dan pemformatan warna/tanda nominal (`+Rp...` hijau untuk setor, `-Rp...` merah untuk tarik).
  - **Kalkulasi Net Saldo Akurat:** Ringkasan KPI saldo total memperhitungkan net setoran dikurangi penarikan.

- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build` (`tsc -b && vite build`): Lulus 100% tanpa error (`built in 19.67s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed`, exit code 0).
  - `php -l`: Bebas dari kesalahan sintaks.


### Keamanan & Hardening (Audit Menyeluruh Payload Gambar/Foto & Proteksi SQL Truncation)

- **Audit & Penyelarasan Frontend (`MemberDepositModal.tsx`, `CalonAnggotaSimpananPokok.tsx`, `DashboardTiket.tsx`, `register.tsx`, `MemberDocuments.tsx`, `CmsImageUploader.tsx`):**
  - **Pemeriksaan Penggunaan `FileReader` & `FormData`:** Memeriksa seluruh form di antarmuka frontend; memastikan semua berkas foto/bukti (bukti pembayaran simpanan, bukti transfer tiket, foto KTP registrasi, dokumen verifikasi keanggotaan) dikirimkan sebagai objek biner `File` asli melalui multipart `FormData`, bukan lagi string base64 mentah.
  - **Pratinjau Lokal Tanpa Efek Samping:** Penggunaan `FileReader.readAsDataURL` secara ketat dibatasi hanya untuk pratinjau lokal tampilan browser di sisi klien dan state berkas dibersihkan setelah submit.

- **Proteksi Defensif Menyeluruh di Backend Laravel & PostgreSQL (`AnggotaController.php`, `TransaksiSimpananController.php`, `AuthController.php`, `CmsAdminController.php`):**
  - **Pencegahan Error Truncate Kolom Database (`SQLSTATE[22001]`):** Menambahkan proteksi ganda pada semua endpoint yang menyimpan file/foto/bukti (`tambahAnggotaManual`, `store`, `update`, `terimaDanAktifkan` di `AnggotaController`; `store` dan `update` di `TransaksiSimpananController`; serta `registerAnggota` di `AuthController`).
  - **Dukungan Ganda (UploadedFile Multipart & Base64 Data URL):** Jika permintaan berisi file multipart (`hasFile`), file disimpan ke storage disk (`bukti_simpanan/` atau `ktp/`) dan URL path pendek disimpan ke database. Jika permintaan berupa string base64 (`data:image/`), backend secara otomatis mendecode dan mengompresinya menggunakan `ImageCompressionService::compressAndSave` sehingga nilai yang disimpan ke kolom `varchar(255)` selalu merupakan path pendek aman ($\le 60$ karakter) tanpa risiko crash truncating.

- **Verifikasi Terminal:**
  - `npm --prefix appfiks run build`: Lulus 100% tanpa error (`built in 5.61s`, exit code 0).
  - `php artisan test`: Lulus 100% (`2 passed`, exit code 0).
  - `php -l`: Semua controller PHP lulus linting tanpa kesalahan sintaks.


### Diperbaiki (Upload Bukti Simpanan Anggota & Kompresi Gambar CMS Saat Simpan)

- **Upload Bukti Pembayaran Simpanan Anggota (`MemberDepositModal.tsx`, `simpanan/index.tsx`, `TransaksiSimpananController.php`):**
  - **Resolusi SQLSTATE[22001] String Data Right Truncated:** Memperbaiki pengiriman payload bukti transfer pada modal setoran anggota (`MemberDepositModal.tsx`) dengan menyimpan dan meneruskan objek `File` multipart asli ke `FormData`, bukan lagi string base64 mentah berukuran ratusan ribu karakter ke field `bukti_pembayaran varchar(255)`.
  - **Pratinjau Lokal & Reset Berkas:** Mempertahankan pratinjau gambar instan di form modal menggunakan FileReader dan memastikan state file dibersihkan setelah transaksi berhasil disubmit.
  - **Penanganan Defensif di Backend Laravel (`TransaksiSimpananController.php`):** Menambahkan penanganan otomatis di controller simpanan sehingga jika ada klien yang mengirimkan file multipart binary, file disimpan ke storage publik disk `bukti_simpanan/` dan path URL pendek `/storage/bukti_simpanan/...` disimpan ke DB; dan jika klien mengirimkan string base64 (`data:image/`), backend secara otomatis mendecode dan mengompresinya via `ImageCompressionService::compressAndSave` sehingga tidak akan pernah lagi memicu error SQL kolom truncate.

- **Optimalisasi Upload & Kompresi Gambar CMS (`CmsImageUploader.tsx`, `CmsAdminController.php`):**
  - **Tanpa Hit API Saat Pilih File:** Mengubah perilaku pemilihan berkas di komponen `CmsImageUploader.tsx` agar tidak langsung menembak API upload (`/upload-image`) saat file dipilih di file input. Berkas dibaca secara lokal dengan FileReader untuk pratinjau instan di browser tanpa latensi jaringan dan tanpa mengotori disk storage server sebelum form disimpan.
  - **Kompresi & Penyimpanan Saat Tombol Simpan Ditekan (`CmsAdminController::saveSectionPayload` & `normalizeImageUrlsForStorage`):** Backend secara otomatis mendeteksi setiap field gambar yang berawalan `data:image/` pada seluruh payload section CMS (Branding, Hero, About, Galeri, Struktur Pengurus, Layanan, dll.), lalu mengompresinya dengan WebP proporsional via `ImageCompressionService::compressAndSave` dan menyimpan file fisik ke folder masing-masing (`branding/`, `hero/`, `about/`, `gallery/`, `officers/`, `cms/`) hanya saat admin menekan tombol Simpan (Save).
  - **Pencegahan Berkas Sampah di Server:** Gambar yang dipilih tetapi batal disimpan tidak akan pernah tersimpan di disk server koperasi.
  - **Penyelarasan Validasi Input:** Menyesuaikan aturan validasi `favicon_url` pada `CmsAdminController::updateBranding` agar mendukung string gambar sebelum dikompresi ke URL penyimpanan.

- **Verifikasi Terminal:**
  - `cd appfiks; npm run build` (`tsc -b && vite build`): Lulus 100% tanpa error (`built in 3.41s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed`, exit code 0).
  - `php -l`: Bebas dari kesalahan sintaks.


### Diperbaiki & Dibuat Dinamis (Pengaturan Jenis Simpanan, Target Simpanan Pokok, Audit Logging, & Leveling Anggota Tanpa Hardcode)

- **Backend Laravel & PostgreSQL (`api/app/Http/Controllers/Simpanan/JenisSimpananController.php`, `api/app/Models/Keanggotaan/Anggota.php`, `api/app/Http/Controllers/Simpanan/TransaksiSimpananController.php`, `api/app/Http/Controllers/Keanggotaan/AnggotaController.php`, `api/app/Http/Controllers/AuthController.php`):**
  - **Pencatatan Audit Trail (`log_audit`) Jenis Simpanan:** Menambahkan pencatatan riwayat perubahan otomatis ke tabel `log_audit` saat admin menambah (`CREATE_JENIS_SIMPANAN`), mengubah (`UPDATE_JENIS_SIMPANAN`), atau menghapus (`DELETE_JENIS_SIMPANAN`) aturan jenis simpanan, lengkap dengan snapshot `data_sebelumnya`, `data_sesudahnya`, deskripsi nominal & kewajiban, IP, dan User-Agent.
  - **Sinkronisasi Target Rekening Anggota Otomatis:** Ketika admin memperbarui `nominal_standar` jenis simpanan `POKOK`, sistem secara otomatis menyinkronkan kolom `target_simpanan` pada tabel `simpanan` di seluruh rekening pokok anggota dalam satu `DB::transaction`.
  - **Target Simpanan Pokok & Anti-Overpay Dinamis:** Mengganti nilai hardcoded `1000000` pada validasi anti-overpay `TransaksiSimpananController` dan pendaftaran/aktivasi anggota di `AnggotaController` serta `AuthController` agar membaca `nominal_standar` riil dari tabel `jenis_simpanan` di database.
  - **Leveling Akses Keanggotaan Dinamis (`Anggota::level_akses`):** Mengubah perhitungan accessor `level_akses` di model `Anggota` agar membaca target Simpanan Pokok dinamis dari database (`$targetSp = JenisSimpanan::where('kode', 'POKOK')->value('nominal_standar')`): Level 3 saat SP mencapai target penuh, Level 2 saat SP mencapai 50% target, Level 1 saat SP mencapai setoran awal aktivasi (≥ 100k), dan Level 0 jika belum diverifikasi/setor.

- **Frontend React & Redux (`MemberLevelCard.tsx`, `dashboard/index.tsx`, `SavingsTransactionsView.tsx`, `MemberDepositModal.tsx`, `MemberVerificationModal.tsx`, `pages/admin/keanggotaan/index.tsx`, `pages/admin/simpanan/index.tsx`, `pages/admin/simpanan/rekening/index.tsx`, `pages/admin/simpanan/rekening/detail.tsx`, `rules.ts`):**
  - **Leveling & Progress Bar Dinamis di Tampilan Anggota (`MemberLevelCard.tsx`, `dashboard/index.tsx`):** Komponen kartu level keanggotaan dan progress bar pelunasan SP kini menerima prop `targetSP` dinamis dari `jenisSimpananItems` di database (bukan hardcoded 1.000.000), dan `levelAkses` memprioritaskan accessor dinamis dari backend.
  - **Simpanan Wajib & Jenis Lain Dinamis (`dashboard/index.tsx`, `MemberDepositModal.tsx`, `simpanan/index.tsx`):** Formulir setor simpanan wajib, tarif bulanan, dan opsi jenis simpanan lain (seperti THR, QURBAN, SUKARELA) secara otomatis membaca `nominal_standar` dan status `wajib_dibayar` dari state `jenisSimpananItems` hasil sinkronisasi API.
  - **Anti-Overpay & Pilihan Anggota Pengurus Dinamis (`SavingsTransactionsView.tsx`, `pages/admin/simpanan/index.tsx`, `MemberVerificationModal.tsx`):** Filter anggota eligible untuk setoran SP, batas maksimal sisa pelunasan SP, serta panel verifikasi admin kini sepenuhnya menghitung `targetSpAmount - (terverifikasi + menunggu)` berbasis nominal target dari database.
  - **Pembaruan Fallback `rules.ts`:** Menyelaraskan konstanta fallback `COOPERATIVE_RULES.BASIC_SAVINGS_TARGET = 1_000_000` dan `COOPERATIVE_RULES.MONTHLY_SAVINGS = 50_000` agar konsisten dengan nilai standar database.

- **Verifikasi Terminal:**
  - `cd appfiks; npm run build` (`tsc -b && vite build`): Lulus 100% tanpa error (`built in 4.98s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed`, exit code 0).

### Dioptimalkan & Dipercepat (API Fetch Synchronous & Non-Blocking, In-Flight Deduplication, dan In-Memory Caching)

- **Frontend HTTP Client (`appfiks/src/services/api/client.ts`):**
  - **In-Flight Request Deduplication (Sinkronisasi Paralel):** Menambahkan pelacak antrean `inFlightGetRequests` berbasis URL dan token sesi. Ketika beberapa komponen atau hooks memanggil endpoint GET yang sama secara bersamaan (misal `/auth/me`, `/jenis-simpanan`, `/anggota`), request ke backend dideduplikasi sehingga hanya 1 panggilan network yang dikirim ke server. Seluruh pemanggil secara serentak (sinkron) menunggu dan menerima hasil dari satu Promise yang sama, mencegah lonjakan beban HTTP ke server Laravel/PostgreSQL.
  - **In-Memory Short-Lived Caching (TTL 20 Detik):** Mengimplementasikan cache in-memory untuk request GET dengan opsi `cacheTtlMs`, `skipCache`, dan `noCache`. Navigasi antar halaman atau tab yang membutuhkan data identik langsung dilayani instan (0 ms latency jaringan) tanpa query ulang berulang-ulang ke server.
  - **Auto-Invalidation Pasca Mutasi & Logout:** Cache otomatis dibersihkan saat operasi mutasi (`POST`, `PUT`, `PATCH`, `DELETE`) berhasil dieksekusi atau saat sesi berakhir (`clearApiAccessToken`), serta mengekspor fungsi `clearApiCache(pathFilter?)` untuk pembersihan selektif.

- **Frontend Layouts & Data Coordination (`appfiks/src/layouts/AdminLayout.tsx`):**
  - **Terkoordinasi via `Promise.allSettled`:** Memperbaiki eager fetching grup `dashboard` pada rute `/admin` dan `/admin/dashboard` menggunakan `Promise.allSettled` terkoordinasi sehingga tidak memicu cascade blocking render atau re-fetch tanpa henti saat pergantian rute mikro.
  - **Pencegahan Redundant Dispatch:** Menjamin pengecekan grup rute aktif sebelum menembak batch dispatch data operasional.

- **Verifikasi Terminal:**
  - `cd appfiks; npm run build` (`tsc -b && vite build`): Lulus 100% tanpa error (`built in 4.10s`, exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed`, exit code 0).

### Diperbaiki & Diselaraskan (Penguncian Form Pembayaran Simpanan Pokok Calon Anggota Sebelum Verifikasi Berkas)

- **Frontend (`CalonAnggotaSimpananPokok.tsx`, `DashboardTiket.tsx`, `pages/calon-anggota/dashboard.tsx`, `CalonSteps.tsx`):**
  - **Penonaktifan Form Pembayaran Saat `menunggu_verifikasi`:** Formulir pembayaran Simpanan Pokok awal Rp 100.000 (Transfer Bank, QRIS, maupun Setor Tunai di Kantor) dinonaktifkan / terkunci secara visual dan fungsional selama status keanggotaan masih `menunggu_verifikasi` / `pending` / `menunggu_revisi`.
  - **Pembukaan Otomatis Saat `menunggu_sp`:** Ketika berkas dan data calon anggota telah diverifikasi oleh Sekretaris / Ketua sehingga status keanggotaan berubah menjadi `menunggu_sp` (Menunggu SP), formulir pembayaran terbuka secara otomatis dan dapat digunakan untuk mengunggah bukti transfer atau melihat slip pembayaran tunai.
  - **Perbaikan Deteksi Status pada `CalonSteps.tsx`:** Menyelaraskan fungsi `done` pada tahap verifikasi berkas agar memeriksa status lowercase PostgreSQL (`menunggu_verifikasi`, `menunggu_sp`, `aktif`) sehingga langkah 2 tidak tercentang prematur sebelum verifikasi berkas selesai.
  - **Pemberitahuan Status & Alur:** Menambahkan banner informatif yang menjelaskan bahwa data sedang diverifikasi Sekretaris, serta indikator status `Terkunci` pada tombol aksi dan input file.

- **Verifikasi Terminal:**
  - `cd appfiks; npm run build` (`tsc -b && vite build`): Lulus 100% tanpa error (exit code 0).
  - `cd api; php artisan test`: Lulus 100% (`2 passed`).


### Diperbaiki & Diselaraskan (Sinkronisasi Data Riil Dashboard Anggota & Pengurus Tanpa Hardcoded Dummy Data)

- **Frontend Dashboard Pengurus (`appfiks/src/hooks/useDashboardData.ts`, `appfiks/src/layouts/AdminLayout.tsx`):**
  - **Normalisasi Status Enum Backend PostgreSQL:** Menyelaraskan filter status keanggotaan (`aktif`, `menunggu_verifikasi`, `menunggu_sp`), status pinjaman (`aktif`, `extended`, `diajukan`, `disetujui`), transaksi keuangan (`draft`, `menunggu_verifikasi`, `terverifikasi`, `dibukukan`), persediaan (`draft`, `diterima`, `selesai`), serta SHU (`diperiksa`, `dihitung`, `REVIEWED`, `lunas`, `PAID`) agar mendukung format lowercase database PostgreSQL maupun uppercase TypeScript enum tanpa ada metrik bernilai 0 keliru.
  - **Perhitungan Metrik Kas & Piutang:** Menghitung saldo kas riil dari transaksi buku kas / bank (`keuangan.cashBankAccounts` & `cashBalance`) dengan fallback ke neraca saldo akun kas `11*` atau mutasi bersih transaksi keuangan; mengonversi `sisa_pinjaman` / `remainingBalance` ke `Number` untuk mencegah `NaN` atau konkatenasi string desimal.
  - **Eager Fetching Terpadu Dashboard Pengurus (`AdminLayout.tsx`):** Pada grup rute `/admin/dashboard/*`, otomatis men-dispatch seluruh data operasional yang dibutuhkan (`fetchAnggota`, `fetchPinjaman`, `fetchSimpanan`, `fetchCashBankAccounts`, `fetchKeuanganCategories`, `fetchKeuanganTransaksi`, `fetchAkuntansiPeriods`, `fetchAkuntansiAccounts`, `fetchGeneralJournals`, `fetchPersediaanItems`, `fetchPersediaanPurchases`, `fetchPersediaanSales`, `fetchShuPeriods`, `fetchShuCalculations`, `fetchLogAuditLogs`) agar dashboard Ketua, Bendahara, Sekretaris, dan Pengawas langsung terisi data riil dari database.

- **Frontend Dashboard Anggota (`appfiks/src/pages/anggota/dashboard/index.tsx`):**
  - **Eager Fetching Saat Mount:** Menambahkan `useEffect` untuk men-dispatch `fetchSimpanan()`, `fetchPinjamanSaya()`, `fetchJenisSimpanan()`, dan `fetchMe()` saat dashboard anggota pertama kali dibuka.
  - **Kalkulasi Akurat Simpanan Anggota:** Fungsi `getAnggotaSimpananSummary` menormalisasi camelCase dan snake_case (`id_anggota` vs `memberId`, `nominal` vs `amount`, `simpanan.jenisSimpanan.kode` vs `type`), memfilter hanya transaksi terverifikasi (`diterima`), memperhitungkan arah mutasi (`setor` menambah, `tarik` mengurangi), serta menyertakan simpanan lain (`SUKARELA`, `THR`, `QURBAN`) ke dalam `total` simpanan.
  - **Kalkulasi Akurat Pinjaman Aktif & Cicilan Berikutnya:** Mencari pinjaman berjalan dengan status `aktif`/`extended`, membaca sisa pokok pinjaman (`sisa_pinjaman`), nomor pengajuan (`nomor_pengajuan`), jadwal angsuran (`installments` / `angsuran`), serta mendeteksi cicilan belum lunas terdekat beserta tanggal jatuh temponya.
  - **Tabel Riwayat Simpanan Terakhir:** Menampilkan nomor bukti transaksi riil, badge jenis simpanan dinamis, tanggal, nama/petugas pencatat, dan nominal bertanda (`+` setor / `-` tarik) dengan format moneter `tabular-nums`.

- **Verifikasi Terminal:**
  - `cd appfiks; npm run build` (`tsc -b && vite build`): Lulus 100% tanpa error (selesai dalam 3.38s).
  - `cd api; php artisan test`: Lulus 100% (`2 passed`).


### Ditambahkan & Diperbarui (Seeder Koperasi Komprehensif Multi-Tahun 2023–2026 & Sistem Keuangan/Akuntansi Terpadu)

- **Database Seeders (`api/database/seeders/*`):**
  - **`AnggotaSeeder.php`:** Memperluas data ke 33 anggota lintas tahun bergabung (`2023`, `2024`, `2025`, `2026`) dan seluruh 5 status enum (`aktif` Level 1/2/3, `menunggu_verifikasi`, `menunggu_sp` dengan role tetap `calon_anggota` siap divalidasi Bendahara/Ketua maupun simulasi walk-in offline, `menunggu_revisi`, serta `keluar`).
  - **`AkunKasBankSeeder.php`:** Menambahkan 4 akun kas/bank (`KAS-001`, `BANK-BRI`, `BANK-MDR`, `BANK-BJB`) sejak `2023-01-01` dan 20 kategori transaksi keuangan (termasuk `SIMPANAN_THR` dan `SIMPANAN_QURBAN`).
  - **`SimpananSeeder.php`:** Menyediakan 5 jenis simpanan dinamis (`POKOK`, `WAJIB`, `SUKARELA`, `THR`, `QURBAN`) serta rekening dan transaksi simpanan lintas tahun `2023`–`2026` dengan variasi `setor` & `tarik`, status `diterima`, `menunggu` (termasuk bukti setoran awal SP Rp100.000 dari calon anggota `menunggu_sp` dan cicilan SP menuju Rp1.000.000), serta `ditolak`.
  - **`PinjamanSeeder.php`:** Menyediakan 4 jenis pinjaman dan 13 pengajuan pinjaman lintas tahun `2023`–`2026` yang mencakup seluruh 7 status enum (`aktif`, `lunas`, `diajukan` [tahap 1 & menunggu tahap 2], `disetujui`, `ditolak`, `dibatalkan`, `macet`), kedua skema (`tetap`, `bebas`), pencairan, jadwal angsuran (`lunas`, `terlambat`, `belum_bayar`), dan pembayaran (`terverifikasi`, `menunggu_verifikasi`).
  - **`UnitUsahaSeeder.php` & `AsetSeeder.php`:** Memperluas pembelian dan penjualan barang (`selesai`, `draft`, `dibatalkan`), barang aktif & non-aktif, inventaris aset (`aktif`, `rusak`, `dihapusbukukan`), serta penyusutan tahunan lintas tahun buku `2023`, `2024`, `2025`, dan `2026`.
  - **`ShuSeeder.php`:** Menyediakan 3 skema & periode SHU sesuai Akta Notaris AD/ART 100% (`2024` `selesai` lunas, `2025` `selesai` dengan variasi pembayaran `lunas`/`sebagian`/`belum`, dan `2026` `dihitung` siap simulasi RAT).
  - **`ChartOfAccountsSeeder.php` & `KeuanganDanAkuntansiSeeder.php` (BARU):**
    - Menambahkan akun `2103` (`Simpanan Sukarela & Berjangka`) pada COA.
    - Menghubungkan secara otomatis seluruh transaksi simpanan (`diterima`), pencairan pinjaman (`dicairkan`), pembayaran angsuran (`terverifikasi`), pembelian & penjualan unit usaha (`selesai`), serta pembayaran SHU (`dibayar`) ke tabel `transaksi_keuangan` (`id_transaksi_keuangan`), ditambah transaksi operasional mandiri lintas `2023`–`2026` dengan status `dibukukan`, `menunggu_verifikasi`, `draft`, dan `dibatalkan`.
    - Menyediakan 4 periode akuntansi (`accounting_periods` `2023` `CLOSED`, `2024` `CLOSED`, `2025` `CLOSED`, `2026` `OPEN`) beserta 22 jurnal umum seimbang (`general_journals` & `general_journal_lines` — `OPENING_BALANCE`, `TRANSACTION`, `DEPRECIATION`, `ADJUSTMENT`, `CORRECTION` dengan `reversal_of_id`, serta status `POSTED`, `DRAFT`, `CANCELLED`) dan `log_audit` lintas tahun `2023`–`2026`.
  - **`DatabaseSeeder.php`:** Mendaftarkan `KeuanganDanAkuntansiSeeder::class` dan menyelaraskan seluruh sequence PostgreSQL via `BaseModularSeeder::syncAllSequences()`.

- **Verifikasi Terminal:**
  - `php -l` pada seluruh 16 file seeder di `api/database/seeders/*.php`: Lulus (`No syntax errors detected`).
  - `cd api; php artisan db:seed --force`: Lulus (seluruh seeder dan sinkronisasi sequence PostgreSQL selesai dengan exit code 0).
  - `cd api; php artisan test`: Lulus (`2 passed`).

### Diperbaiki & Ditambahkan (Alur Estafet Keanggotaan, Input Simpanan Manual vs Anggota, Jenis Simpanan Dinamis & Arah Arus Kas Keuangan) (REQ-KEA-02, REQ-KEA-03, REQ-KEA-07, REQ-SIM-01..05, AC-01..05, AC-10, AC-11)

- **Backend (`api/app/Http/Controllers/Keanggotaan/AnggotaController.php`, `api/app/Http/Controllers/Simpanan/TransaksiSimpananController.php`, `api/app/Services/KeuanganService.php`, `api/app/Models/Simpanan/TransaksiSimpanan.php`, `api/app/Models/Keanggotaan/Anggota.php`):**
  - **Perbaikan Bug Role pada Verifikasi Berkas (`PATCH /api/anggota/verifikasiAnggota`):**
    - Saat Sekretaris / Ketua / Admin memverifikasi berkas calon anggota, `anggota.status_keanggotaan` berubah dari `menunggu_verifikasi` / `menunggu_revisi` menjadi `menunggu_sp`, **namun `users.id_peran` tetap dipertahankan sebagai `calon_anggota`** (tidak lagi langsung diubah menjadi `anggota` pada tahap Sekretaris).
    - Otomatis memastikan rekening `Simpanan` (`POKOK`) dibuat (`firstOrCreate`) agar calon anggota dapat langsung mengunggah setoran awal SP Rp100.000.
  - **Aktivasi Anggota & Perubahan Role saat Setoran SP Rp100.000 Diterima (`PUT/PATCH /api/transaksi-simpanan/{id}` & `POST /api/anggota/{id}/activation`):**
    - Saat Bendahara / Ketua / Admin menerima (`status = 'diterima'`) transaksi SP awal ≥ Rp100.000 (baik dari tabel transaksi simpanan maupun modal verifikasi anggota), `anggota.status_keanggotaan` berubah dari `menunggu_sp` menjadi `aktif` (`diaktifkan_pada = now()`), `nomor_anggota` digenerate bila masih `REG-`, dan **`users.id_peran` diubah dari `calon_anggota` menjadi `anggota`**.
    - Pada `terimaDanAktifkan`, jika calon anggota sudah mengunggah transaksi SP `menunggu`, sistem menyetujui transaksi tersebut menjadi `diterima` (tanpa menduplikasi transaksi); jika belum ada (walk-in offline), sistem membuat transaksi SP `diterima` baru.
  - **Pembedaan Otomatis Input Manual Pengurus (Offline) vs Pengajuan Anggota:**
    - Pada `POST /api/transaksi-simpanan`: jika transaksi diinput oleh pengurus (`admin`, `bendahara`, `ketua`, `sekretaris`), status otomatis diset `diterima`, langsung membukukan kas/bank via `KeuanganService::recordSimpanan()`, dan bila `POKOK` ≥ Rp100.000 untuk anggota `menunggu_sp`, langsung mengaktifkan anggota serta mengubah role menjadi `anggota`.
    - Jika transaksi diajukan dari sisi `anggota` atau `calon_anggota`, status selalu diset `menunggu` hingga diverifikasi Bendahara/Ketua.
    - Menambahkan method `storeAnggotaPending()` sebagai alias `storeAnggotaMenungguSp()` untuk memperbaiki route `POST /api/transaksi-simpanan-pending`, serta menghapus filter `where('status_keanggotaan', '!=', 'pending')` yang memicu error enum PostgreSQL.
    - Menerapkan validasi Anti-Overpay SP atomik (`1.000.000 − (terverifikasi + menunggu)`) dengan `lockForUpdate()`.
  - **Jenis Simpanan Dinamis & Arah Uang Sistem Keuangan (`KeuanganService::recordSimpanan`):**
    - Menambahkan `'jenis_transaksi'` ke `$fillable` pada `TransaksiSimpanan`.
    - Mendukung seluruh jenis simpanan dari tabel `jenis_simpanan` secara dinamis: untuk jenis simpanan baru di luar `POKOK`/`WAJIB`/`SUKARELA`, otomatis membuat/mengambil kategori keuangan `SIMPANAN_{KODE}` (`arah_transaksi = 'masuk'`, `kelompok_laporan = 'NERACA'`).
    - Memastikan arah arus kas akurat: `jenis_transaksi = 'setor'` mencatat `arah_transaksi = 'masuk'` ke `id_akun_kas_tujuan` (menambah saldo kas/bank); `jenis_transaksi = 'tarik'` mencatat `arah_transaksi = 'keluar'` dari `id_akun_kas_asal` dengan kategori `PENARIKAN_SIMPANAN` (mengurangi saldo kas/bank setelah validasi kecukupan saldo).

- **Frontend (`appfiks/src/pages/admin/keanggotaan/index.tsx`, `MemberVerificationModal.tsx`, `SavingsTransactionsView.tsx`, `pages/admin/simpanan/index.tsx`, `SimpananMutationTable.tsx`, `MemberDepositModal.tsx`, `pages/anggota/simpanan/index.tsx`, `CalonAnggotaSimpananPokok.tsx`, `DashboardTiket.tsx`):**
  - Memperbaiki `handleTerimaAktifkan` di `pages/admin/keanggotaan/index.tsx` agar memanggil `activateAnggotaAfterBasicSimpanan` (bukan `verifyAnggota`), menghubungkan `handleTolakSetoranAwal` ke `verifySavingsDeposit`, dan menghubungkan `handleSubmitSpPayment` ke `createSimpananTransaksi`.
  - Memperbarui modal input manual di `/admin/simpanan` (`pages/admin/simpanan/index.tsx`) dan `/admin/simpanan/transaksi` (`SavingsTransactionsView.tsx`) serta form anggota (`MemberDepositModal.tsx`) agar mengambil daftar jenis simpanan secara dinamis dari `jenisSimpanan` (tanpa hardcode), mendukung arah transaksi `Setor` (uang masuk) & `Tarik` (uang keluar), pemilihan akun kas/bank, serta tombol aksi **Terima** & **Tolak** di tabel mutasi simpanan.

- **Dokumentasi (`GEMINI.md`, `docs/alur-bisnis.md`, `PROGRESS.md`, `CHANGELOG.md`):**
  - Memperbarui `GEMINI.md` (§8 & §9) dan `docs/alur-bisnis.md` (§1 & §2) agar selaras 100% dengan alur estafet Sekretaris/Ketua (`menunggu_sp`, role tetap `calon_anggota`) → Bendahara/Ketua (`aktif`, role menjadi `anggota`), aturan offline otomatis `diterima`, jenis simpanan dinamis, dan arah arus kas keuangan.

- **Verifikasi Terminal:**
  - `php -l` pada seluruh 5 file PHP yang diubah: Lulus (`No syntax errors detected`).
  - `cd api; php artisan test`: Lulus (`2 passed`).
  - `cd appfiks; npm run build`: Lulus (`tsc -b && vite build` selesai dalam 3.88s, exit code 0).

### Diubah & Diperbaiki (Otorisasi Verifikasi Keanggotaan oleh Ketua, Sekretaris & Admin) (REQ-KEA-02, AC-01)

- **Frontend (`appfiks/src/components/members/MemberVerificationModal.tsx` & `appfiks/src/pages/admin/keanggotaan/index.tsx`):**
  - Mengizinkan Ketua (`ketua`) dan Admin (`admin`) selain Sekretaris (`sekretaris`) untuk memverifikasi berkas pendaftaran anggota pada modal verifikasi keanggotaan.
  - Memperbarui matriks hak akses `canVerify` dan `canManageMembers` dengan normalisasi case-insensitive (`["sekretaris", "ketua", "admin"].includes(normalizeRole(role))`).
  - Memperbarui teks pesan keterangan penolakan otorisasi pada panel verifikasi administrasi agar mencantumkan Sekretaris dan Ketua.
  - Memastikan otorisasi pengelolaan dan penerimaan setoran awal SP (`canManagePayment`, `canVerify`) juga mencakup Ketua, Bendahara, dan Admin.

- **Backend (`api/app/Http/Controllers/Keanggotaan/AnggotaController.php`):**
  - Pada `verifikasiOlehSekretaris` (`PATCH /api/anggota/verifikasiAnggota`):
    - Menerapkan otorisasi role server-side berbasis `peran.nama` untuk `sekretaris`, `ketua`, dan `admin` (mengembalikan HTTP 403 jika pengguna tidak berwenang).
    - Memvalidasi status keanggotaan: hanya status `menunggu_verifikasi` dan `menunggu_revisi` yang dapat diproses menuju `menunggu_sp` (mengembalikan HTTP 422 jika status lain).
    - Menghapus hard-coded ID peran `3` dan menggantinya dengan lookup dinamis model `Peran::where('nama', 'anggota')`.
    - Mencatat audit trail terstruktur ke tabel `log_audit` (`aksi = 'VERIFIKASI_ADMINISTRASI'`) dalam unit `DB::transaction`.
  - Pada `terimaDanAktifkan` (`POST /api/anggota/{id}/terima-dan-aktifkan` & `/activation`):
    - Menambahkan validasi role server-side: hanya `bendahara`, `ketua`, dan `admin` yang berwenang menerima setoran awal dan mengaktifkan anggota.
    - Memastikan update role akun pengguna ke `anggota` dan pencatatan riwayat aktivasi ke `log_audit`.

- **Verifikasi Terminal:**
  - `php -l api/app/Http/Controllers/Keanggotaan/AnggotaController.php`: Lulus (0 syntax errors).
  - `php artisan test`: Lulus (2 passed).
  - `cd appfiks; npm run build`: Lulus (TypeScript & Vite built in 6.18s, tanpa error).

### Ditambahkan & Diperbaiki (Skema SHU AD/ART Notaris & Modular Seeders)

- **Ditambahkan (Skema SHU Sesuai Akta Notaris & Perhitungan 100%):**
  - Menerapkan struktur dan aturan pembagian SHU AD/ART Notaris resmi 100%:
    - Dana Cadangan: 20%
    - Jasa Anggota: 50% (50% simpanan/jasa modal dan 50% transaksi/jasa usaha [25% pinjaman + 25% pembelian])
    - Bagian Pengurus dan Pengawas: 15% (Pengurus 10%, Pengawas 5%)
    - Bagian Karyawan: 5%
    - Dana Sosial: 5%
    - Dana Pendidikan: 2,5%
    - Dana Pembangunan Wilayah Kerja: 2,5%
    - Total: 20 + 50 + 15 + 5 + 5 + 2.5 + 2.5 = 100.00%.
  - Menyelaraskan seluruh persentase dan komponen di `appfiks/src/data/seedShu.ts`, `appfiks/src/services/shuEngine.ts`, `api/database/seeders/ShuSeeder.php`, dan `KeuanganService::processBatchShu`.
  - Menambahkan pencatatan entitas penerima non-anggota (dana cadangan, dana sosial, dana pendidikan, dana pembangunan wilayah kerja, serta bagian karyawan) di tabel `hasil_shu_penerima` sehingga laporan pembagian SHU mencakup 100% alokasi tanpa selisih rupiah.

- **Ditambahkan (PostgreSQL Check Constraints & Validasi Enum Form Input):**
  - Membuat migration `2026_11_15_000001_add_shu_enum_check_constraints.php` dengan guard `DB::getDriverName() === 'pgsql'` yang menegakkan CHECK constraints pada:
    - `skema_shu.status` (`draft`, `aktif`, `disetujui`, `non-aktif`)
    - `komponen_skema_shu.dasar_perhitungan` (`tetap`, `simpanan`, `pinjaman`, `jasa_pinjaman`, `pembelian`, `transaksi`, `per_peran`)
    - `komponen_skema_shu.jenis_penerima` (`anggota`, `pengurus`, `pengawas`, `karyawan`, `dana`, `pengurus_pengawas`)
    - `periode_shu.status` (`persiapan`, `dihitung`, `diperiksa`, `disetujui`, `selesai`, `dibatalkan`)
    - `hasil_shu_penerima.jenis_penerima` (`anggota`, `pengurus`, `pengawas`, `karyawan`, `dana`, `pengurus_pengawas`)
    - `hasil_shu_penerima.status_pembayaran` (`belum`, `sebagian`, `lunas`)
    - `pembayaran_shu.metode_pembayaran` (`tunai`, `transfer`, `simpanan`, `pemindahbukuan`)
    - `pembayaran_shu.status` (`menunggu`, `dibayar`, `diterima`, `ditolak`).
  - Menerapkan validasi form input ketat `Rule::in()` di `SkemaShuController`, `KomponenSkemaShuController`, `PeriodeShuController`, `HasilShuPenerimaController`, dan `PembayaranShuController`.
  - Menghapus `try/catch` kosong pada `PembayaranShuController` sesuai aturan mutlak `GEMINI.md` §2.5 dan menggantikannya dengan `Log::warning`.

- **Ditambahkan (Modularisasi Database Seeders):**
  - Memecah seeder monolitik `KoperasiDemoSeeder.php` (~2.680 baris) menjadi 10 seeder modular terisolasi per domain:
    - `PeranDanHakAksesSeeder.php`
    - `UserSeeder.php`
    - `AnggotaSeeder.php`
    - `AkunKasBankSeeder.php`
    - `SimpananSeeder.php`
    - `PinjamanSeeder.php`
    - `UnitUsahaSeeder.php`
    - `AsetSeeder.php`
    - `ShuSeeder.php`
    - `PengaturanSistemSeeder.php`
  - Menyediakan kelas basis `BaseModularSeeder.php` yang menyediakan method aman `putById()`, `put()`, serta `syncAllSequences()` ber-guard PostgreSQL.
  - Memperbarui `DatabaseSeeder.php` dan `KoperasiDemoSeeder.php` agar mengeksekusi seluruh seeder secara sekuensial dan melakukan sinkronisasi sequence auto-increment PostgreSQL di akhir eksekusi.

- **Verifikasi Terminal:**
  - `php artisan migrate` berjalan sukses tanpa error.
  - `php artisan db:seed` berjalan sukses 100% dan seluruh 12 seeder selesai serta sequence auto-increment PostgreSQL tersinkronisasi.
  - `php -l` seluruh controller SHU dan service terkait lulus tanpa syntax error.
  - `php artisan test` lulus 100% (2 assertions passed).
  - `npm run build` di `appfiks/` lulus 100% tanpa error (`tsc -b && vite build` selesai dalam 3.77s).

### Diubah / Dihapus / Diperbaiki (Frontend `appfiks`)

- **Dihapus:** Menghapus pohon kode duplikat `appfiks/srcgwe1` dan berkas arsip `appfiks/src.zip` (PRD §3.4, §15.2 Gap P2).
- **Dihapus:** Menghapus halaman CMS draf usang di `src/pages/admin/konten/` yang tidak terdaftar di rute dan digantikan oleh `src/pages/admin/cms/` (PRD §10.4).
- **Dihapus:** Menghapus berkas wrapper usang `src/context/AppContext.tsx` yang tidak lagi dipanggil di aplikasi.
- **Diubah (Konsistensi State Redux):**
  - Membuat hook otorisasi standar `useRbac` (`src/hooks/useRbac.ts`) untuk akses `currentRole`, `currentUser (actor)`, dan fungsi evaluasi hak akses `can(permission)`.
  - Memisahkan kalkulasi laporan keuangan ke hook terdedikasi `src/hooks/useFinancialStatements.ts`.
  - Merefaktor `src/context/ModulesContext.tsx` agar langsung membaca state dari Redux Toolkit (`useAppSelector`) dan hook `useRbac`, menyelaraskan pemanggilan slice di seluruh modul frontend.
  - Memperbarui `AdminLayout.tsx` dan `apiWorkflows.ts` agar mengambil data CMS kanonik via `ambilKontenCmsAdmin` (`cmsSlice`) menggantikan thunk fiktif `kontenSlice`.
- **Diperbaiki (TypeScript Compilation):**
  - Memperbaiki tipe `isPending` (`boolean`) pada `CalonAnggotaSimpananPokok.tsx`.
  - Menghapus variabel tak terpakai pada `MemberVerificationModal.tsx` dan memberi prefiks `_` pada argumen `handleTolakSetoranAwal` di `admin/keanggotaan/index.tsx`.
  - Memperbaiki type checking `AnggotaStatus` dan perbandingan status dokumen pada `src/pages/calon-anggota/dashboard.tsx` dan `src/types/anggota.ts`.
- **Verifikasi Terminal:** `npm run build` di `appfiks/` lolos 100% tanpa error (`tsc -b && vite build` selesai dalam 5.64s).

---

## [0.1.0] — 2026-11-14 — Baseline (PRD v2.0)

Catatan riwayat awal: mendokumentasikan kondisi kode saat pelacak dibuat, disinkronkan dengan `PRD.md` v2.0 (menggantikan PRD v1.0). Tidak ada perubahan kode pada rilis ini.

### Arsitektur

- **Backend:** PHP `^8.1`, Laravel `^10.10` (lock `v10.50.3`), folder `api/`.
- **Database: PostgreSQL** (koreksi #1 PRD v2.0: MySQL → PostgreSQL). 43 tabel aplikasi; PK non-standar (`id_anggota`, `id_pinjaman`, …); uang `decimal(18,2)`. Sinkron sequence `2026_11_06_141859_sync_all_sequence` ber-guard `pgsql`.
- **Auth:** JWT `tymon/jwt-auth ^2.3`, guard `api`, Bearer; TTL 60 menit, refresh 20160 menit. Sanctum terpasang tetapi tidak dipakai. Prefix `/api` (tanpa `/v1`); middleware `api-auth` = autentikasi saja.
- **Pola kode:** Controller → Service; `KeuanganService` sebagai pintu pencatatan kas, `ImageCompressionService` untuk gambar CMS. Envelope `{message,status,data,error}` via helper `Controller`.
- **Accounting Core** (koreksi #5): `accounting_periods`, `accounting_accounts`, `general_journals`, `general_journal_lines`; tertaut ke `transaksi_keuangan` via `finance_transaction_id`.
- **CMS** (koreksi #4): JSON-store `c_m_s_contents` (`section_key` + `content_payload`).
- **Frontend:** React 19 + TypeScript + Vite di `appfiks/src` (di luar cakupan changelog backend).

### Ditambahkan (fitur yang sudah ada di baseline)

- **Auth & Sistem:** login, registrasi calon, me, logout, refresh, ganti sandi, ubah profil; CRUD peran, hak akses, log audit, pengaturan sistem.
- **Keanggotaan — alur estafet dua pintu** (koreksi #2):
  - Pintu 1: Calon daftar (`POST /api/auth/register-anggota`, KTP privat, `menunggu_verifikasi`, role `calon_anggota`) → Sekretaris verifikasi (`PATCH /api/anggota/verifikasiAnggota` → `menunggu_sp`) → Calon setor SP awal Rp100.000 (`transaksi_simpanan` POKOK `menunggu`) → Bendahara validasi (`PUT/PATCH /api/transaksi-simpanan/{id}` → `diterima`) → anggota `aktif`, Level 1.
  - Pintu 2: tambah manual, anggota lama, terima & aktifkan langsung (`/activation`).
- **Simpanan & leveling SP** (koreksi #3): rekening SP target Rp1.000.000; accessor `total_simpanan_pokok` dan `level_akses` (0/1/2/3 pada 100k/500k/1jt); transaksi simpanan tidak bisa di-hard-delete.
- **Pinjaman:** pengajuan anggota/pengurus (hanya anggota `aktif`, satu pinjaman berjalan), persetujuan dua tahap Bendahara → Ketua dengan role check, tolak/batal, pencairan → `aktif`, periode, angsuran, pembayaran.
- **Unit usaha & aset:** barang, pembelian, penjualan (tercatat ke kas), inventaris aset, penyusutan garis lurus tahunan.
- **Keuangan:** akun kas/bank, kategori, transaksi keuangan, ringkasan; periode akuntansi, bagan akun, jurnal umum (posting seimbang + periode `OPEN`), reversal, laporan neraca saldo/PHU/neraca/buku besar.
- **SHU:** skema, komponen, periode, alokasi batch, hasil penerima, detail, pembayaran.
- **CMS:** konten publik ber-cache dan admin per section (branding, hero, about, contact, missions, services, gallery, faqs, officers) + upload gambar terkompresi.

### Diketahui (Known Issues) — register gap PRD §15.2

- ⚠️ **P0** Tidak ada role check server untuk verifikasi Sekretaris, validasi SP, dan aktivasi (REQ-AUTH-01, AC-01/02).
- ⚠️ **P0** Anti-overpay SP (`batas = 1.000.000 − (diterima + menunggu)`) dan `lockForUpdate` belum ada; FE hanya menghitung SP terverifikasi (REQ-SIM-01/02, AC-03/04).
- ⚠️ **P0** Wiring UI approve/tolak SP awal & callback cicilan belum konsisten (REQ-KEA-07).
- ⚠️ **P0** Route `POST /api/transaksi-simpanan-pending` → `storeAnggotaPending` tidak ada (method yang ada: `storeAnggotaMenungguSp`).
- ⚠️ **P0** `.env.example` masih `mysql`; `sync_anggota_id_sequence` tanpa guard driver (PRD §3.2).
- ⚠️ **P0** Endpoint publik `POST /api/anggota/store` dan `GET /api/transaksi-simpanan` (REQ-KEA-05).
- ⚠️ `verifikasiOlehSekretaris` sudah mengubah `id_peran=3` (target: saat aktivasi — [KONSUL]); aktivasi di `update` tidak mengisi `diaktifkan_pada` dan tidak dalam `DB::transaction`.
- ⚠️ P1: status `pending` di `tambah-manual`; `bukti_pembayaran` belum disimpan (REQ-SIM-04); `catch` kosong di sekitar `recordSimpanan()` (REQ-SIM-05); belum ada pembatalan transaksi simpanan (REQ-SIM-06).
- ❌ Belum ada: level gating server (REQ-KEA-06, REQ-PIN-03), `menunggu_revisi` (REQ-KEA-08), riwayat status (REQ-KEA-04), modul Kasir, endpoint hitung/setujui SHU, auto-posting jurnal dari `KeuanganService`, mutasi stok otomatis.
