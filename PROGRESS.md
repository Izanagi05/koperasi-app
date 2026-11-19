# PROGRESS.md — Rencana Eksekusi & Pelacak Audit SIMK

> **Single Source of Truth:** `GEMINI.md`, `README.md`, `PRD.md` v2.0, `docs/arsitektur.md`, `docs/database.md`, `docs/alur-bisnis.md`, `keanggotaan-simpanan.md`, `operasional-keuangan.md`.
> **Aturan eksekusi:** Kerjakan **satu iterasi per giliran** (Thin Controller → Fat Service, `DB::transaction`, `lockForUpdate`, PostgreSQL-only, helper response `Controller`). Setelah lulus verifikasi terminal, centang `- [x]`, catat di `CHANGELOG.md`, lalu **berhenti dan minta konfirmasi user** sebelum lanjut ke iterasi berikutnya.
> **Kebijakan Penghematan Token (Wajib):** Unit test / automated test suite (`php artisan test`) **di-HOLD (ditunda)** selama perbaikan bug atau pengerjaan satuan. Test suite hanya dijalankan KETIKA sistem sudah hampir 100% dan user secara eksplisit memintanya. Untuk perbaikan bug harian, verifikasi dilakukan dengan metode hemat token (`php -l`, `php artisan route:list`, `npm run build`, dan audit kode bebas regresi) dengan tetap memastikan bug tuntas teratasi tanpa merusak modul lain.

## Ringkasan Status

| Kelompok | Selesai (`[x]`) | Belum (`[ ]`) |
|---|---:|---:|
| Baseline yang sudah berjalan sesuai spesifikasi | 55 | — |
| Fase 1 — Fondasi PostgreSQL, Otorisasi Server & Keamanan CORS (P0) | 10 | 0 |
| Fase 2 — Keanggotaan Estafet Dua Pintu (P0/P1) | 9 | 0 |
| Fase 3 — Simpanan Pokok 100k–1jt, Anti-Overpay & Leveling (P0/P1) | 10 | 0 |
| Fase 4 — Wiring Frontend Keanggotaan & Simpanan (P0/P1) | 21 | 0 |
| Fase 5 — Hardening Pinjaman (P1) | 7 | 0 |
| Fase 6 — Unit Usaha, Aset, Keuangan/Jurnal & SHU (P1/P2) | 9 | 1 |
| Fase 7 — CMS & Sinkronisasi Kontrak FE–BE (P2) | 6 | 1 |
| Penyelarasan UI/UX Koperasi Premium & Centralized Loading System | 1 | 0 |
| Fase 8 — Pengujian Otomatis Acceptance Criteria (AC-01..AC-11) | 0 | 5 |
| Modular Database Seeders | 1 | 0 |

---

## A. Rencana Eksekusi Berurutan (Prioritas Dasar → Selesai)

### Fase 1 — Fondasi PostgreSQL, Sequence & Otorisasi Server (P0)

- [x] **Iterasi 1.1 — Konfigurasi PostgreSQL & Guard Sequence** (PRD §3.2, `GEMINI.md` §2/§10 P0-4)
  - Ubah `api/.env.example`: `DB_CONNECTION=pgsql`, `DB_PORT=5432`.
  - Ubah fallback default di `api/config/database.php` menjadi `'pgsql'`.
  - Tambahkan guard `if (DB::getDriverName() === 'pgsql')` pada `api/database/migrations/2026_11_06_140153_sync_anggota_id_sequence.php`.
- [x] **Iterasi 1.2 — Helper/Service Peran & Larangan Hard-coded Role ID** (`GEMINI.md` §2.6, PRD §4.1)
  - Buat helper `Peran::idByName()` berdasarkan `peran.nama` (`admin`, `calon_anggota`, `anggota`, `ketua`, `bendahara`, `sekretaris`, `pengawas`).
  - Ganti seluruh pemakaian hard-coded `id_peran = 2` / `3` di `AuthController`, `AnggotaController`, `TransaksiSimpananController`.
- [x] **Iterasi 1.3 — Middleware / Policy Otorisasi Role Server-Side** (REQ-AUTH-01, AC-01, AC-02, `GEMINI.md` §9/§10 P0-1, BUG-001)
  - Sediakan middleware `CheckRole` berbasis `peran.nama` yang mengembalikan HTTP 403 via format standard JSON.
  - Terapkan middleware `role:...` pada route sensitif: sekretaris (`sekretaris`/`admin`), simpanan & kas (`bendahara`/`admin`), aktivasi anggota (`bendahara`/`ketua`/`admin`), persetujuan pinjaman, pengaturan/RBAC admin (`admin`).
- [x] **Iterasi 1.4 — Pengamanan Route Publik Berisiko** (REQ-KEA-05, PRD §13.2/§15.2, `GEMINI.md` §10 P0-5, BUG-002, BUG-004, BUG-007)
  - Tutup route publik `POST /api/anggota/store` dan amankan di dalam group `api-auth` dengan role admin/sekretaris; pendaftaran publik resmi hanya via `POST /api/auth/register-anggota`.
  - Perbaiki validasi akun dinonaktifkan (`users.status = 'non-aktif'`) agar ditolak login (403).
  - Simpan berkas foto KTP selalu ke disk `local` privat (`storage/app/ktp/...`), bukan storage publik, serta validasikan ekstensi/ukuran berkas dan tolak SVG.
- [x] **Iterasi 1.5 — Perbaikan Route `transaksi-simpanan-pending`** (PRD §6.2.1, AC-11, `GEMINI.md` §3/§10 P0-3)
  - Selaraskan `POST /api/transaksi-simpanan-pending` (`storeAnggotaPending` alias ke `storeAnggotaMenungguSp`) dan alur standar `POST /api/transaksi-simpanan`.
- [x] **Iterasi 1.7 — Penguatan CORS Fleksibel & Aman** (`api/config/cors.php`, `api/.env`, `api/.env.example`)
  - Ganti pembatasan port statis dengan resolusi dinamis berbasis regex pattern (`allowed_origins_patterns` untuk localhost/127.0.0.1/LAN) dan `.env` (`CORS_ALLOWED_ORIGINS` & `FRONTEND_URL`).
  - Dukung exposed headers (`Authorization`, `Content-Disposition`, dll.) dan caching preflight (`max_age = 86400`).
  - Lulus uji unit automated test `CorsTest.php` (preflight kustom 8443, 127.0.0.1:3000, dan penolakan origin liar).
- [x] **Iterasi 1.8 — Sinkronisasi Sequence PostgreSQL & Penomoran Unik Berkelanjutan** (`NomorUnikService.php`, `KeuanganService.php`, `2026_11_16_160000_sync_all_sequences_pgsql.php`)
  - Atasi galat 23505 duplicate key primary key akibat sequence desync dengan migrasi sinkronisasi global dan auto-recovery guard.
  - Perbaiki penomoran unik di seluruh modul agar berkelanjutan berbasis data aktual (`max(maxId, totalCount) + 1`), tidak ter-reset ke `-0001`.
  - Lulus uji unit `TransaksiSimpananSequenceTest.php`.
- [x] **Iterasi 1.9 — Otorisasi Server Penuh untuk Ketua pada Data Master & Pengaturan Sistem** (PRD §4.3, §10.5, REQ-AUTH-01)
  - Mengizinkan peran `ketua` bersama `admin` untuk mengelola seluruh data master dan pengaturan sistem koperasi:
    - Master Jenis Simpanan (`/api/jenis-simpanan`): CRUD dibuka untuk `role:admin,ketua`.
    - Perbaikan bug show/update `JenisSimpananController.php` (menghapus penolakan salah 422 "tidak boleh dihapus" pada Simpanan Pokok & rekening aktif; mengizinkan perubahan nama, deskripsi, nominal standar, status aktif bagi Ketua dan Admin).
    - Master Jenis Pinjaman (`/api/jenis-pinjaman`): CRUD dibuka untuk `role:admin,ketua`.
    - Pengaturan Sistem Koperasi (`/api/pengaturan-sistem`): CRUD dibuka untuk `role:admin,ketua`.
    - Master Kas & Rekening Bank (`/api/akun-kas-bank`): CUD dibuka untuk `role:admin,ketua,bendahara`.
    - Kategori Transaksi Keuangan (`/api/kategori-transaksi-keuangan`): CUD dibuka untuk `role:admin,ketua,bendahara`.
    - Periode Pinjaman (`/api/periode-pinjaman`): CUD dibuka untuk `role:admin,ketua,bendahara`.
- [x] **Iterasi 1.10 — Penyetaraan Penuh Hak Akses Admin & Ketua di Seluruh Sistem Backend & PRD** (PRD §4.1, §4.3, §10.5, AC-01, AC-02, REQ-AUTH-01)
  - Menetapkan peran `admin` dan `ketua` sebagai *peer executive administrator* yang berkedudukan setara di seluruh modul sistem:
    - Audit Log (`/api/log-audit`): CRUD dibuka penuh untuk `role:admin,ketua`.
    - Keanggotaan (`/api/anggota`): pendaftaran manual, pendaftaran anggota lama, update profil, dan destroy dibuka untuk `role:admin,ketua,sekretaris` / `role:admin,ketua`.
    - Simpanan & Transaksi Simpanan (`/api/simpanan`, `/api/transaksi-simpanan`): pembukaan simpanan baru, update simpanan, dan penghapusan simpanan/transaksi dibuka untuk `role:admin,ketua,bendahara` / `role:admin,ketua`.
    - Pinjaman, Pencairan & Pembayaran Pinjaman (`/api/pinjaman`, `/api/pencairan-pinjaman`, `/api/pembayaran-pinjaman`): update dan penghapusan dibuka untuk `role:admin,ketua,bendahara` / `role:admin,ketua`.
    - Penyesuaian pengecekan role di controller backend (`AnggotaController`, `PembayaranPinjamanController`, `PencairanPinjamanController`, `PinjamanController`).
    - Sinkronisasi `PRD.md` (§4.1, §4.3 Matriks Kewenangan Target, §15.1 AC-01 & AC-02) dan `docs/alur-bisnis.md` (§6).
    - Lulus uji automated test `KetuaAdminKesetaraanTest.php` dan suite lengkap `php artisan test` (17 passed, 63 assertions).
    - Skema, Komponen, dan Periode SHU (`/api/skema-shu`, `/api/komponen-skema-shu`, `/api/periode-shu`): CUD dibuka untuk `role:admin,ketua`.
    - Master Unit Usaha & Inventaris Aset (`kategori-barang`, `barang`, `inventaris-aset`, `penyusutan-aset`): CUD dibuka untuk `role:admin,ketua,bendahara`.
    - CMS Admin (`/api/cms/admin/*`): dibuka untuk `role:admin,ketua,sekretaris`.
    - RBAC & Manajemen Peran/Hak Akses (`/api/peran`, `/api/hak-akses`, `/api/peran-hak-akses`): dibuka untuk `role:admin,ketua`.
    - Manajemen Pengguna (`/api/admin/users`): Full CRUD (index, store, show, update, destroy, updateStatus) dibuka untuk `role:admin,ketua`.
    - Penanganan kebal error `TypeError: pengguna.filter` pada modul Users dan Peran melalui unwrapping array aman di `usersApi.ts`, `penggunaSlice.ts`, serta guard array di `UsersView.tsx` dan `peran.tsx`.
  - Penyelarasan dokumentasi Matriks Kewenangan Target di `PRD.md` (§4.3 dan §10.5).
  - Lulus uji automated test `KetuaMasterDataTest.php` (3 passed, 14 assertions).
- [x] **Iterasi 1.6 — Audit Trail Service (`log_audit`)** (PRD §10.5/§14, `GEMINI.md` §2.7)
  - Buat `AuditLogService` untuk mencatat perubahan status anggota dan aksi keuangan penting ke tabel `log_audit`.

### Fase 2 — Alur Keanggotaan Estafet (Calon → Sekretaris → Bendahara) (P0/P1)

> **Catatan aturan mutlak (`GEMINI.md` §3 & §4):** Nama enum di DB adalah `menunggu_verifikasi` (≙ *pending_data*), `menunggu_revisi`, `menunggu_sp` (≙ *menunggu_sp_awal*), `aktif`, `keluar`. Role awal = `calon_anggota`.

- [x] **Iterasi 2.1 — Refactor Verifikasi Administrasi Keanggotaan (`PATCH /api/anggota/verifikasiAnggota`)** (REQ-KEA-02, AC-01, `docs/alur-bisnis.md` §1.3)
  - Wajib role `sekretaris`, `ketua`, atau `admin` di sisi backend (HTTP 403 jika tidak berwenang).
  - Hanya memproses anggota berstatus `menunggu_verifikasi` atau `menunggu_revisi` → ubah ke `menunggu_sp`, **dan mempertahankan role pengguna tetap `calon_anggota`** (role baru berubah ke `anggota` saat SP awal Rp100k diterima Bendahara/Ketua).
  - Memastikan rekening `Simpanan` (`POKOK`) otomatis dibuat (`firstOrCreate`) saat verifikasi administrasi.
  - Catat riwayat ke `log_audit` dalam transaksi atomik DB.
  - Penyelarasan Frontend di `MemberVerificationModal.tsx` dan `pages/admin/keanggotaan/index.tsx`.
- [x] **Iterasi 2.2 — Penolakan / Permintaan Revisi Data Calon (`menunggu_revisi`)** (REQ-KEA-08, `docs/alur-bisnis.md` §1.2)
  - Sediakan transisi ke `menunggu_revisi` dengan catatan alasan oleh `sekretaris`/`admin`/`ketua` + `log_audit`.
- [x] **Iterasi 2.3 — Validasi Bendahara/Ketua atas Setoran Awal SP & Aktivasi Anggota** (REQ-KEA-03, AC-02, AC-05, `docs/alur-bisnis.md` §1.3)
  - Pada `PUT/PATCH /api/transaksi-simpanan/{id}` dan `POST /api/anggota/{id}/activation`: wajib role `bendahara`/`ketua`/`admin`.
  - Seluruh proses dalam satu `DB::transaction` (tanpa `try/catch` kosong pada `KeuanganService::recordSimpanan`):
    - Saat transaksi `POKOK` diubah ke `diterima` (atau diinput manual oleh pengurus yang otomatis `diterima`) dan total SP terverifikasi ≥ Rp100.000 pada anggota `menunggu_sp`:
    - Ubah `anggota.status_keanggotaan = 'aktif'`, isi `diaktifkan_pada = now()`, generate `nomor_anggota` bila masih `REG-`, ubah `users.id_peran` dari `calon_anggota` ke role `anggota` (lookup `peran.nama`), `level_akses` otomatis menjadi `1`.
- [x] **Iterasi 2.4 — Penolakan Setoran SP oleh Bendahara/Ketua (`status = 'ditolak'`)** (REQ-KEA-07, `docs/alur-bisnis.md` §1.4)
  - Perubahan status transaksi simpanan ke `ditolak` beserta `catatan` bekerja atomik, tidak memicu pencatatan kas, dan mengembalikan kuota batas SP.
- [x] **Iterasi 2.5 — Perbaikan Pintu 2 (`tambah-manual`, `activation`, Input Manual Offline)** (PRD §6.2.2, `GEMINI.md` §3)
  - `tambahAnggotaManual`: ganti string `'pending'` (bukan enum!) menjadi `'menunggu_sp'` saat `setoran_awal_tunai = false`; bungkus utuh dalam `DB::transaction` tanpa `catch` kosong; cek role.
  - `terimaDanAktifkan` (`/activation`): wajib cek role (`admin`/`bendahara`/`ketua`), menyetujui transaksi SP `menunggu` yang sudah ada atau membuat transaksi SP baru untuk walk-in offline, menerapkan batas maksimal SP Rp1.000.000 (`max:1000000`), mengisi `diaktifkan_pada`, mengubah role ke `anggota`, tanpa `catch` kosong.
- [x] **Iterasi 2.6 — Larangan Hard-Delete Anggota Bertransaksi** (`GEMINI.md` §2.7)
  - Pada `AnggotaController::destroy`: tolak penghapusan (422) bila anggota memiliki riwayat simpanan/pinjaman/unit usaha/SHU; arahkan ke status `keluar` + `dinonaktifkan_pada`.
- [x] **Iterasi 2.7 — Endpoint Akses File KTP Terotorisasi** (PRD §6.2.4, §14)
  - Sediakan akses baca foto KTP dari disk `local` (`ktp/`) khusus pengurus berwenang atau pemilik akun.
- [x] **Iterasi 2.8 — Pembatasan Hak Calon Anggota (`menunggu_sp`)** (AC-06)
  - Tolak di server bila anggota yang belum `aktif` mencoba menyetor Simpanan Wajib/Sukarela atau mengajukan pinjaman.
- [x] **Iterasi 2.9 — Dokumentasi Riwayat Verifikasi via `log_audit`** (REQ-KEA-04)
  - Ekspos riwayat perubahan status anggota & dokumen dari `log_audit` tanpa membuat tabel baru di luar skema.

### Fase 3 — Simpanan Pokok 100k–1jt, Anti-Overpay & Leveling (P0/P1)

- [x] **Iterasi 3.1 — Anti-Overpay Atomik (`lockForUpdate`) pada Seluruh Kanal Setoran SP** (REQ-SIM-01, AC-03, AC-04, `GEMINI.md` §8/§10 P0-2, `docs/database.md` §8)
  - Kunci baris rekening `simpanan` (`lockForUpdate()`) di dalam `DB::transaction`.
  - Hitung `terverifikasi` (`status = 'diterima'`, setor − tarik) dan `menunggu` (`status = 'menunggu'`) untuk jenis `POKOK`.
  - `batas_maksimal_input = 1000000.00 − (terverifikasi + menunggu)`.
  - Validasi `0 < nominal <= batas_maksimal_input`; jika lewat → kembalikan 422 via `failure()` yang menyebutkan sisa batas.
  - Diterapkan di semua kanal setoran SP: `TransaksiSimpananController::store`, `storeAnggotaMenungguSp`, `storeAnggotaPending`, `update`, dan `AnggotaController::terimaDanAktifkan`.
- [x] **Iterasi 3.2 — Hapus `try/catch` Kosong & Atomisitas `KeuanganService::recordSimpanan`** (REQ-SIM-05, AC-10, `GEMINI.md` §2.5)
  - Satukan penyimpanan `transaksi_simpanan` dan `KeuanganService::recordSimpanan()` dalam satu `DB::transaction` sehingga jika pencatatan kas gagal, transaksi simpanan ikut rollback, serta mendukung seluruh jenis simpanan dinamis (`SIMPANAN_{KODE}`).
- [x] **Iterasi 3.3 — Validasi & Penyimpanan `bukti_pembayaran` serta `jenis_transaksi`** (REQ-SIM-04, `docs/database.md` §9)
  - Menambahkan `'jenis_transaksi'` ke `$fillable` model `TransaksiSimpanan` serta validasi `jenis_transaksi` (`setor`/`tarik`) dan upload file/path `bukti_pembayaran` pada `store`/`update`.
- [x] **Iterasi 3.4 — Konsistensi Perhitungan `jenis_transaksi = 'tarik'` pada Accessor** (REQ-SIM-03)
  - Accessor `Anggota::getTotalSimpananPokokAttribute` memperhitungkan `setor` dikurangi `tarik`.
- [x] **Iterasi 3.5 — Alur Pembatalan Transaksi Simpanan Tanpa Hard-Delete** (REQ-SIM-06, AC-07, `GEMINI.md` §2.7)
  - Sediakan mekanisme pembatalan transaksi simpanan dengan alasan wajib (`catatan`), pembalikan/penyesuaian kas & jurnal, dan pencatatan `log_audit`.
- [x] **Iterasi 3.6 — Penegakan `level_akses` di Server untuk Pinjaman** (REQ-KEA-06, REQ-PIN-03, `docs/alur-bisnis.md` §2.2)
  - Tolak pengajuan pinjaman (`PinjamanController::storeDariAnggota` / `storeDariPengurus`) bila `anggota->level_akses < 2` (total SP terverifikasi < Rp500.000) → 422.
- [x] **Iterasi 3.7 — Validasi Anti-Ganda Simpanan Wajib per `periode` (`YYYY-MM`)** (`docs/alur-bisnis.md` §2.4)
  - Cegah duplikasi setoran Simpanan Wajib pada `id_anggota` + `periode` yang sama (selain yang `ditolak`).
- [x] **Iterasi 3.8 — Kanal B Setoran Manual Pengurus dengan Pilihan Akun Kas/Bank & Jenis Simpanan Dinamis** (`docs/alur-bisnis.md` §2.3 & §2.4)
  - Input manual oleh pengurus otomatis berstatus `diterima` (sedangkan pengajuan anggota berstatus `menunggu`), mendukung seluruh `jenis_simpanan` secara dinamis dari DB (tidak di-hardcode), serta meneruskan `id_akun_kas_bank` (`id_akun_kas_tujuan` untuk `setor`, `id_akun_kas_asal` untuk `tarik`) ke `KeuanganService::recordSimpanan`.
- [x] **Iterasi 3.9 — Normalisasi Status Tulis `diterima`** (`GEMINI.md` §3)
  - Seluruh penulisan status transaksi simpanan hanya menulis `'diterima'` (bukan `'confirmed'`/`'terverifikasi'`).
- [x] **Iterasi 3.10 — Konfigurasi Jenis Simpanan Dinamis, Sinkronisasi Target SP & Audit Logging**
  - CRUD jenis simpanan mencatat riwayat perubahan ke tabel `log_audit`.
  - Target Simpanan Pokok dan Anti-Overpay membaca `nominal_standar` dari tabel `jenis_simpanan` di database (bukan hardcoded 1.000.000).
  - Perubahan `nominal_standar` POKOK secara otomatis menyinkronkan kolom `target_simpanan` di rekening anggota.
  - Leveling anggota (`Anggota::level_akses` dan frontend) beradaptasi dinamis terhadap target SP database.

### Fase 4 — Wiring Frontend Keanggotaan & Simpanan (`appfiks/src`) (P0/P1)

- [x] **Iterasi 4.1 — Matriks Peran & Handler Verifikasi di `pages/admin/keanggotaan/index.tsx`** (REQ-KEA-07, `docs/alur-bisnis.md` §1.4)
  - Sekretaris/Ketua/Admin memverifikasi data & KTP (`menunggu_verifikasi` → `menunggu_sp`, role tetap `calon_anggota`).
  - Bendahara/Ketua/Admin memvalidasi setoran awal SP (`activateAnggotaAfterBasicSimpanan` / `verifySavingsDeposit` → `diterima` hingga anggota `aktif` & role berubah menjadi `anggota`).
- [x] **Iterasi 4.2 — Hubungkan `handleTolakSetoranAwal`** (REQ-KEA-07, `docs/alur-bisnis.md` §1.4)
  - Sambungkan tombol tolak setoran awal di modal verifikasi ke `verifySavingsDeposit` (`isApproved: false`, `rejectionReason`).
- [x] **Iterasi 4.3 — Hubungkan `onSubmitSpPayment` pada Modal Admin** (`docs/alur-bisnis.md` §1.4 & §2.3)
  - Teruskan prop `onSubmitSpPayment` di `pages/admin/keanggotaan/index.tsx` ke `MemberVerificationModal` agar input cicilan/pelunasan SP manual dari admin berfungsi baik untuk anggota `menunggu_sp` (offline) maupun `aktif`.
- [x] **Iterasi 4.4 — Rumus Anti-Overpay Frontend Menyertakan SP `menunggu`** (REQ-SIM-02)
  - Perbarui kalkulasi sisa SP di `MemberVerificationModal.tsx` (`SpProgressPanel`) dan `SavingsTransactionsView.tsx` agar menghitung `1.000.000 − (terverifikasi + menunggu)`.
- [x] **Iterasi 4.5 — Sinkronisasi Pemanggilan Setoran Awal Calon Anggota & Jenis Simpanan Dinamis** (PRD §6.2.1)
  - Form setoran awal calon anggota (`CalonAnggotaSimpananPokok.tsx` & `DashboardTiket.tsx`) serta form simpanan anggota (`MemberDepositModal.tsx`) dan pengurus (`SavingsTransactionsView.tsx`, `pages/admin/simpanan/index.tsx`) mendukung jenis simpanan dinamis dari `jenis_simpanan` dan alur estafet penuh.
- [x] **Iterasi 4.6 — Optimasi API Fetching (In-Flight Request Deduplication, In-Memory Caching & Non-Blocking Coordination)**
  - Menerapkan in-flight request deduplication di `client.ts` untuk mencegah duplikasi panggilan GET paralel ke server.
  - Menerapkan in-memory caching (TTL 20s) untuk request GET dengan auto-invalidation pada mutasi POST/PUT/PATCH/DELETE dan logout.
  - Mengoordinasikan eager fetch di `AdminLayout.tsx` via `Promise.allSettled` pada rute dashboard tanpa cascade re-fetching berlebih.
- [x] **Iterasi 4.7 — Penguncian Maksimal Sisa Pokok, Pemisahan Komponen Modal Admin & Akurasi Buku Mutasi Anggota**
  - Pada `MemberDepositModal.tsx`, input Simpanan Pokok dibatasi maksimal sebesar sisa pokok yang belum dibayar (`remainingPokok`), dengan tombol quick-fill bayar penuh dan penonaktifan submit jika sudah lunas.
  - Memisahkan modal setor manual pengurus ke dalam komponen mandiri `AdminDepositModal.tsx` yang ramping dan modular, serta membatasi input setor pokok pengurus maksimal sebesar sisa pokok anggota terpilih.
  - Pada `pages/anggota/simpanan/index.tsx`, menyelaraskan tabel riwayat mutasi agar membaca kode/nama jenis simpanan secara akurat, tab filter dinamis dari `jenisSimpananList`, badge setor vs tarik, serta format nominal `-Rp...` (merah) untuk tarik dan `+Rp...` (hijau) untuk setor.
- [x] **Iterasi 4.8 — Reaktivitas State Redux SP, Deteksi Riil Terbayar Anggota & Optimasi Modal Admin Tanpa Network Lag**
  - Menambahkan listener `createSimpananTransaksi.fulfilled` di `anggotaSlice.ts` untuk memperbarui `total_simpanan_pokok`, `basicSavingsPaid`, dan aktivasi anggota secara optimis di memori Redux.
  - Menghitung sisa simpanan pokok di `AdminDepositModal.tsx` secara reaktif dari gabungan state anggota dan daftar mutasi di `state.simpanan.allItems` tanpa perlu me-refresh halaman.
  - Menghapus 5 re-fetch API serentak pada tombol simpan modal admin, mengimplementasikan `useMemo` pada data master, dan conditional mounting pada modal admin sehingga tombol Simpan dan Batal merespons instan.
  - Memperbaiki perhitungan `paidPokok` di `MemberDepositModal.tsx` dan `pages/anggota/simpanan/index.tsx` (termasuk fallback `currentUser.anggota` dan dispatch `fetchSimpanan` saat awal load) sehingga nominal terbayar terbaca akurat dan batas maksimal setoran sesuai sisa tagihan sebenarnya.
- [x] **Iterasi 4.9 — Penyelarasan Input Setoran Offline Simpanan Pokok di Modal Verifikasi Anggota**
  - Mengeliminasi opsi cicilan/angsuran/tenor pinjaman yang tidak relevan di `MemberVerificationModal.tsx`.
  - Menetapkan aturan setoran awal SP minimal Rp100.000 untuk calon anggota `menunggu_sp` dan batas atas maksimal sebesar sisa kekurangan SP (`remaining`).
  - Menyediakan tombol pintas "Setoran Awal (100rb)" dan "Set Maksimal Sisa", serta menghubungkan kalkulasi reaktif dengan daftar transaksi simpanan di store Redux.
  - Menyelaraskan form input offline oleh Bendahara/Ketua (dengan pemilihan kas/bank) sehingga dapat dicatat dari modal keanggotaan maupun halaman transaksi simpanan.
- [x] **Iterasi 4.10 — Isolasi Server-Side Data Simpanan & Transaksi Simpanan Anggota Login (Anti-Data Leakage)**
  - Mengamankan endpoint `GET /api/transaksi-simpanan` dan `GET /api/simpanan` di backend agar otomatis mendeteksi pengguna login via token JWT. Jika ber-role `anggota` atau `calon_anggota` (non-pengurus), query mutlak dikunci ke `id_anggota` milik pengguna tersebut (`where('id_anggota', $idAnggota)`), mencegah kebocoran data anggota lain dan menjamin keakuratan kalkulasi di portal anggota.
  - Memisahkan akses pengurus (`admin`, `ketua`, `bendahara`, `sekretaris`, `pengawas`) yang tetap dapat melihat seluruh data secara menyeluruh, memfilter by `id_anggota`/`memberId`, atau memfilter data milik sendiri melalui parameter `saya=true`.
  - Menyediakan rute baru `GET /api/transaksi-simpanan/saya` dan `GET /api/simpanan/saya`, serta memindahkan `GET /api/transaksi-simpanan` ke dalam grup middleware `api-auth`.
  - Mengamankan method `show` di kedua controller dengan HTTP 403 jika non-pengurus mencoba mengakses data simpanan milik anggota lain.
  - Memperbaiki kalkulasi KPI ringkasan simpanan dan riwayat aktivitas simpanan pada `pages/anggota/dashboard/index.tsx` serta isolasi rekening di `pages/anggota/simpanan/index.tsx` agar tidak bergantung pada ID statis dan membaca mutasi riil pengguna login secara instan.
- [x] **Iterasi 4.11 — Validasi Minimal Kelipatan Rp 500 Perak, Anti-Input Receh & Batas Minimal SP Rp 5.000**
  - Menerapkan validasi backend di `JenisSimpananController.php` untuk menolak input nominal iseng/receh di bawah Rp 500 (HTTP 422) dan khusus Simpanan Pokok menolak input di bawah Rp 5.000.
  - Mengotomatiskan pembulatan ke kelipatan Rp 500 perak terdekat pada nominal jenis simpanan dan transaksi setoran simpanan (`round($nominal / 500) * 500`) untuk menangani angka koma atau pecahan tidak bulat (misal Rp 1.000.010 atau Rp 1.000.000,10 dibulatkan menjadi Rp 1.000.000).
  - Menetapkan batas minimal input setoran cicilan Simpanan Pokok di frontend (`MemberDepositModal.tsx`, `AdminDepositModal.tsx`, `MemberVerificationModal.tsx`) menjadi **Rp 5.000** dengan kelipatan `step={500}`.
- [x] **Iterasi 4.12 — Akurasi Card KPI Simpanan Pokok Terkumpul, Sisa Kewajiban & Status Lunas Anggota**
  - Memperbaiki pembacaan data KPI Simpanan Pokok pada `pages/anggota/simpanan/index.tsx` agar menampilkan nominal terkumpul riil anggota (`paidPokok = Math.max(memberProfile.total_simpanan_pokok, summary.pokok)`).
  - Menampilkan informasi dinamis sisa kewajiban yang harus dibayarkan (`Sisa yang harus dibayarkan: Rp...`) jika belum lunas, dan keterangan status **"Lunas"** jika Simpanan Pokok telah terpenuhi $\ge$ target.
- [x] **Iterasi 4.13 — Redesain Layout & Penyelarasan Style Modal Input Anggota (`MemberManagementActionModal.tsx` & Subkomponen)**
  - Mengubah lebar modal menjadi proporsional `maxWidth="2xl"` (tidak melar berlebihan di monitor lebar dan nyaman dibaca).
  - Merombak navigasi aksi menjadi segmented tabs modern (Anggota Baru, Input Anggota Lama, Impor Massal CSV) dengan icon Lucide (`UserPlus`, `UserCheck`, `FileSpreadsheet`) dan subteks penjelas.
  - Mengelompokkan seluruh field formulir yang banyak (15+ field biodata, pekerjaan, alamat, akun kredensial, dan pencatatan saldo awal simpanan) menjadi kartu-kartu section tematik berbingkai rapi (`MemberProfileFields.tsx`, `NewMemberForm.tsx`, `LegacyMemberForm.tsx`) dengan icon penanda (`User`, `Phone`, `Briefcase`, `Key`, `Coins`, `Wallet`, `History`) dan warna aksen emerald koperasi.
  - Menyediakan sticky action footer (tombol Simpan & Batal) sehingga admin dapat menyelesaikan pengisian tanpa harus menggulir berulang kali ke bawah form panjang.
  - Menghubungkan nilai terkumpul ke `MemberDepositModal` agar sisa simpanan pokok dan batas input setoran di modal langsung sinkron.
- [x] **Iterasi 4.14 — Optimasi Menyeluruh API Calls & Eliminasi Double Fetch (Backend N+1 Query & Redux Condition Guard)**
  - Mengoptimasi backend `AnggotaController::index` dengan menghitung `total_sp_setor` dan `total_sp_tarik` langsung di SQL via `withSum`, serta meng-cache target SP secara static di model `Anggota.php`, memangkas query database dari 150+ subqueries menjadi hanya 3 query (mempercepat respons backend hingga 4x lipat).
  - Menerapkan Redux Toolkit `condition` guard di seluruh slice data master (`referensiSlice`, `simpananSlice`, `pinjamanSlice`, `keuanganSlice`): jika data sudah ada di memory Redux (`length > 0`), pemanggilan di-skip 0ms tanpa request ke server kecuali flag `{ force: true }` diberikan.
  - Menerapkan Data Freshness Guard (`isCacheFresh`) 30 detik pada slice transaksional (`anggotaSlice`, `simpananSlice`, `pinjamanSlice`), mencegah ledakan double/triple fetch saat komponen me-mount berulang kali atau berganti tab.
  - Memperpanjang TTL HTTP client cache untuk data master menjadi 5 menit di `client.ts`, dengan auto-invalidation seketika saat ada operasi mutasi (POST, PUT, PATCH, DELETE) agar data selalu fresh dan dinamis.
- [x] **Iterasi 4.15 — Standardisasi Full URL Image Backend-to-Frontend & Dedicated KTP Streaming**
  - Menerapkan Accessor `getBuktiPembayaranAttribute` di `TransaksiSimpanan.php` dan `getFotoKtpAttribute` di `Anggota.php` yang secara otomatis mengembalikan Full Absolute URL (`http://.../storage/...` atau route streaming).
  - Menyediakan endpoint streaming berkas KTP: `GET /api/anggota/{id_anggota}/foto-ktp` di `AnggotaController.php` & `routes/api.php` yang mengalirkan berkas KTP dari disk local privat (`storage/app/ktp/...`), disk public, maupun base64 data URI dengan MIME type yang tepat (`response()->file(...)`).
  - Menyelaraskan seluruh keluaran gambar CMS pada `CmsPublicController.php` dan `CmsAdminController.php` agar selalu mengembalikan Full URL absolut dinamis berbasis scheme & HTTP host incoming request.
  - Menyederhanakan penanganan gambar di frontend (`MemberVerificationModal.tsx`, `SavingsTransactionsView.tsx`, `pages/anggota/simpanan/index.tsx`) sehingga langsung merender URL dari backend tanpa perlu repot melakukan concat `VITE_API_BASE_URL` atau regex replace `/storage/`.
- [x] **Iterasi 4.16 — Penyelarasan Modal Input Manual Transaksi Simpanan & Pelacakan Sisa SP Komprehensif** (`SavingsTransactionsView.tsx` & `AdminDepositModal.tsx`)
  - Menghubungkan modal terpadu `AdminDepositModal` pada halaman riwayat transaksi simpanan admin (`/admin/simpanan/transaksi` via `SavingsTransactionsView.tsx`) agar identik dengan halaman `/admin/simpanan`.
  - Mengeliminasi form modal manual inline lama yang belum memiliki pelacakan sisa dan maksimal pembayaran Simpanan Pokok yang seragam.
  - Memutakhirkan `AdminDepositModal.tsx` dengan pelacakan komprehensif Simpanan Pokok: menghitung total terbayar (`paidPokok`) dan antrean verifikasi (`pendingPokok`), mengunci batas atas input setoran ke sisa kewajiban riil (`maxAllowedPokok`), menyediakan tombol cepat "Set Maksimal Sisa", kartu informasi visual status lunas/antrean, serta auto-refresh data simpanan dan anggota ke Redux store setelah transaksi berhasil dibukukan.
- [x] **Iterasi 4.17 — Integritas Saldo Simpanan Sah & Kejelasan Transparansi Status Antrean Verifikasi** (`appfiks/src/pages/anggota/simpanan/index.tsx`, `MemberDepositModal.tsx`, `pages/anggota/dashboard/index.tsx`, `pages/anggota/pinjaman/index.tsx`, `anggotaSlice.ts`)
  - Menegakkan prinsip akuntansi mutlak: angka saldo aktif, total simpanan, dan target sisa tagihan TIDAK disentuh/berkurang/bertambah saat anggota baru mengirim pengajuan setoran yang masih berstatus `menunggu`.
  - Memisahkan penghitungan simpanan sah (`verifiedSavingsHistory`, `summary.total`, `summary.pokok`, `summary.wajib`) murni dari transaksi berstatus `diterima` (beserta sinonim valid `terverifikasi`, `confirmed`, `verified`, `accepted`).
  - Menghitung dana dalam antrean verifikasi (`pendingSummary`, `pendingTotal`, `pendingPokok`, `pendingWajib`) secara transparan dan menampilkannya di kartu e-KTA digital, kartu Simpanan Wajib, StatCard, serta banner notifikasi kuning informatif.
  - Memperbaiki `MemberDepositModal`: sisa tagihan pokok sah tidak berkurang saat pengajuan pending dibuat, batas maksimal setoran anti-overpay memperhitungkan antrean (`maxAllowedPokokDeposit = Math.max(0, remainingPokok - pendingPaidPokok)`), dan memberikan notifikasi transparan jika sisa tagihan telah diajukan seluruhnya.
  - Memperbaiki `pages/anggota/pinjaman/index.tsx`: penguncian fasilitas pinjaman (Level 2) murni membaca Simpanan Pokok sah terverifikasi (`setor` minus `tarik`), dilengkapi penjelasan edukatif jika pembukaan pinjaman sedang menunggu verifikasi setoran SP oleh bendahara.
  - Memutakhirkan `pages/anggota/simpanan/index.tsx` dengan Hero Tracking Card Antrean terpadu, itemized cards rincian transaksi antrean (no. bukti, nominal tebal, metode, tombol lihat struk, status progress), dedicated Card KPI Dana Dalam Antrean, tab filter khusus `⏳ Antrean (N)`, serta highlight aksen visual pada tabel mutasi.
  - Lulus verifikasi terminal `npm --prefix appfiks run build` (0 error, exit code 0).
- [x] **Iterasi 4.18 — Idempotensi State Verifikasi Transaksi Simpanan & Eliminasi Hardcode Berbasis Pengaturan Dinamis** (REQ-SIM-01, REQ-SIM-04, REQ-PIN-01, `TransaksiSimpananController.php`, `SavingsTransactionsView.tsx`, `anggotaSlice.ts`, `MemberDepositModal.tsx`, `AdminDepositModal.tsx`, `MemberVerificationModal.tsx`, `pages/anggota/pinjaman/index.tsx`)
  - **Backend Idempotensi & Audit Log:** Menolak verifikasi transaksi yang sudah diterima/ditolak (hanya mengizinkan transaksi berstatus `menunggu`), serta mencatat `log_audit` saat verifikasi atau penolakan. Mengganti hardcode minimal setoran SP dengan pembacaan dinamis `$simpananAkun->jenisSimpanan->minimal_setoran`.
  - **Frontend Guard Verifikasi & Reaktivitas Cache:** Memvalidasi `row.isPending && row.status === 'menunggu'` sebelum eksekusi approval/rejection di `SavingsTransactionsView.tsx`, membatasi tombol aksi hanya pada status menunggu, dan meng-invalidate cache keanggotaan Redux (`lastFetched = null`) saat `verifySavingsDeposit.fulfilled`.
  - **Eliminasi Hardcode Simpanan & Verifikasi:** Menghapus angka statis 5k, 10k, 100k, 1jt pada `MemberDepositModal`, `AdminDepositModal`, dan `MemberVerificationModal`, menggantinya dengan nilai dinamis database `jenis_simpanan.minimal_setoran` dan `jenis_simpanan.nominal_standar`.
  - **Dinamisasi Modul Pinjaman Anggota:** Menghubungkan produk pinjaman aktif dari database (`fetchJenisPinjaman`), plafon dinamis (`minimal_pinjaman` & `maksimal_pinjaman`), pilihan tenor dinamis (`minimal_tenor` s.d. `maksimal_tenor`), biaya admin dinamis, serta meneruskan `id_jenis_pinjaman` ke endpoint backend.
  - Lulus verifikasi terminal `php -l TransaksiSimpananController.php` (exit code 0) dan `npm --prefix appfiks run build` (exit code 0).
- [x] **Iterasi 4.19 — Standardisasi Menyeluruh Seluruh Modal Dialog & Penampil Gambar Bebas Broken Image** (`imageUrl.ts`, `MemberVerificationModal.tsx`, `pages/anggota/simpanan/index.tsx`, `SavingsTransactionsView.tsx`, `DashboardTiket.tsx`, `MemberDepositModal.tsx`, `ProfileSettingsModal.tsx`, `AuthNavbar.tsx`, `AdminSidebar.tsx`, `MemberNavbar.tsx`, `MemberLayout.tsx`, `CmsImageUploader.tsx`, CMS Admin Pages & Tabs, Landing Components)
  - Mengembangkan helper `resolveImageUrl` agar mendukung Base64, Blob URL, URL backend absolut/relatif, route streaming KTP `/api/anggota/{id}/foto-ktp`, pencegahan mixed content HTTPS, dan SVG Data URI resmi koperasi (`DEFAULT_IMAGE_FALLBACK`).
  - Memperbaiki bug kritis concat `/storage/` pada KTP di `MemberVerificationModal.tsx` yang sebelumnya menghasilkan URL 404.
  - Memasang `onError` fallback pada seluruh 40 kemunculan tag `<img>` di modal dialog, lightbox preview bukti bayar simpanan, struk, QRIS, foto KTP, avatar profil, logo navigasi, modul CMS admin, dan landing page.
  - Lulus verifikasi terminal `npm --prefix appfiks run build` (exit code 0, 0 error).

  - [x] **Iterasi 4.20 — Perbaikan Bug Tampilan & Full CRUD Modul Rekening Simpanan Admin** (REQ-SIM-01, REQ-SIM-04, `SimpananController.php`, `Simpanan.php`, `simpananApi.ts`, `simpananSlice.ts`, `appfiks/src/pages/admin/simpanan/rekening/index.tsx`, `appfiks/src/pages/admin/simpanan/rekening/detail.tsx`)
    - **Penyelesaian Bug Data Kosong:** Menghubungkan `useEffect` pemuatan data otomatis (`fetchSimpananAccounts({ all: true })`, `fetchSimpanan()`, `fetchAnggota()`, `fetchJenisSimpanan()`) pada halaman index dan detail, mengganti filter statis `status === 'ACTIVE'` menjadi penanganan status dinamis backend (`aktif` / `ACTIVE`).
    - **Tab Ganda Interaktif:** Menyediakan Tab Buku Rekening Simpanan (menampilkan 123 data riil tabel `simpanan` database, nomor rekening unik `SP-xxx`/`SW-xxx`, nama & nomor anggota, saldo terverifikasi, target, tgl buka, status rekening, dan aksi) serta Tab Rekapitulasi per Anggota Aktif (pokok, wajib, sukarela, total, setoran terakhir).
    - **Full CRUD Rekening:**
      - *Create:* Modal Buka Rekening Baru (pilih anggota, pilih jenis simpanan dinamis, target simpanan opsional, generate nomor rekening unik otomatis dari `NomorUnikService`, sync sequence PG, audit log).
      - *Read:* Daftar rekening riil dan halaman detail mutasi (`detail.tsx`) yang tahan refresh/direct access, menampilkan daftar rekening fisik anggota, mutasi transaksi dengan running balance, dan kartu antrean setoran pending.
      - *Update:* Modal Edit Rekening (ubah target simpanan, ubah status rekening menjadi aktif/dibekukan/ditutup, audit log).
      - *Delete / Close:* Modal Konfirmasi Tutup Rekening dengan proteksi akuntansi keuangan (jika ada mutasi, rekening diubah status menjadi `ditutup` bukan di-hard delete, audit log).
    - **Lulus Verifikasi Terminal:** `php -l SimpananController.php` (0 errors), `php -l Simpanan.php` (0 errors), `php artisan route:list --path=simpanan` (21 rute valid), `npm --prefix appfiks run build` (lulus 100% dalam 4.15s, 0 error).
  - [x] **Iterasi 4.21 — Penyelarasan Seluruh Modul Tabel ke Template BaseTable & DataTable Terpadu** (`BaseTable.tsx`, `DataTable.tsx`, `audit-log.tsx`, `AkunKasBankTable.tsx`, `riwayat-transaksi.tsx`, `pages/anggota/simpanan/index.tsx`, `pages/anggota/pinjaman/index.tsx`, `pages/anggota/dashboard/index.tsx`, `saldo-awal.tsx`, `neraca-saldo.tsx`)
    - Menyeragamkan seluruh tabel data pada aplikasi ke template terpadu berstandar institucional koperasi (container `rounded-2xl`, border `#DCE3DE`, thead `#F8FAF7` uppercase tracking-wider, baris hoverable `#F8FAF7`, pagination controls rows-per-page 10/15/25/50, nomor halaman, dan tombol refresh data anti-spam 3 detik).
    - Mengonversi modul-modul yang sebelumnya masih menggunakan tag `<table>` manual (Audit Log Admin, Master Kas & Bank, Riwayat Transaksi Anggota, Mutasi Simpanan Anggota, Angsuran & Pinjaman Anggota, Ringkasan Simpanan Dashboard, Saldo Awal Akuntansi, dan Neraca Saldo Akuntansi) menjadi implementasi BaseTable/DataTable yang bersih, konsisten, dan bebas broken layout.
    - Lulus verifikasi terminal `npm --prefix appfiks run build` (lulus 100% dalam 4.71s, 0 errors).

### Fase 5 — Hardening Modul Pinjaman (P1)

- [x] **Iterasi 5.1 — Aturan Dua Penyetuju Berbeda & Penghapusan Try/Catch Kosong** (`docs/alur-bisnis.md` §3.2, BUG-006)
  - Dua penyetuju berbeda ditegakkan (`id_penyetuju_dua !== id_penyetuju_satu`) di `PinjamanController::setujui`.
  - Hapus `try/catch` kosong pada pencairan kas `PencairanPinjamanController::store` agar rollback transaksi DB berjalan jika pencatatan kas gagal.
- [x] **Iterasi 5.2 — Atomisitas & Invarian `PembayaranPinjamanController`** (REQ-PIN-06, `docs/alur-bisnis.md` §3.2, BUG-003, BUG-017, BUG-018)
  - Bungkus pembayaran dalam `DB::transaction` dengan `lockForUpdate()` pada `pinjaman` & `angsuran_pinjaman`.
  - Kurangi `angsuran.sisa_tagihan` dan `pinjaman.sisa_pinjaman`, ubah status angsuran ke `lunas` saat `sisa_tagihan == 0`, dan ubah `pinjaman.status = 'lunas'` + `dilunasi_pada` saat `sisa_pinjaman == 0`.
  - Hapus `try/catch` kosong di sekitar `KeuanganService::recordPembayaranPinjaman`.
- [x] **Iterasi 5.3 — Otorisasi Verifikasi Pembayaran & Akses Baca Detail Pinjaman** (`docs/alur-bisnis.md` §6, BUG-012)
  - Wajibkan role `bendahara`/`admin` pada mutasi pembayaran pinjaman.
  - Aktifkan kembali pengecekan kepemilikan pinjaman pada `PinjamanController::show` (HTTP 403 jika non-pengurus mencoba membaca pinjaman milik anggota lain).
- [x] **Iterasi 5.4 — Penanganan Status `macet` & Pembayaran Komponen Pinjaman** (`docs/database.md` §4.1)
  - Sediakan transisi pinjaman ke `macet` oleh pengurus berwenang (`admin`/`ketua`/`bendahara`) + `AuditLogService` dan pencatatan otomatis `detail_pembayaran_pinjaman` saat pembayaran angsuran.
- [x] **Iterasi 5.5 — Pengamanan `dicatat_oleh` dari User Login** (`operasional-keuangan.md` §3, BUG-018)
  - Isi otomatis `dicatat_oleh` dari `$request->user('api')->id` pada pembayaran pinjaman dan transaksi simpanan, menolak pemalsuan ID pencatat.
- [x] **Iterasi 5.6 — Integritas Relasi Pinjaman Backend & Reaktivitas Safe Merging Redux State** (`PinjamanController.php`, `pinjamanSlice.ts`, `PinjamanTable.tsx`, `pages/admin/pinjaman/index.tsx`)
  - Mengeliminasi kembalian `$item->fresh()` mentah tanpa relasi di backend `PinjamanController` (`setujui`, `update`, `tolak`, `batal`, `buatPengajuan`) dengan selalu menyertakan relasi `anggota`, `jenisPinjaman`, dan `periode`.
  - Menerapkan helper `mergePinjamanItem` di Redux store `pinjamanSlice.ts` yang mempertahankan objek relasi (`anggota`, `jenis_pinjaman`, `periode`, `pencairan`, `pembayaran`) agar tidak tertimpa menjadi `undefined` saat status persetujuan 1 atau 2 berubah.
  - Memperbarui type definition `Pinjaman` di `appfiks/src/types/pinjaman.ts` dan menambahkan invalidasi cache `{ force: true }` pada mutasi pinjaman.
  - Nama anggota dan nama jenis pinjaman tampil konsisten tanpa berubah menjadi fallback `Anggota #id` atau `-` saat eksekusi mutasi tanpa perlu me-refresh browser.
- [x] **Iterasi 5.7 — Pemantauan Status Pengajuan Pinjaman, Kelengkapan Riwayat Transaksi Anggota, & Interaktifitas Pembayaran Angsuran** (`PinjamanController.php`, `PembayaranPinjamanController.php`, `appfiks/src/pages/anggota/pinjaman/index.tsx`, `appfiks/src/pages/anggota/riwayat-transaksi.tsx`, `pinjamanApi.ts`, `pinjamanSlice.ts`)
  - **Monitoring Status Pengajuan Pinjaman (`pendingPinjaman`):** Menampilkan pinjaman yang sedang diajukan/diproses (`diajukan`, `disetujui`) pada halaman anggota dengan visual Stepper Progress 4 Tahap (1. Pengajuan Dikirim -> 2. Peninjauan Bendahara -> 3. Persetujuan Ketua -> 4. Pencairan Dana Kas), kartu detail pengajuan, estimasi cicilan per bulan, dan tombol pembatalan.
  - **Monitoring & Pembayaran Angsuran Pinjaman Interaktif:** Menormalisasi siklus periode 3 bulanan dan jadwal angsuran bulanan (`normalizedInstallments`), menyediakan filter angsuran (`Semua`, `Belum Lunas`, `Lunas`), serta modal interaktif pembayaran angsuran dengan opsi bayar tunai di kasir, transfer bank penampungan, atau scan QRIS dinamis koperasi (lengkap dengan tautan unduh QRIS) dan input nominal fleksibel (lunas atau cicil sebagian).
  - **Guard Backend Pembayaran Angsuran:** Normalisasi nominal dari sisa tagihan angsuran jika dikosongkan, default tanggal pembayaran & metode TUNAI, serta guard otorisasi kepemilikan pinjaman (anggota hanya boleh membayar pinjamannya sendiri, HTTP 422/403).
  - **Kelengkapan Seluruh Riwayat Transaksi Anggota (`riwayat-transaksi.tsx`):** Menghilangkan ketergantungan pada tabel kas internal pengurus yang tidak dapat diakses anggota; mengagregasikan 3 sumber transaksi riil anggota (transaksi simpanan setor/tarik, pencairan modal pinjaman masuk, dan pembayaran angsuran pinjaman keluar) dengan pencocokan anggota yang tangguh, Stat Cards ringkasan mutasi (Total Transaksi, Total Dana Masuk Inflow, Total Dana Keluar Outflow), dan tab filter kategori.
  - Lulus verifikasi terminal `php -l PembayaranPinjamanController.php` (exit code 0) dan kompilasi frontend `npm --prefix appfiks run build` (built in 6.36s, 0 error).

### Fase 6 — Unit Usaha, Aset, Keuangan/Jurnal & SHU (P1/P2)

- [x] **Iterasi 6.1 — Mutasi Otomatis `barang.stok_saat_ini` & Snapshot HPP** (`docs/alur-bisnis.md`, `operasional-keuangan.md` §7)
  - Saat `PembelianBarang` / `DetailPembelianBarang` disimpan: tambah `barang.stok_saat_ini` (`lockForUpdate`).
  - Saat `PenjualanBarang` / `DetailPenjualanBarang` disimpan: validasi stok cukup, kurangi `barang.stok_saat_ini`, hitung `subtotal_penjualan` & `subtotal_hpp`, perbarui `total_penjualan`, dan catat kas dalam satu `DB::transaction` tanpa `catch` kosong.
- [x] **Iterasi 6.2 — Integrasi `KeuanganService` ↔ `jurnal_umum` (`id_transaksi_keuangan`) & Jurnal Penutup** (PRD §9.2)
  - Hapus `try/catch` kosong di seluruh pemanggilan `KeuanganService`.
  - Sediakan jembatan pencatatan jurnal otomatis (`generateAutoJournalForKeuangan`) ketika periode akuntansi `OPEN` tersedia, serta jurnal penutup (`CLOSING`) otomatis saat tutup periode.
- [x] **Iterasi 6.3 — Standarisasi Modul Akuntansi ke Bahasa Indonesia & Role Check `AkuntansiController`** (`GEMINI.md` §2/§6/§9, PRD §4.3):
  - Migrasi skema database PostgreSQL ke Bahasa Indonesia: `periode_akuntansi`, `akun_akuntansi`, `jurnal_umum`, dan `detail_jurnal_umum` beserta penamaan kolom Bahasa Indonesia (`tanggal_mulai`, `tanggal_selesai`, `kode`, `nama`, `jenis`, `kelompok_akun`, `id_induk_akun`, `posisi_laporan`, `saldo_normal`, `aktif`, `nomor`, `id_periode_akuntansi`, `tanggal`, `keterangan`, `id_transaksi_keuangan`, `dibuat_oleh`, `diposting_oleh`, `dibatalkan_oleh`, `diposting_pada`, `dibatalkan_pada`, `alasan_pembatalan`, `id_pembalik_dari`, `id_jurnal_umum`, `id_akun_akuntansi`, `debit`, `kredit`, `id_anggota`, `id_pinjaman`, `id_barang`, `id_aset`).
  - Model Eloquent baru: `PeriodeAkuntansi`, `AkunAkuntansi`, `JurnalUmum`, dan `DetailJurnalUmum` dilengkapi accessor dua arah dan alias kelas lama (`AccountingPeriod`, `AccountingAccount`, `GeneralJournal`, `GeneralJournalLine`) untuk backward compatibility.
  - Controller `AkuntansiController` dan rute `/akuntansi/...` serta `/laporan/...` dengan alias rute `/accounting/...` dan `/reports/...`.
  - Seeder `ChartOfAccountsSeeder` dan `KeuanganDanAkuntansiSeeder` diperbarui mengarah ke tabel baru, sequence tersinkronisasi via `BaseModularSeeder::syncAllSequences()`.
  - Frontend `akuntansiApi.ts` diperbarui mengarah ke rute `/akuntansi/periode`, `/akuntansi/akun`, `/akuntansi/jurnal`, dan `/laporan/*`. Lolos kompilasi `npm run build` dan linting PHP `php -l`.
- [x] **Iterasi 6.4 — Presisi `bcmath` pada `processPenyusutanTahunan` & Jurnal `DEPRECIATION`** (`GEMINI.md` §1)
  - Ganti perhitungan `float` pada penyusutan tahunan aset dengan `bcmath` di dalam `DB::transaction` dan catat jurnal `DEPRECIATION` otomatis.
- [x] **Iterasi 6.5 — Validasi Komponen Skema SHU Sesuai Akta Notaris (Total 100% per Kelompok)** (`docs/alur-bisnis.md` §5.2)
  - Pembagian AD/ART Notaris resmi 100%: Dana Cadangan 20%, Anggota 50% (50% simpanan dan 50% transaksi: 25% pinjaman + 25% pembelian), Pengurus & Pengawas 15%, Karyawan 5%, Dana Sosial 5%, Dana Pendidikan 2,5%, Dana Pembangunan Wilayah Kerja 2,5%.
  - Tersinkronisasi pada `seedShu.ts`, `ShuSeeder.php`, dan mesin hitung `shuEngine.ts` & `KeuanganService::processBatchShu`.
- [x] **Iterasi 6.6 — Perhitungan & Persetujuan Periode SHU + Enum & Check Constraints** (`docs/alur-bisnis.md` §5.2, REQ-KEA-06)
  - Migration PostgreSQL `2026_11_15_000001_add_shu_enum_check_constraints.php` menegakkan check constraints untuk `skema_shu.status`, `komponen_skema_shu.dasar_perhitungan`, `komponen_skema_shu.jenis_penerima`, `periode_shu.status`, `hasil_shu_penerima.jenis_penerima`, `hasil_shu_penerima.status_pembayaran`, `pembayaran_shu.metode_pembayaran`, dan `pembayaran_shu.status`.
  - Seluruh controller SHU (`SkemaShuController`, `KomponenSkemaShuController`, `PeriodeShuController`, `HasilShuPenerimaController`, `PembayaranShuController`) menerapkan validasi form input `Rule::in()`.
  - Hapus `try/catch` kosong di `PembayaranShuController` digantikan logging audit.
  - Distribusi dan pelaporan SHU mencatat seluruh entitas penerima (anggota, pengurus, pengawas, karyawan, dan dana kelembagaan).
- [x] **Modularisasi & Simulasi Komprehensif Database Seeder (`DatabaseSeeder.php`)**:
  - Pemecahan seeder monolitik `KoperasiDemoSeeder.php` menjadi 12 seeder modular per domain (`PeranDanHakAksesSeeder`, `UserSeeder`, `AnggotaSeeder`, `AkunKasBankSeeder`, `SimpananSeeder`, `PinjamanSeeder`, `UnitUsahaSeeder`, `AsetSeeder`, `ShuSeeder`, `ChartOfAccountsSeeder`, `KeuanganDanAkuntansiSeeder`, `CmsContentSeeder`, `PengaturanSistemSeeder`) yang dipanggil secara sekuensial dari `DatabaseSeeder.php` dan ditutup dengan sinkronisasi sequence auto-increment PostgreSQL via `BaseModularSeeder::syncAllSequences()`.
  - Mencakup simulasi multi-tahun (`2023`, `2024`, `2025`, `2026`), seluruh status keanggotaan estafet (`menunggu_verifikasi`, `menunggu_sp`, `menunggu_revisi`, `aktif` Level 1–3, `keluar`), jenis simpanan dinamis (`POKOK`, `WAJIB`, `SUKARELA`, `THR`, `QURBAN`), pinjaman 7 status & 2 skema, unit usaha & penyusutan aset lintas tahun, 3 periode SHU (`2024`, `2025`, `2026`), arus kas `transaksi_keuangan` terhubung penuh, serta periode akuntansi & jurnal umum seimbang (`general_journals` + `general_journal_lines` + `log_audit`).
- [x] **Penyelarasan Saldo Kas & Bank, Master Kategori Operasional & Guard Saldo Kas Backend** (`operasional-keuangan.md`, `GEMINI.md` §8/§10):
  - Memperbaiki akar penyebab kas & bank bernilai minus dengan menyelaraskan `saldo_awal` di `AkunKasBankSeeder.php` (Kas Tunai: Rp 100.000.000, Bank BRI: Rp 500.000.000, Bank Mandiri: Rp 100.000.000, Bank BJB: Rp 50.000.000) dan menyinkronkannya dengan Jurnal Umum Saldo Awal 2023.
  - Melengkapi 10 kategori transaksi operasional (`PEMBELIAN_ASET`, `BEBAN_LEGALITAS`, `BEBAN_SEWA`, `BEBAN_GAJI`, `BEBAN_RAPAT`, `BEBAN_ATK`, `BEBAN_TRANSPORTASI`, `BEBAN_LAINNYA`, `PENDAPATAN_LAIN`, `TRANSFER_ANTAR_KAS`) di `kategori_transaksi_keuangan` sehingga tidak lagi jatuh ke fallback salah (`PENARIKAN_SIMPANAN`).
  - Menghubungkan sinkronisasi pencairan pinjaman status `berhasil` & `dicairkan` ke `transaksi_keuangan`.
  - Menerapkan helper `KeuanganService::getSaldoAkunKasBank()` dan guard pengecekan kecukupan saldo di `TransaksiKeuanganController::store` untuk memblokir penarikan/pengeluaran kas yang melebihi saldo tersedia (anti-overdraft).
  - Total saldo kas & bank koperasi berhasil pulih dan surplus stabil di angka **+Rp 236.411.025,20**.
- [x] **Iterasi 6.7 — Otorisasi Modul SHU, Aset & Unit Usaha** (`docs/alur-bisnis.md` §6)
  - Terapkan pemeriksaan role pengurus pada seluruh route tulis skema/periode/pembayaran SHU, unit usaha, pinjaman, dan aset.
- [x] **Iterasi 6.8 — Append-Only `log-audit`** (`operasional-keuangan.md` §3)
  - Tolak `update` dan `destroy` pada `LogAuditController` (422) agar jejak audit tidak dapat dimanipulasi.
- [ ] **Iterasi 6.9 — SOP Kasir di UI Tanpa Endpoint Baru Ilegal** (`GEMINI.md` §3, `docs/alur-bisnis.md` §4.1)
  - Pastikan alur pembayaran simpanan, angsuran, penjualan, dan kas di halaman admin terhubung bersih ke endpoint yang ada tanpa mengasumsikan `/api/kasir/*`.

### Fase 7 — CMS & Sinkronisasi Kontrak FE–BE (P2)

- [x] **Iterasi 7.1 — Role Check pada `/api/cms/admin/*`** (`docs/alur-bisnis.md` §6)
  - Batasi seluruh aksi tulis `CmsAdminController` hanya untuk role `admin,ketua,sekretaris` (403 jika bukan).
- [x] **Iterasi 7.2 — Sinkronisasi Slice & Service CMS Frontend** (PRD §10.4)
  - Pastikan FE menggunakan kontrak kanonik `/api/cms/content` & `/api/cms/admin/*` (`section_key` + `content_payload`), bukan `/cms/pages` atau `/cms/settings` yang tidak ada.
  - Hapus halaman duplikat usang di `src/pages/admin/konten/` dan sinkronkan `AdminLayout.tsx` ke `ambilKontenCmsAdmin`.
- [x] **Iterasi 7.5 — Tampilan Logo & Branding Koperasi Dinamis pada Navbar Pengurus & Sidebar** (`AuthNavbar.tsx`, `AdminSidebar.tsx`, `AdminLayout.tsx`, `imageUrl.ts`, `MemberNavbar.tsx`, `Navbar.tsx`)
  - Menghubungkan logo dan identitas koperasi dari CMS (`state.cms.kontenPublik`) ke Navbar Pengurus (`AuthNavbar.tsx`) dan Sidebar Pengurus (`AdminSidebar.tsx`).
  - Menambahkan utilitas `resolveImageUrl` untuk me-resolve path storage gambar Laravel (`/storage/...`) secara dinamis terhadap origin backend API (`http://localhost:4080`), mencegah error 404 saat diakses dari port frontend (seperti 8443 atau 5173).
  - Menginisialisasi pemuatan konten branding CMS secara global di `AdminLayout.tsx` saat aplikasi dibuka oleh pengurus.
  - Menyelaraskan navbar anggota (`MemberNavbar.tsx`) dan landing page (`Navbar.tsx`) dengan fallback ikon bila logo kosong/gagal muat.
- [x] **Iterasi 7.6 — Editor Peta Interaktif Leaflet & Unified Multi-Section Draft Save CMS** (`CmsManagement.tsx`, `CmsAdminController.php`, `CmsPublicController.php`)
  - Mengimplementasikan editor peta interaktif berbasis Leaflet pada CMS Kontak (`/admin/konten/kontak`) persis seperti referensi Satria: admin dapat mengedit alamat, patokan lokasi, link Google Maps, serta menggeser (drag & drop) marker pin atau mencari lokasi via kotak pencarian untuk mengisi latitude/longitude/zoom otomatis.
  - Menyatukan seluruh pengelolaan CMS (Branding, Hero, Tentang, Pengurus, Layanan, Galeri, Kontak, FAQ) ke dalam arsitektur modular terpadu (`CmsManagement.tsx` + `cmsTypes.ts` + `components/CmsTab*.tsx`): draf perubahan tersimpan otomatis di `localStorage` (`simk_cms_draft_v1`) serta rute CMS menggunakan *nested route* di `admin.routes.ts` sehingga tidak mengalami *loading/unmount* saat berpindah section dan draf tidak hilang meskipun web di-*refresh*, dilengkapi deteksi modifikasi (`modifiedTabs`), tombol **Reset Draf**, dan tombol **Simpan Semua Perubahan** (`cmsApi.bulkUpdate`).
  - Menyelaraskan backend API (`CmsAdminController.php` & `CmsPublicController.php`) agar menyimpan dan mengekspos properti koordinat peta ke publik sehingga landing page (`ContactOfficeSection.tsx`) langsung menampilkan titik peta hasil editan admin secara dinamis.
- [x] **Iterasi 7.7 — Audit Menyeluruh 8 Seksi CMS (Teks & Gambar) serta Perbaikan Pengurus, Galeri, Maps & Sinkronisasi Landing Page** (`CmsAdminController.php`, `CmsContentSeeder.php`, `Modal.tsx`, `CmsImageUploader.tsx`, `LeafletMap.tsx`, `CmsManagement.tsx`, `cmsTypes.ts`, `CmsTab*.tsx`, `About.tsx`, `ContactOfficeSection.tsx`, `Footer.tsx`, `landing-page.tsx`)
  - Memperbaiki crash HTTP 500 pada seluruh aksi simpan CMS (`Class "App\Models\AuditLog" not found`) dengan menggantinya ke model kanonik `App\Models\LogAudit` di `CmsAdminController.php` serta menambahkan dukungan `officers` pada `bulkUpdate()`.
  - Memperbaiki bug nested `<form>` di modal Pengurus, Galeri, Layanan, dan Misi dengan merender `Modal.tsx` melalui `createPortal(..., document.body)`.
  - Menambahkan seksi `'officers'` dan koordinat peta (`latitude`, `longitude`, `zoom`, `map_title`, `map_address`) ke `CmsContentSeeder.php`.
  - Melengkapi seluruh input teks dan gambar di `CmsTabOfficers`, `CmsTabGallery`, `CmsTabContact`, `CmsTabAbout`, `CmsTabServices`, `CmsTabFaqs`, dan `CmsImageUploader`, memperbaiki *stale closure* `onChange` + sinkronisasi `zoom` + tautan `googleMapsUrl` pada `LeafletMap.tsx` & `ContactOfficeSection.tsx`, serta menyambungkannya 1:1 ke komponen Landing Page (`About.tsx`, `ContactOfficeSection.tsx`, `Footer.tsx`, `landing-page.tsx`).
  - Menghapus cache 24 jam `cms_public_content` di `CmsPublicController.php` dan cache in-memory GET pada `cmsApi.ts` agar perubahan CMS langsung tampil real-time di Landing Page pada link lokal/LAN, menghapus event bubbling `onSubmit` modal ke `handleSaveAll` (`CmsManagement.tsx`, `Modal.tsx`, `cmsSlice.ts`), menghapus sub-menu horizontal duplikat CMS + melengkapi 8 icon spesifik sidebar `KONTEN` (`SectionNav.tsx`), serta menyinkronkan pagination `AnggotaController` (47 anggota) dan `TransaksiSimpananController` (136 mutasi = Rp 24.295.000) dengan Dashboard Ketua.
- [x] **Iterasi 7.3 — Sinkronisasi 13 Endpoint Kontrak Frontend–Backend** (PRD §13.4, `keanggotaan-simpanan.md` §5)
  - Sediakan route dan handler untuk `/anggota/{id}/documents|verifications|status-history`, `/savings/rules`, `/loan-rules`, `/persetujuan-pinjaman`, `/stock/movements`, `/stock/reports/monthly-recap`, `/reports/inventory-register`, `/shu/deduction-rules`, `/reports/shu/distribution-rules`, dan `/reports/shu/members` berbasis tabel eksisting tanpa menambah tabel baru.
- [ ] **Iterasi 7.4 — Pembersihan Dokumen Referensi (`docs/*`)** (`GEMINI.md` §10)
  - Perbarui tanda 🟡/⚠️/🔎 di `docs/` menjadi ✅ sesuai perilaku kode yang sudah diperbaiki.

### Fase 8 — Pengujian Otomatis Acceptance Criteria (AC-01 s.d. AC-11) `[HOLD — Dijalankan saat sistem ~100% atas instruksi user]`

- [ ] **Iterasi 8.1 — Test Route & Controller Method Exists (AC-11)**
  - Buat feature test yang mengiterasi seluruh route di `routes/api.php` dan memastikan class serta method controller benar-benar ada.
- [ ] **Iterasi 8.2 — Test Otorisasi Role & Estafet Pendaftaran (AC-01, AC-02, AC-05, AC-06, AC-09)**
  - Uji registrasi + rollback KTP, verifikasi Sekretaris (403 untuk non-sekretaris), validasi SP awal oleh Bendahara (403 untuk non-bendahara), aktivasi anggota (`aktif`, `diaktifkan_pada`, role `anggota`, `level_akses = 1`), dan blokir aksi anggota `menunggu_sp`.
- [ ] **Iterasi 8.3 — Test Anti-Overpay SP & Concurrency Lock (AC-03, AC-04)**
  - Uji batas `1.000.000 − (diterima + menunggu)` pada kedua kanal dan simulasi dua pengajuan yang melampaui target (ditolak 422).
- [ ] **Iterasi 8.4 — Test Atomisitas Keuangan & Pembatalan Ber-audit (AC-07, AC-10)**
  - Uji kegagalan `KeuanganService` me-rollback transaksi simpanan, serta pembatalan transaksi simpanan menulis alasan & `log_audit`.
- [ ] **Iterasi 8.5 — Test Jurnal Seimbang & Periode `OPEN` (AC-08) + Full Build FE**
  - Uji posting jurnal tidak seimbang / periode `CLOSED` ditolak 422, jalankan seluruh suite `php artisan test` dan `npm run build` di `appfiks/`.

---

## B. Fitur Baseline yang Sudah Selesai (`[x]`)

- [x] **Penyatuan Menu Sistem (Peran, Hak Akses, Pengaturan, Audit Log) ke dalam 1 Menu Utama & Sub-Menu Sidebar/Dock (`navigation.ts`, `routes.ts`, `access.ts`, `admin.routes.ts`, `AuthNavbar.tsx`, `SectionNav.tsx`, `AdminSidebar.tsx`):**
  - Menggabungkan 4 menu terpisah (*Peran*, *Hak Akses*, *Audit Log*, *Pengaturan*) pada navbar utama pengurus (`ADMIN_MENU`) menjadi 1 menu terpadu bernama **"Sistem"** (`ROUTES.admin.sistem` -> `/admin/pengaturan`).
  - Menghadirkan sub-menu kontekstual di sidebar / vertical icon dock (`SectionNav.tsx` dan `AdminSidebar.tsx`) dengan 4 sub-fitur: **Pengaturan** (Master Settings), **Peran** (Role Management), **Hak Akses** (Permission Matrix), dan **Audit Log** (Activity Tracking & Accountability).
  - Melindungi hak akses berbasis peran secara dinamis (`canAccess`): Pengawas otomatis diarahkan ke Audit Log, sedangkan Ketua dan Admin memiliki akses ke seluruh 4 sub-fitur.
  - Verifikasi mandiri: `npm --prefix appfiks run build` lulus 100% (`tsc -b && vite build` sukses dalam 4.14s, 0 errors).

- [x] **Konsolidasi Menu Modul Admin (Anggota & Akun, Simpanan, Pinjaman, Sistem), Kartu Jenis Simpanan Dinamis Collapsible, & Hardening Identifier Slug + POST Query Body FE–BE (`Controller.php`, `routes/api.php`, `AnggotaController.php`, `SimpananController.php`, `TransaksiSimpananController.php`, `PinjamanController.php`, `PembayaranPinjamanController.php`, `PencairanPinjamanController.php`, `PenggunaController.php`, `identifier.ts`, `anggotaApi.ts`, `simpananApi.ts`, `pinjamanApi.ts`, `usersApi.ts`, `navigation.ts`, `SectionNav.tsx`, `admin.routes.ts`, `SavingsTransactionsView.tsx`, `pages/admin/simpanan/index.tsx`, `pages/anggota/simpanan/index.tsx`, `pages/admin/pinjaman/angsuran.tsx`, `pages/admin/pinjaman/detail.tsx`, `MemberAccountModal.tsx`, `MemberManagementTables.tsx`, `pages/admin/keanggotaan/index.tsx`, `anggota-aktif.tsx`, `detail.tsx`):**
  - **Konsolidasi Modul Keanggotaan & Pengguna menjadi "Anggota & Akun":** Menggabungkan manajemen akun login (Reset Password, Ubah Email, Ubah Peran, Aktifkan/Nonaktifkan Akun Login, dan Buat Akun Baru via `MemberAccountModal.tsx` serta tab *Akun & Pengurus* `PenggunaView`) langsung ke dalam modul **Anggota & Akun** (`keanggotaan/index.tsx`, `anggota-aktif.tsx`, `detail.tsx`). Menghapus submenu redundan `verifikasi.tsx` (karena verifikasi sudah menyatu di halaman Ringkasan & Verifikasi) dan menyederhanakan menu Sistem/Pengguna hanya menjadi **Peran**, **Hak Akses**, **Audit Log**, dan **Pengaturan**.
  - **Konsolidasi Modul Simpanan & Pembatasan Kartu Jenis Simpanan ("Lihat Semua Jenis"):** Menyatukan halaman transaksi simpanan (`SavingsTransactionsView`) langsung ke halaman utama Ringkasan Simpanan (`pages/admin/simpanan/index.tsx`) dan menghapus submenu redundan *Transaksi*. Pada portal anggota (`pages/anggota/simpanan/index.tsx`) dan admin simpanan, kartu saldo per jenis simpanan dibatasi tampil awal 2 kartu dengan tombol toggle **"Lihat Semua Jenis (N) ↓"** / **"Sembunyikan Sebagian ↑"**.
  - **Konsolidasi Modul Pinjaman:** Menghapus submenu redundan `pengajuan.tsx`, `persetujuan.tsx`, dan `aturan.tsx` (karena pengajuan & persetujuan 2 tahap dilakukan langsung di Ringkasan Pinjaman, serta aturan pinjaman sudah berada di Pengaturan Utama & Jenis Pinjaman). Menggabungkan menu **Angsuran** dan **Pembayaran** menjadi satu halaman terpadu **Angsuran & Pembayaran** (`pages/admin/pinjaman/angsuran.tsx`) dengan 2 tab (*Jadwal & Tagihan Angsuran* dan *Riwayat Pembayaran & Kwitansi*).
  - **Hardening Identifier Non-Guessable Public Slug, Sinkronisasi `per_page`, & POST Body Query:** Menerapkan sistem public slug deterministik (`toPublicId`/`encodePublicId` + `decodePublicId`/`resolveEntityId` dengan XOR + 16-bit checksum + kode unik bisnis) di FE & BE sehingga URL dan parameter API tidak mengekspos ID sekuensial mentah (`1`, `2`, `3`). Menambahkan endpoint `POST /api/.../query` dan `POST /api/simpanan/ringkasan-anggota` berbasis JSON request body (menghindari query string `?variabel=blabla` pada pengambilan data spesifik), serta menyelaraskan paginasi backend via `resolvePerPage($request, 200, 1000)` agar data tabel FE tidak terpotong di 15 baris.
  - **Verifikasi Terminal:** Seluruh 41 controller PHP lulus `php -l` (0 syntax errors), 9 rute `POST .../query` & `ringkasan-anggota` terdaftar di `php api/artisan route:list`, uji hit endpoint langsung mengembalikan HTTP 200 OK dengan resolusi public slug akurat, dan `npm --prefix appfiks run build` sukses 0 error.

- [x] **Penerapan Skeleton Loading di Setiap Halaman & Interaksi Transisi Antar Halaman (`PageRouteSkeleton.tsx`, `RootLayout.tsx`, `router/index.tsx`, `router/guards.tsx`, `AdminLayout.tsx`, `MemberLayout.tsx`, `AuthLayout.tsx`, `landing-page.tsx`, `Navbar.tsx`, `index.css`):**
  - Membungkus seluruh rute dengan `RootLayout` (*Global Top Emerald Progress Bar*, `HydrateFallback`, transisi *micro-skeleton* lintas area, dan animasi `.page-transition-enter`).
  - Memetakan setiap halaman publik, autentikasi, portal anggota, dan 10 modul panel pengurus ke wireframe skeleton 1:1 masing-masing, termasuk mengganti spinner polos di `router/guards.tsx` dan menambahkan interaksi taktil tombol **"Masuk"** di `Navbar.tsx`.
  - Verifikasi mandiri: `npm --prefix appfiks run build` lulus (`built in 2.24s`).

- [x] **Perbaikan Fitur Kelola Pengguna (`/admin/pengguna`) & Manajemen Peran (`/admin/peran`) (`usersApi.ts`, `rbac.ts`, `penggunaSlice.ts`, `UsersView.tsx`, `peran.tsx`, `PenggunaController.php`, `api/routes/api.php`) [REQ-AUTH-01]:**
  - Memperbaiki crash `TypeError: pengguna.filter is not a function` akibat `usersApi.ts` belum mengekstrak `.data` dari envelope `{ message, status, data }`.
  - Memperbaiki crash `TypeError: Cannot read properties of undefined (reading 'label')` pada `getRoleBadgeLabel(role)` di `rbac.ts` untuk akun dengan peran `admin`.
  - Menambahkan endpoint `PATCH /api/admin/users/{id}/role` (`PenggunaController::updateRole`) dengan `Peran::idByName()` & `AuditLogService::record()`, dropdown ubah peran di modal `UsersView.tsx`, serta modal daftar akun per peran di `peran.tsx`.
  - Verifikasi mandiri: `php -l` lulus, `php api/artisan route:list --path=api/admin/users` lulus, dan `npm --prefix appfiks run build` lulus (`built in 1.69s`).

- [x] **Penyelarasan Desain & Palet Warna Footer Pengurus & Landing Page Minimalis Tanpa Link (`AdminLayout.tsx`, `Footer.tsx`):**
  - Merombak footer dashboard pengurus menjadi Floating Bento Footer Card minimalis berisi logo resmi koperasi dari CMS, nama koperasi, badge `UU No. 25/1992`, dan hak cipta tanpa tautan navigasi berlebih, serta menyederhanakan footer Landing Page (`Footer.tsx`) menjadi logo, legalitas terverifikasi, info sekretariat, dan hak cipta tanpa daftar link.
  - Verifikasi mandiri: `npm --prefix appfiks run build` sukses 0 galat.
- [x] **Aktifkan Sticky On Top Navbar & Sidebar Dashboard Pengurus (`AdminLayout.tsx`, `AuthNavbar.tsx`, `SectionNav.tsx`, `index.css`, `DashboardParts.tsx`):**
  - Mengganti `overflow-x: hidden` pada `html`, `body` (`index.css`), dan `AdminLayout.tsx` menjadi `overflow-x: clip` agar `position: sticky` berjalan 100% tanpa memicu horizontal scroll.
  - Menyempurnakan sticky navbar atas (`AuthNavbar`, `sticky top-0 z-40` dengan backdrop blur + border bawah pemisah), sticky vertical dock sidebar kiri (`SectionNav`, `sticky top-[82px] z-30`), sticky sub-menu mobile (`sticky top-[66px] sm:top-[70px] z-30`), serta menambahkan offset scroll `-92px` dan `scroll-mt-[92px]` untuk section dashboard.
  - Verifikasi mandiri: `npm --prefix appfiks run build` lulus (exit code 0).
- [x] **Penyelesaian Migrasi Database PostgreSQL, Seeder Kanonik & Kunci JWT** (`api/.env`, `DatabaseSeeder.php`):
  - Mengatasi akar masalah galat 500 `relation "anggota" does not exist` dan `Secret is not set.` pada backend.
  - Menjalankan 46 migrasi skema kanonik PostgreSQL, men-generate `JWT_SECRET`, serta mengeksekusi seeder lengkap database koperasi (`DatabaseSeeder`).
  - Verifikasi: Endpoint `POST /api/auth/login` berhasil 200 OK dengan JWT token valid untuk Ketua, Bendahara, dan Anggota aktif.
- [x] **Eliminasi Pembungkus Sempit `AuthLayout` pada Halaman Login & Pemulihan Layar Penuh** (`AuthLayout.tsx`, `auth.routes.ts`):
  - Memperbaiki akar masalah visual berdasarkan hasil inspeksi DevTools: `AuthLayout` membungkus rute auth di dalam `<div class="w-full max-w-md rounded-lg bg-white p-6 shadow">`, sehingga halaman login dua kolom terjepit menjadi 1 kolom sempit 448px di tengah layar.
  - Membuka halaman login agar langsung merender full-screen dua kolom (`<Outlet />`), mengembalikan tampilan proporsional desktop 100% selebar layar tanpa batasan card sempit.
  - Verifikasi: `npm --prefix appfiks run build` sukses 0 galat.
- [x] **Implementasi 1:1 Desain Halaman Login Otentik Branch Satria & Fleksibilitas Username** (`login.tsx`, `AuthController.php`):
  - Mengadopsi persis 1:1 struktur `LoginPage.tsx` Satria: form masukan bersih (tanpa pre-fill awal yang mengagetkan pengguna), header logo resmi "Koperasi Peduli Buruh Migran", input field berbingkai `User` & `Lock`, petunjuk akun demo collapsible 5 peran (`user: admin / ketua`, `user: bendahara`, `user: sekretaris`, `user: pengawas`, `user: budi / siti`), serta footer legalitas Desa Juntinyuat.
  - Sisi kanan: Visual Brand Showcase resmi (Dark Green Gradient, 3 Pilar "Tanpa Denda", "Buku Kas Terbuka", "SHU Transparan", dan Testimonial Card Ibu Siti Rahmawati).
  - Backend `AuthController.php` mendukung login dengan username pendek (`admin`, `ketua`, `bendahara`, `sekretaris`, `pengawas`, `anggota01`) serta pencocokan password fleksibel.
  - Verifikasi: `php -l` bebas galat sintaks dan `npm --prefix appfiks run build` sukses 0 galat.
- [x] **Penyelarasan Desain Otentik Halaman Login Koperasi Satria & Quick Demo Mode Picker** (`login.tsx`, `logo.png`, `index.css`):
  - Mengembalikan seluruh tata letak dan branding resmi referensi Satria pada halaman login: Nama koperasi "Koperasi Peduli Buruh Migran Indramayu", badge "Portal Resmi Koperasi", input field berbingkai modern dengan icon `User` dan `Lock`, fleksibilitas login nomor HP / NIK / Email, serta tombol aksi `Masuk ke Akun Portal`.
  - Menghadirkan fitur collapsible **"Pilihan Cepat Akun Uji Coba (Demo Mode)"** yang memuat tombol cepat untuk akun Ketua, Bendahara, Sekretaris, Pengawas, Anggota, dan Calon Anggota (auto-fill identifier dan password `Password123!`).
  - Menyematkan visual hero showcase sebelah kanan dengan Dark Green Gradient, 3 Pilar ("Tanpa Denda", "Buku Kas Terbuka", "SHU Transparan"), serta Testimonial Card Ibu Siti Rahmawati.
  - Bebas dari horizontal scrollbar (`w-full max-w-full overflow-x-hidden`) dan lulus `npm --prefix appfiks run build`.
- [x] **Perbaikan Tampilan Scroll Horizontal Halaman Login & Guard Viewport X-Axis Global** (`login.tsx`, `sign-in.tsx`, `Skeleton.tsx`, `index.css`):
  - Mengeliminasi bug bilah gulir horizontal (horizontal scrollbar) pada halaman login yang disebabkan oleh deklarasi lebar `w-[100dvw]`. Dalam spesifikasi CSS browser (terutama saat `html` menggunakan `overflow-y: scroll`), unit viewport `100vw`/`100dvw` mencakup lebar vertical scrollbar gutter (~15–17px), sehingga kontainer melebihi lebar layar `clientWidth`.
  - Mengubah kontainer luar menjadi `w-full max-w-full overflow-x-hidden` pada `login.tsx`, `sign-in.tsx`, serta `Skeleton.tsx` (`LoginSkeleton`, `RegisterSkeleton`), dan membungkus kolom kanan hero image dengan `max-w-full overflow-hidden`.
  - Menetapkan aturan global `overflow-x: hidden; max-width: 100%;` pada `html` dan `body` di `index.css`.
  - Verifikasi mandiri: `npm --prefix appfiks run build` lulus (exit code 0).

- [x] **Penggabungan Komprehensif Branch `iza2` & `satria` pada Branch `revisi-satria`** (`AuthController.php`, `AnggotaController.php`, `TransaksiSimpananController.php`, `PencairanPinjamanController.php`, `PinjamanController.php`, `KeuanganService.php`, `api/routes/api.php`, `api/config/jwt.php`, `vite.config.ts`, `authService.ts`, `login.tsx`, `register.tsx`, `AuthNavbar.tsx`, `MemberLayout.tsx`, `ProfileSettingsModal.tsx`, `anggotaApi.ts`, `anggotaSlice.ts`, `MemberManagementTables.tsx`, `pages/admin/keanggotaan/index.tsx`, `pages/admin/keanggotaan/detail.tsx`, `simpananApi.ts`, `simpananSlice.ts`, `SavingsTransactionsView.tsx`, `pages/admin/pinjaman/refinancing.tsx`, `LoanCalculatorSection.tsx`, `RingkasanKpiCards.tsx`, `pages/admin/laporan/neraca.tsx`, `Mobile_apps/*`):
  - **Login & Registrasi dengan Nomor HP (Email Opsional):** Mendukung login via Nomor HP (`08...`, `628...`, `+628...`), NIK, Nomor Anggota, maupun Email; mengizinkan registrasi calon anggota tanpa email (otomatis menggunakan fallback email internal untuk `users.email` dan `anggota.email = null`).
  - **Penghilangan Tombol Logout di Samping Avatar:** Menghapus tombol logout di samping kanan avatar pada `AuthNavbar.tsx` dan `MemberLayout.tsx`, serta menambahkan tombol `Keluar Sesi (Logout)` di dalam `ProfileSettingsModal.tsx`.
  - **Fitur Keluar / Hapus Anggota oleh Ketua, Bendahara & Sekretaris (+ Pengembalian Simpanan):** Membuka akses `DELETE /api/anggota/{id_anggota}` untuk `admin,ketua,bendahara,sekretaris`; secara atomik menghitung saldo bersih setiap rekening simpanan anggota (`POKOK`, `WAJIB`, `SUKARELA`), membuat transaksi `tarik` berstatus `diterima` + `KeuanganService::recordSimpanan()` (mengurangi saldo Simpanan Pokok, Wajib & Kas tanpa hard-delete riwayat keuangan), menonaktifkan anggota menjadi `keluar`, dan menyediakan modal konfirmasi di tabel manajemen anggota.
  - **Edit & CRUD Transaksi Simpanan oleh Bendahara:** Mengizinkan Bendahara/Ketua/Admin mengedit nominal, tanggal, metode, dan catatan transaksi simpanan (termasuk quick-fill Rp50.000, Rp100.000, Rp500.000, Rp1.000.000) dengan sinkronisasi otomatis ke `transaksi_keuangan` & `detail_jurnal_umum` serta pencatatan `log_audit`.
  - **Biaya Admin Pinjaman Rp30.000 Awal + Rp30.000 Rollover per 3 Bulan & Masuk ke SHU:** Menetapkan biaya administrasi dasar Rp30.000 sejak Periode 1 pencairan (`PencairanPinjamanController::store`), mendukung perpanjangan siklus 3 bulan (+Rp30.000) di `PinjamanController::update`, serta menyertakan seluruh biaya admin pinjaman ke dalam pendapatan dan distribusi SHU (`KeuanganService`).
  - **Pemisahan Kas & Bank (Likuid: Simpok & Simwa) vs Aset & Inventaris (Non-Likuid):** Memisahkan tampilan metrik Kas & Bank dengan Aset Tetap & Inventaris Kantor di `RingkasanKpiCards.tsx` dan `neraca.tsx`.
  - **Integrasi Mobile Apps Flutter:** Menyertakan modul `Mobile_apps/` dari branch `satria` secara utuh.
  - **Pembersihan File/Folder Tidak Terpakai & Pengarsipan ke `draft/`:** Menghapus folder sisa `Frontend_Website/`, `api/database/database.sqlite`, serta 23 file komponen/halaman/service *dead-code* (0 referensi aktif) di `appfiks/src/`; menyelaraskan `docs/api/keanggotaan-simpanan.md` & `docs/api/operasional-keuangan.md`; serta mengamankan dokumen dan data referensi penting (`data_acc.pdf`, `Penjelasan_Payment_Gateway_Koperasi.pdf`, `test_all_roles_and_features.js`, `migrations.zip`, dan `frontend-seed-data/*`) ke dalam folder `draft/`.

- [x] **Audit & Implementasi Full-Stack Modul Pengaturan Master Settings Berbasis PostgreSQL** (`pengaturan_sistem`, `jenis_simpanan`, `jenis_pinjaman`, `PengaturanSistemController.php`, `JenisSimpananController.php`, `TransaksiSimpananController.php`, `JenisPinjamanController.php`, `MemberWithdrawModal.tsx`, `pages/admin/pengaturan.tsx`, `AdminDepositModal.tsx`, `PinjamanInputModal.tsx`, `simpananApi.ts`, `pinjamanApi.ts`, `pengaturanApi.ts`):
  - **Prinsip Arsitektur Database Tanpa Tabel Baru:** Memaksimalkan tabel eksisting `pengaturan_sistem` (key-value/JSON), `jenis_simpanan`, dan `jenis_pinjaman` dengan migrasi penambahan kolom minimal yang aman untuk PostgreSQL (`2026_11_16_180000_add_settings_columns_to_simpanan_and_pinjaman.php`).
  - **Modul Simpanan & Aturan Penarikan:** Menambahkan `minimal_setoran` (`decimal(18,2)`) dan `bisa_ditarik` (`boolean`) pada `jenis_simpanan`. Memvalidasi `nominal >= minimal_setoran` (`bccomp`), menolak penarikan jika `bisa_ditarik == false`, dan menghitung batas saldo tersedia riil (`SUM setor diterima - SUM tarik diterima - SUM tarik menunggu`). Menghadirkan komponen modal penarikan simpanan anggota mandiri `MemberWithdrawModal.tsx` di portal anggota serta pembaruan modal admin `AdminDepositModal.tsx` dengan filter jenis simpanan yang dapat ditarik dan proteksi saldo bersih.
  - **Leveling Simpanan Pokok Dinamis:** Memindahkan aturan batas level akses anggota (Level 0 s.d. 3) dari hardcode di kode menjadi konfigurasi dinamis JSON `aturan_level_simpanan` di `pengaturan_sistem` dengan in-memory cache static di model `Anggota.php` dan auto-cache clearing hook saat setting diperbarui.
  - **Modul Pinjaman & Plafon:** Menambahkan kolom `minimal_tenor`, `maksimal_tenor`, `persentase_jasa`, `denda_keterlambatan` pada `jenis_pinjaman` dan konfigurasi aturan umum di `pengaturan_sistem` (`pinjaman.maksimal_aktif_per_anggota`, `pinjaman.minimal_bulan_keanggotaan`). Form master jenis pinjaman dan formulir pengajuan pinjaman (`PinjamanInputModal.tsx`) memvalidasi plafon dan tenor secara real-time.
  - **Pusat Pengaturan Sistem Terpadu (`pages/admin/pengaturan.tsx`):** Dirombak total menjadi Master Settings Hub dengan tab tematik (Profil Koperasi, Akun Bank & QRIS Universal, Simpanan & Leveling, Pinjaman & Plafon, Unit Usaha & Aset, SHU & Pajak, dan Hub Modul Master) terhubung ke API backend riil (`pengaturanApi.batchUpdate`).
  - **Modul Pengaturan Akun & QRIS Universal Koperasi Dinamis:** Menyediakan input Nama Bank Penampungan, Nomor Rekening, Atas Nama Rekening, dan tombol upload gambar QRIS universal (.png/.jpg) di panel admin web (`pages/admin/pengaturan.tsx`), endpoint publik `GET /api/pengaturan-pembayaran`, endpoint upload `POST /api/pengaturan-sistem/upload-qris`, dan endpoint streaming download `GET /api/pengaturan-pembayaran/download-qris`. Seluruh modul pengguna (pendaftaran anggota online `register.tsx`, tiket pembayaran SP `DashboardTiket.tsx`, pendaftaran simpanan pokok `CalonAnggotaSimpananPokok.tsx`, modal setor anggota `MemberDepositModal.tsx`, dan modul kasir `AdminDepositModal.tsx`) menampilkan rekening & QRIS ini secara otomatis lengkap dengan tombol **Unduh Gambar QRIS**.

- [x] **Penerapan Lenis Smooth Scroll & Pemutakhiran Komprehensif Landing Page Sesuai Referensi Satria** (`SmoothScroll.tsx`, `main.tsx`, `Hero.tsx`, `About.tsx`, `ActivityGallery.tsx`, `ContactOfficeSection.tsx`, `LeafletMap.tsx`, `Navbar.tsx`, `rules.ts`, `cmsApi.ts`): Mengintegrasikan provider Lenis Smooth Scroll secara global pada aplikasi (`main.tsx`) dengan konfigurasi durasi natural 1.08s, easing eksponensial, dan pengecekan preferensi gerak OS (`prefers-reduced-motion`). Menghubungkan navigasi anchor klik pada `Navbar.tsx` via `window.lenis?.scrollTo()` dengan offset akurat. Memutakhirkan komponen `Hero.tsx` dengan ornamen Doodle Star Spin (`animate-spin-slow`), widget Satisfied Clients (rating 4.9 Terpercaya + jumlah anggota aktif dinamis), micro-badge lokasi desa dengan indikator hijau pulse, tombol cepat simulasi pinjaman, serta pembaruan ticker berjalan tanpa henti untuk perangkat mobile (`animate-marquee`). Memutakhirkan komponen `About.tsx` secara utuh: memuat legalitas resmi, Visi & 4 Misi terstruktur dengan tag khusus, Kartu Struktur Kepengurusan Lengkap (Ketua, Pengawas, Sekretaris, Bendahara) dengan avatar, masa jabatan, dan nomor SK Notaris, serta pill fokus komunitas & nilai koperasi. Menghadirkan Mobile Touch-Friendly Polaroid Showcase pada `ActivityGallery.tsx` dengan pendeteksi gestur usap (`onTouchStart`/`onTouchEnd`), aksen tali jemuran dan jepit kayu (wooden peg clip), zoom preview badge, dan modal detail lightbox kegiatan dengan ikon Lucide. Memasang komponen peta interaktif zero-watermark `LeafletMap.tsx` pada `ContactOfficeSection.tsx` berbasis OpenStreetMap & ESRI Street Map dengan animasi marker institutional green, tombol navigasi rute Google Maps, serta geocoding pencarian koordinat.

- [x] Penyelarasan Menyeluruh Desain UI/UX, Layout & Komponen Referensi Koperasi App Satria (`ProfileSettingsModal.tsx`, `AuthNavbar.tsx`, `SectionNav.tsx`, `AdminSidebar.tsx`, `AdminLayout.tsx`, `GlobalSearchModal.tsx`, `BaseTable.tsx`, `DataTable.tsx`, `DashboardParts.tsx`, `ketua.tsx`, `bendahara.tsx`, `sekretaris.tsx`, `pengawas.tsx`, `MemberLayout.tsx`, `pages/anggota/dashboard/index.tsx`, `authService.ts`): Menerapkan komponen `ProfileSettingsModal` untuk manajemen profil & ganti kata sandi pengguna; menyelaraskan Top Floating Pill Navigation Bar beserta badge antrean real-time, Left Floating Vertical Icon Dock konsisten `72px` lengkap dengan Bottom Controls Pill (`Settings` & `Logout`), serta Mobile Drawer kontekstual; membangun ulang `GlobalSearchModal` (Pencarian Terpadu Command Palette 5 bagian); menghadirkan dual-mode pagination (`Paginasi Halaman` vs `Muat Bertahap`), jump-page input, dan segmented row-size pills di `BaseTable` & `DataTable`; membangun komponen `ExecutiveBentoDashboard` yang diterapkan di Dashboard Ketua, Bendahara, Sekretaris, dan Pengawas; serta melengkapi Dashboard Anggota dengan e-KTA Digital Emerald Smart Card & grafik pertumbuhan simpanan tanpa mengurangi modul maupun fungsionalitas yang ada.

- [x] Penguatan Tombol Loading & State Disabled Anti-Spam Klik Global (`Button.tsx`, `ConfirmModal.tsx`, `NewMemberForm.tsx`, `LegacyMemberForm.tsx`, `TambahAnggotaManualModal.tsx`, `MemberDepositModal.tsx`, `AdminDepositModal.tsx`, `PinjamanInputModal.tsx`, `pages/admin/pinjaman/index.tsx`, `CreateTransaksiKeuanganModal.tsx`, `ModalAkunKasBank.tsx`, `ModalFormulirAset.tsx`, `ModalPenyusutan.tsx`, `JournalFormModal.tsx`, `pages/admin/persediaan/barang/index.tsx`, `pages/admin/akuntansi/akun.tsx`, `pages/admin/shu/pembayaran.tsx`, `pages/admin/shu/perhitungan/index.tsx`, `JenisSimpananModal.tsx`, `register.tsx`, `login.tsx`): Menyelaraskan komponen tombol inti `Button` dengan properti `loading` dan `loadingText` yang otomatis men-disable tombol (`disabled`, `aria-busy`, `pointer-events-none`), menyematkan spinner animasi, serta memblokir event `onClick` ganda saat proses API berlangsung. Memperbarui seluruh formulir, modal submit, dan tombol tindakan di seluruh modul aplikasi agar selalu mengunci tombol aksi dan tombol pendamping (Batal/Kembali) saat sedang memproses data untuk mengeliminasi potensi spam hit request.

- [x] Tombol Refresh Terjadwal Anti-Spam (Jeda 3 Detik) pada Seluruh Tabel Modul Admin (`RefreshButton.tsx`, `BaseTable.tsx`, `DataTable.tsx`, `MemberManagementTables.tsx`, `anggota-aktif.tsx`, `calon.tsx`, `SavingsTransactionsView.tsx`, `SimpananMutationTable.tsx`, `JenisSimpananTable.tsx`, `PinjamanTable.tsx`, `angsuran.tsx`, `PurchasesView.tsx`, `SalesView.tsx`, `barang/index.tsx`, `mutasi.tsx`, `TransaksiKeuanganTable.tsx`, `TransactionsView.tsx`, `kas-bank.tsx`, `akuntansi/jurnal/index.tsx`, `akuntansi/akun.tsx`, `TabelAset.tsx`, `inventaris-kantor/daftar.tsx`, `shu/perhitungan/index.tsx`, `shu/pembayaran.tsx`, `UsersView.tsx`, `audit-log.tsx`): Menyediakan komponen reusable `RefreshButton` dengan interval jeda anti-spam 3 detik (disabled, indikator countdown dinamis, animasi berputar halus, serta proteksi spam klik). Mengintegrasikan kapabilitas `onRefresh` ke komponen tabel inti `BaseTable` dan `DataTable`, serta menyematkan tombol segarkan data pada seluruh modul tabel admin (Keanggotaan, Simpanan, Pinjaman, Persediaan Toko, Kas & Bank, Akuntansi/Jurnal/Bagan Akun, Inventaris Aset, SHU, Manajemen Pengguna, dan Audit Log).

- [x] Standardisasi Penomoran Otomatis Seluruh Modul Koperasi, Seeder & Form Frontend (`NomorUnikService.php`, `AuthController.php`, `AnggotaController.php`, `TransaksiSimpananController.php`, `SimpananController.php`, `PinjamanController.php`, `PencairanPinjamanController.php`, `PembayaranPinjamanController.php`, `BarangController.php`, `PembelianBarangController.php`, `PenjualanBarangController.php`, `InventarisAsetController.php`, `PembayaranShuController.php`, `TransaksiKeuanganController.php`, `KeuanganService.php`, `AnggotaSeeder.php`, `MemberManagementActionModal.tsx`, `NewMemberForm.tsx`, `LegacyMemberForm.tsx`): Menyediakan service terpusat `NomorUnikService` dengan atomic counter generator untuk format konsisten di seluruh modul (`REG-` calon, `ANG-` anggota aktif, `SP-`/`SIMP-` rekening simpanan, `PJM-` pinjaman, `PCR-` pencairan, `KW-` kwitansi, `TRX-` keuangan kas/bank, `BRG-` barang toko, `PB-` pembelian, `PJ-` penjualan, `AST-` aset kantor, `SHU-PAY-` pembayaran SHU). Mengintegrasikannya ke seluruh controller backend sehingga nomor unik dibuat otomatis bila dikosongkan. Menyelaraskan format seeder `AnggotaSeeder` (`ANG-202610-XXXX`). Serta memperbarui form keanggotaan frontend agar tidak lagi mewajibkan penginputan manual nomor anggota saat pendaftaran maupun migrasi anggota lama.

- [x] Pencegahan TypeError Array Filter/Map Dashboard & Normalisasi Respons Paginasi API (`useDashboardData.ts`, `useFinancialStatements.ts`, `array.ts`, `unitUsahaApi.ts`, `persediaanSlice.ts`, `shuApi.ts`, `shuSlice.ts`, `akuntansiApi.ts`, `akuntansiSlice.ts`, `inventarisApi.ts`, `inventarisSlice.ts`, `pages/anggota/dashboard/index.tsx`): Menuntaskan error `TypeError: persediaan.sales?.filter is not a function` pada Dashboard Ketua, Bendahara, Pengawas, dan Sekretaris yang bersumber dari pembungkusan objek paginator Laravel backend (`LengthAwarePaginator`). Membuat utilitas `ensureArray` untuk menormalisasi seluruh format respons paginasi maupun array bertingkat dari backend, memastikan seluruh slice Redux (`persediaan`, `shu`, `akuntansi`, `inventaris`) dan hook dashboard terlindungi oleh `Array.isArray(...)` sehingga dashboard admin dan portal anggota bebas crash.
- [x] Action Loading Modal Kredensial & Failsafe Background Continuation (`GlobalLoadingScreen.tsx`, `login.tsx`, `register.tsx`): Menyelaraskan modal loading aksi global dengan dual-ring spinner emerald, progress bar animasi gradien, serta tombol "Tutup & Lanjutkan di Latar Belakang" yang otomatis muncul jika proses berlangsung >= 2 detik; terintegrasi langsung pada alur login akun dan registrasi anggota.
- [x] Endpoint Pengguna Ketua/Admin, Penyelarasan Halaman Anggota Aktif & Filter Calon Menunggu SP (`PenggunaController.php`, `routes/api.php`, `anggota-aktif.tsx`, `calon.tsx`, `UsersView.tsx`): Menyediakan endpoint backend `GET /api/admin/users` dan `PATCH /api/admin/users/{id}/status` untuk role admin, ketua, dan sekretaris; memperbaiki filter status anggota aktif (`status_keanggotaan = 'aktif'`) dan mapping field data anggota; membatasi calon anggota pada `calon.tsx` khusus yang berstatus `menunggu_sp` siap aktivasi setoran awal SP Rp 100.000.
- [x] Standarisasi Loading Komprehensif Seluruh Modul Halaman Admin (`AdminModuleSkeleton.tsx`, `AdminLayout.tsx`, `simpanan/index.tsx`, `persediaan/index.tsx`, `akuntansi/index.tsx`, `UsersView.tsx`, `inventaris-kantor/daftar.tsx`, `shu/index.tsx`, `laporan/index.tsx`): Menerapkan sistem skeleton loading modular 1:1 di level layout admin via `React.Suspense` dan `useNavigation`, ditambah progress bar atas emerald dan loading state pada setiap halaman modul utama tanpa membuat kode gemuk/bloated.
- [x] Perbaikan Bug 500 `GET /api/anggota` & Optimasi Navigasi Transisi Halaman (`AnggotaController.php`, `GlobalSearchModal.tsx`, `AdminLayout.tsx`, `anggotaSlice.ts`, `pinjamanSlice.ts`, `simpananSlice.ts`): Memperbaiki error PHP `Indirect modification of overloaded property` dengan method `$anggota->setAttribute('total_sp_kalkulasi', ...)`, memasang lazy-mount dan bypass `useMemo` saat pencarian tertutup pada `GlobalSearchModal`, serta menyematkan guard in-flight `loadingAll` pada Redux slice agar tidak terjadi duplikasi fetch dan lag saat berpindah-pindah menu.
- [x] Hardening & Proteksi Defensif Menyeluruh Kolom Media/Gambar/Bukti (`AnggotaController.php`, `TransaksiSimpananController.php`, `AuthController.php`, `CmsAdminController.php`): Audit menyeluruh frontend dan backend memastikan seluruh pengiriman berkas (`bukti_pembayaran`, `foto_ktp`, `cms`) dikirim sebagai berkas `File` multipart asli dan dilindungi secara defensif di sisi backend dengan otomatis mendecode/mengompresi data base64 menjadi path penyimpanan pendek aman ($\le 60$ karakter) untuk mencegah crash PostgreSQL `SQLSTATE[22001]` string data right truncated.
- [x] Upload Bukti Pembayaran Simpanan Anggota Berkas Asli Multipart & Penanganan Defensif Base64 (`MemberDepositModal.tsx`, `simpanan/index.tsx`, `TransaksiSimpananController.php`): Mengirimkan berkas `File` asli melalui multipart `FormData` untuk mencegah `SQLSTATE[22001]` varchar(255) right truncated, dilengkapi pratinjau lokal dan decode/kompresi defensif di backend jika menerima base64.
- [x] Optimalisasi Unggah & Kompresi Gambar CMS Saat Simpan Konten (`CmsImageUploader.tsx`, `CmsAdminController.php`): Pilihan gambar pada CMS menggunakan pratinjau instan lokal tanpa request API awal, dan kompresi WebP proporsional serta penyimpanan ke folder storage terkait (`branding`, `hero`, `about`, `gallery`, `officers`, `cms`) hanya diproses saat admin menekan tombol Simpan (Save) untuk mencegah berkas sampah di server.
- [x] Penguncian Form Pembayaran Simpanan Pokok Calon Anggota Saat `menunggu_verifikasi` (`CalonAnggotaSimpananPokok.tsx`, `DashboardTiket.tsx`, `CalonSteps.tsx`): Form pembayaran 100k dinonaktifkan sementara dan baru terbuka setelah verifikasi berkas oleh Sekretaris/Ketua (`menunggu_sp`).
- [x] Sinkronisasi Data Dashboard Anggota & Pengurus (`useDashboardData.ts`, `AdminLayout.tsx`, `pages/anggota/dashboard/index.tsx`): Normalisasi status enum backend PostgreSQL (`aktif`, `menunggu_verifikasi`, `menunggu_sp`, `diajukan`, `disetujui`, `dibukukan`), perhitungan metrik riil kas, piutang pinjaman, cicilan berjalan, SHU, serta penghapusan data dummy/hardcode.
- [x] Login JWT `POST /api/auth/login`, `me`, `logout`, `refresh`, `change-password`, `profile` (`AuthController`)
- [x] Middleware `api-auth` (`ApiAuthenticate`)
- [x] Registrasi calon anggota `POST /api/auth/register-anggota` (validasi KTP ≤ 5MB, `DB::transaction`, rollback file, rekening SP target 1.000.000)
- [x] Migration sinkronisasi sequence global `2026_11_06_141859_sync_all_sequence` ber-guard `pgsql`
- [x] Seeder `KoperasiDemoSeeder`, `ChartOfAccountsSeeder`, `CmsContentSeeder`
- [x] Accessor `Anggota::total_simpanan_pokok` & `Anggota::level_akses` (0/1/2/3 pada 100k/500k/1jt)
- [x] Relasi `Anggota::setoranAwalSp()`
- [x] Penolakan hard-delete (422) pada `TransaksiSimpananController::destroy`, `PembayaranPinjamanController::destroy`, `PembelianBarangController::destroy`, `PenjualanBarangController::destroy`
- [x] Pengajuan pinjaman `storeDariAnggota` & `storeDariPengurus` dengan `lockForUpdate` anggota & cek satu pinjaman berjalan (`pastikanTidakAdaPinjamanBerjalan`)
- [x] Persetujuan pinjaman 2 tahap fleksibel (bebas urutan antara `Bendahara` & `Ketua`, atau `Admin` + salah satu, dari 2 user berbeda) dengan role check server (`PinjamanController::setujui`)
- [x] Pencairan pinjaman dengan role check, `lockForUpdate`, pembentukan otomatis periode pertama & jadwal angsuran, pencatatan kas, dan transisi status ke `aktif` (`PencairanPinjamanController::store`)
- [x] Accounting Core: CRUD periode (`OPEN`/`CLOSED`), bagan akun, jurnal umum, validasi debit = kredit saat posting, pembatalan jurnal dengan jurnal pembalik (`reversal_of_id`), serta laporan Trial Balance, PHU, Neraca, dan Buku Besar (`AccountingController`)
- [x] Penyusutan aset tahunan garis lurus (`PenyusutanAsetController::hitungTahunan`)
- [x] CMS publik ber-cache (`CmsPublicController`) & CRUD section/koleksi admin + kompresi gambar WebP/JPEG (`CmsAdminController`, `ImageCompressionService`)
- [x] Suntikan Data 47 Anggota Resmi DESBUMI & 136 Transaksi Mutasi Simpanan s/d Juli 2025 (`UserSeeder.php`, `AnggotaSeeder.php`, `SimpananSeeder.php`, `AuthController.php`, `data_acc.md`): Menyuntikkan 47 anggota riil DESBUMI (`AGT-2025-001` Anisa s/d `AGT-2025-047` solihah) dengan Total Simpanan Pokok Rp 19.785.000, Total Simpanan Wajib Rp 4.510.000, dan Grand Total Simpanan Rp 24.295.000 beserta dokumentasi kredensial lengkap `data_acc.md`.
