# AGENTS.md — Memori & Konteks Proyek MigrantCare (Monorepo)

> **Catatan Konteks Workspace:** Sebelumnya folder proyek ini bernama `OpsiProyek1` dan disiapkan untuk dipindahkan/di-rename ke **`MigrantCare`**. File ini dimuat otomatis oleh Antigravity sebagai rule workspace bersama `GEMINI.md` agar agen AI di sesi baru langsung memahami arsitektur lengkap, keputusan teknis, dan progres terbaru.
> Referensi transkrip riwayat implementasi sebelumnya (bila perlu membaca detail lebih jauh): `[Riwayat Sebelumnya](conversation://1e09a565-d6f9-432e-ba08-8ba4282daf90)`.

---

## 1. Struktur Monorepo (`MigrantCare/`)

| Folder | Teknologi | Fungsi |
|---|---|---|
| `api/` | Laravel 10 (`^8.1`/`^10.10`), **PostgreSQL**, JWT (`tymon/jwt-auth`) | Backend REST API prefix `/api` (tanpa `/v1`), port default `8000`. Aturan backend detail ada di `GEMINI.md` & `docs/`. |
| `appfiks/` | React 19, TypeScript, Vite (`npm --prefix appfiks run build`), Tailwind v4, Lenis | Website Publik + Portal Anggota + Dashboard Pengurus (`AdminLayout.tsx`). |
| `Mobile_apps/` | Flutter / Dart | Aplikasi Mobile Anggota & Pengurus (`Android` / `iOS`), terhubung ke `/api`. |
| `docs/` & root | Markdown | `GEMINI.md`, `AGENTS.md`, `PRD.md`, `DESIGN.md`, `PROGRESS.md`, `CHANGELOG.md`, `data_acc.md` (daftar 6 akun pengurus + 47 akun anggota DESBUMI). |

---

## 2. Fakta Bisnis & Database Penting (Terverifikasi di PostgreSQL)

- **7 Peran (`peran.nama`):** `admin`, `calon_anggota`, `anggota`, `ketua`, `bendahara`, `sekretaris`, `pengawas`.
- **Jenis Simpanan (`jenis_simpanan`):**
  - `POKOK`: awal minimal **Rp 100.000** s.d. **Rp 1.000.000** penuh (Level 0: `<100rb`, Level 1: `100rb–<500rb`, Level 2: `500rb–<1jt`, Level 3: `>=1jt`).
  - `WAJIB`: standar **Rp 5.000/bulan** (minimal setoran `Rp 5.000`).
  - `SUKARELA`: bebas disetor/ditarik, minimal `Rp 5.000`.
- **Produk Pinjaman Aktif (`jenis_pinjaman`):** `Pinjaman Reguler` (`1%/bln`), `Pinjaman Penutup SP` (`1.5%/bln`), `Pinjaman Modal Usaha Mikro` (`1.25%/bln`), `Pinjaman Darurat Kesejahteraan` (`0.5%/bln`).
- **Kredensial Uji (`data_acc.md`):** Akun anggota contoh: `Ashen Kuraesin` (`ashen_kuraesin@koperasi.id`, Level 3, pinjaman aktif `PJM-2026-0002`).

---

## 3. Keputusan Arsitektur & Perbaikan Terkini yang Wajib Dijaga

1. **Konektivitas Mobile via USB & Wi-Fi (`Mobile_apps/lib/services/api_service.dart`):**
   - Prioritas kandidat Android `_androidBaseUrlCandidates` dimulai dari `http://127.0.0.1:8000/api` (untuk debugging USB via `adb reverse tcp:8000 tcp:8000`), diikuti `localhost`, IP LAN Wi-Fi aktif, dan `10.0.2.2` (emulator).
   - Semua endpoint sensitif termasuk AI (`/ai/chat`, `/ai/analyze-business`, `/ai/scan-receipt`) dan Notifikasi (`/notifications`, `/admin/notifications`) wajib memakai `_runWithAutoHost()`.
   - Jalankan server Laravel dengan `--host=0.0.0.0 --port=8000`.

2. **Sahabat AI Koperasi (`api/app/Http/Controllers/Ai/AiConsultantController.php` & Mobile AI):**
   - **Wajib** membaca seluruh `parts` non-`thought` lewat `extractGeminiText()` (perbaikan bug jawaban terpotong di tengah kata karena Gemini memecah teks ke multi-part).
   - Gunakan daftar model aktif di `resolveActiveModels()` (`gemini-flash-lite-latest`, `gemini-3.8-flash`, `gemini-3.5-flash-lite`, `gemini-flash-latest`). **Jangan** memakai `gemini-2.5-flash` / `gemini-2.0-flash` / `gemini-2.5-flash-lite` karena mengembalikan HTTP `404`.
   - `buildSystemPrompt()` dan `generateSmartFallback()` membaca data nyata PostgreSQL (`JenisSimpanan`, `JenisPinjaman`, progres angsuran/tunggakan, honorifik `jenis_kelamin`), dengan budget retry `18s` agar di bawah timeout mobile (`28s`).
   - Mobile `FormattedAiText` (`Mobile_apps/lib/widgets/formatted_ai_text.dart`) membersihkan heading `###`, pembatas `---`, dan backtick. `AppState._buildOfflineAiFallback()` menghitung data real `LoanRecord` tanpa hardcode fiktif.

3. **Mobile Home — Kabar Koperasi & Info Desa + Notifikasi:**
   - `Mobile_apps/lib/screens/home/home_screen.dart`: Kartu horizontal menampilkan foto sampul (`_buildNewsCoverPhoto` prioritas `imageUrl` CMS, fallback ke `Mobile_apps/assets/images/news_shu.jpg`, `news_umkm.jpg`, `news_pelatihan.jpg`), dapat diketuk membuka modal detail (`_showNewsDetailSheet`), serta tombol `Lihat Semua` (`_showAllNewsSheet`).
   - `Mobile_apps/lib/screens/notifications/notification_screen.dart`: Menampilkan notifikasi dinamis nyata dari akun (`AppState`) + siaran backend (`/api/notifications`), dapat diketuk untuk membuka modal detail (`_showNotificationDetailSheet`) dengan tombol `Belum Dibaca` & navigasi tab cepat.

4. **Website Dashboard Pengurus (`appfiks/`):**
   - Navigasi antar sub-menu `AdminLayout.tsx` distabilkan: tidak ada timer skeleton `200ms` yang membongkar `<Outlet />`, `page-transition-enter` di `index.css` hanya animasi opacity tanpa `translateY`, `RootLayout.tsx` menyinkronkan `window.lenis` hanya saat `scrollY > 0`, serta lebar pill/dock di `SectionNav.tsx` & `AuthNavbar.tsx` tetap konstan.

5. **Checklist Pasca-Rename Folder ke `MigrantCare`:**
   - Windows NTFS Junction di `api/public/storage` harus dibuat ulang dengan `php artisan storage:link` + `php artisan optimize:clear` setelah folder berpindah nama, dan `flutter pub get` di `Mobile_apps/` agar path `.dart_tool` ikut terbarui.
