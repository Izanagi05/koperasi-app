# Data Akun Pengguna & Anggota Koperasi Konsumen Desa Peduli Buruh Migran Indramayu

Dokumen ini berisi daftar lengkap akun resmi hasil suntikan data pembukuan keuangan simpanan anggota DESBUMI (48 anggota s.d. September 2025) beserta struktur & akun pengurus resmi yang tertanam di seeder database.

---

## 1. Kredensial Pengurus Resmi & Akun Sistem (Seeder Default)

> **Catatan Login Pengurus:**
> - **Password Default Seluruh 5 Pengurus Resmi:** `password123`
> - **Login Shortcut / Alias (`AuthController::login`):** Dapat masuk menggunakan email lengkap, username akun pengurus, maupun alias peran (`ketua`, `sekretaris`/`nuriliawati`, `bendahara`/`wiwin`, `pengawas`/`laely`, `pengawas2`/`winda`).

| Jabatan / Peran (`peran.nama`) | Nama Pengguna | Username Login | Alias Peran | Email | Password Default | ID User | Status Akses |
|---|---|---|---|---|---|---:|---|
| **Ketua** (`ketua`) | Ashen Kuraesin | `ashen_kuraesin` | `ketua` | `ashen_kuraesin@koperasi.id` | `password123` | `8` | Persetujuan Eksekutif & Pengurus |
| **Sekretaris** (`sekretaris`) | Nurliawati | `nurliawati` | `sekretaris`, `nuriliawati` | `nurliawati@koperasi.id` | `password123` | `27` | Verifikasi Pendaftaran & Keanggotaan |
| **Bendahara** (`bendahara`) | Wiwin C | `wiwin_c` | `bendahara`, `wiwin` | `wiwin_c@koperasi.id` | `password123` | `16` | Verifikasi Setoran Simpanan & Kas |
| **Pengawas Koperasi** (`pengawas`) | Laely Khiyaroh | `laely_khiyaroh` | `pengawas`, `laely` | `laely_khiyaroh@koperasi.id` | `password123` | `40` | Audit Trail & Pengawasan Koperasi |
| **Pengawas Koperasi** (`pengawas`) | Winda Meylani | `winda_meylani` | `pengawas2`, `winda` | `winda_meylani@koperasi.id` | `password123` | `39` | Audit Trail & Pengawasan Koperasi |
| **Administrator IT** (`admin`) | Administrator Koperasi | `admin` | - | `admin@koperasi.id` | `admin123` | `1` | Konfigurasi CMS & Sistem |
| **Super Admin** (`admin`) | Super Administrator Koperasi | `superadmin` | - | `superadmin@koperasi.id` | `admin123` | `6` | Superuser Root |

---

## 2. Daftar 48 Akun Anggota Resmi DESBUMI (Buku Keuangan Jan–Sep 2025)

> **Catatan Kredensial Anggota:**
> - **Password Default Anggota Biasa:** `default123` (khusus 5 akun pengurus di atas menggunakan `password123`).
> - Dapat login menggunakan **Username**, **Email**, atau **Nomor Anggota** (`AGT-2025-001` s/d `AGT-2025-048`).

| No | No. Anggota | Nama Anggota | Username Login | Email | Desa / Unit (DESBUMI) | Peran Sistem | Status | Simp. Pokok | Simp. Wajib | Total Simpanan | Level & Catatan |
|:---:|:---:|---|---|---|---|---|---|---:|---:|---:|---|
| 1 | `AGT-2025-001` | Anisa | `anisa` | `anisa@koperasi.id` | Juntiweden | `anggota` | `aktif` | Rp 400.000 | Rp 205.000 | Rp 605.000 | Level 1 (<500rb Pokok) |
| 2 | `AGT-2025-002` | Ashen Kuraesin | `ashen_kuraesin` | `ashen_kuraesin@koperasi.id` | Juntiweden | `ketua` | `aktif` | Rp 1.000.000 | Rp 225.000 | Rp 1.225.000 | **Level 3 · Ketua Koperasi** |
| 3 | `AGT-2025-003` | Eha | `eha` | `eha@koperasi.id` | Juntiweden | `anggota` | `aktif` | Rp 1.000.000 | Rp 175.000 | Rp 1.175.000 | **Level 3 (Aktif)** |
| 4 | `AGT-2025-004` | Eko Maryono | `eko_maryono` | `eko_maryono@koperasi.id` | Juntiweden | `anggota` | `aktif` | Rp 400.000 | Rp 175.000 | Rp 575.000 | Level 1 (<500rb Pokok) |
| 5 | `AGT-2025-005` | Indrawati | `indrawati` | `indrawati@koperasi.id` | Juntiweden | `anggota` | `aktif` | Rp 550.000 | Rp 235.000 | Rp 785.000 | **Level 2 (Aktif)** |
| 6 | `AGT-2025-006` | Sulastirih | `sulastirih` | `sulastirih@koperasi.id` | Juntiweden | `anggota` | `aktif` | Rp 500.000 | Rp 220.000 | Rp 720.000 | **Level 2 (Aktif)** |
| 7 | `AGT-2025-007` | Jumroh | `jumroh` | `jumroh@koperasi.id` | Juntiweden | `anggota` | `aktif` | Rp 1.000.000 | Rp 175.000 | Rp 1.175.000 | **Level 3 (Aktif)** |
| 8 | `AGT-2025-008` | Kusnaeti | `kusnaeti` | `kusnaeti@koperasi.id` | Juntiweden | `anggota` | `aktif` | Rp 800.000 | Rp 145.000 | Rp 945.000 | **Level 2 (Aktif)** |
| 9 | `AGT-2025-009` | Nurirawati | `nurirawati` | `nurirawati@koperasi.id` | Juntiweden | `anggota` | `aktif` | Rp 1.000.000 | Rp 235.000 | Rp 1.235.000 | **Level 3 (Aktif)** |
| 10 | `AGT-2025-010` | Wiwin C | `wiwin_c` | `wiwin_c@koperasi.id` | Juntiweden | `bendahara` | `aktif` | Rp 1.000.000 | Rp 225.000 | Rp 1.225.000 | **Level 3 · Bendahara** |
| 11 | `AGT-2025-011` | Astuti | `astuti` | `astuti@koperasi.id` | Juntiweden | `anggota` | `aktif` | Rp 550.000 | Rp 50.000 | Rp 600.000 | **Level 2 (Aktif)** |
| 12 | `AGT-2025-012` | Kuwu Sri | `kuwu_sri` | `kuwu_sri@koperasi.id` | Juntiweden | `anggota` | `aktif` | Rp 300.000 | Rp 45.000 | Rp 345.000 | Level 1 (<500rb Pokok) |
| 13 | `AGT-2025-013` | Caswati | `caswati` | `caswati@koperasi.id` | Juntinyuat | `anggota` | `aktif` | Rp 1.040.000 | Rp 175.000 | Rp 1.215.000 | **Level 3 (Aktif)** |
| 14 | `AGT-2025-014` | Nuraeni | `nuraeni` | `nuraeni@koperasi.id` | Juntinyuat | `anggota` | `aktif` | Rp 500.000 | Rp 175.000 | Rp 675.000 | **Level 2 (Aktif)** |
| 15 | `AGT-2025-015` | Rusnati | `rusnati` | `rusnati@koperasi.id` | Juntinyuat | `anggota` | `aktif` | Rp 750.000 | Rp 175.000 | Rp 925.000 | **Level 2 (Aktif)** |
| 16 | `AGT-2025-016` | Raniti | `raniti` | `raniti@koperasi.id` | Juntinyuat | `anggota` | `aktif` | Rp 1.000.000 | Rp 235.000 | Rp 1.235.000 | **Level 3 (Aktif)** |
| 17 | `AGT-2025-017` | Kuwu Satiah | `kuwu_satiah` | `kuwu_satiah@koperasi.id` | Juntinyuat | `anggota` | `aktif` | Rp 1.000.000 | Rp 275.000 | Rp 1.275.000 | **Level 3 (Aktif)** |
| 18 | `AGT-2025-018` | Siti Inah hayati | `siti_inah_hayati` | `siti_inah_hayati@koperasi.id` | Juntinyuat | `anggota` | `aktif` | Rp 1.000.000 | Rp 200.000 | Rp 1.200.000 | **Level 3 (Aktif)** |
| 19 | `AGT-2025-019` | Baidoh | `baidoh` | `baidoh@koperasi.id` | Tinumpuk | `anggota` | `aktif` | Rp 1.000.000 | Rp 175.000 | Rp 1.175.000 | **Level 3 (Aktif)** |
| 20 | `AGT-2025-020` | Nursinih | `nursinih` | `nursinih@koperasi.id` | Tinumpuk | `anggota` | `aktif` | Rp 500.000 | Rp 115.000 | Rp 615.000 | **Level 2 (Aktif)** |
| 21 | `AGT-2025-021` | Nurliawati | `nurliawati` | `nurliawati@koperasi.id` | Tinumpuk | `sekretaris` | `aktif` | Rp 1.000.000 | Rp 235.000 | Rp 1.235.000 | **Level 3 · Sekretaris** |
| 22 | `AGT-2025-022` | Patonah | `patonah` | `patonah@koperasi.id` | Tinumpuk | `anggota` | `aktif` | Rp 300.000 | Rp 100.000 | Rp 400.000 | Level 1 (<500rb Pokok) |
| 23 | `AGT-2025-023` | Saminih | `saminih` | `saminih@koperasi.id` | Tinumpuk | `anggota` | `aktif` | Rp 1.000.000 | Rp 145.000 | Rp 1.145.000 | **Level 3 (Aktif)** |
| 24 | `AGT-2025-024` | Wiji Rahayu | `wiji_rahayu` | `wiji_rahayu@koperasi.id` | Tinumpuk | `anggota` | `aktif` | Rp 400.000 | Rp 185.000 | Rp 585.000 | Level 1 (<500rb Pokok) |
| 25 | `AGT-2025-025` | Halimatussa'diyah | `halimatussadiyah` | `halimatussadiyah@koperasi.id` | Tinumpuk | `anggota` | `aktif` | Rp 350.000 | Rp 115.000 | Rp 465.000 | Level 1 (<500rb Pokok) |
| 26 | `AGT-2025-026` | Herlin | `herlin` | `herlin@koperasi.id` | Majasih | `anggota` | `aktif` | Rp 250.000 | Rp 10.000 | Rp 260.000 | Level 1 (<500rb Pokok) |
| 27 | `AGT-2025-027` | Sukenah | `sukenah` | `sukenah@koperasi.id` | Majasih | `anggota` | `aktif` | Rp 10.000 | Rp 5.000 | Rp 15.000 | Level 0 (<100rb Pokok) |
| 28 | `AGT-2025-028` | Susilawati | `susilawati` | `susilawati@koperasi.id` | Majasih | `anggota` | `aktif` | Rp 60.000 | Rp 25.000 | Rp 85.000 | Level 0 (<100rb Pokok) |
| 29 | `AGT-2025-029` | Seli | `seli` | `seli@koperasi.id` | Majasih | `calon_anggota` | `menunggu_sp` | Rp 0 | Rp 0 | Rp 0 | Menunggu SP |
| 30 | `AGT-2025-030` | Munah | `munah` | `munah@koperasi.id` | Majasih | `calon_anggota` | `menunggu_sp` | Rp 0 | Rp 0 | Rp 0 | Menunggu SP |
| 31 | `AGT-2025-031` | Dasrinih | `dasrinih` | `dasrinih@koperasi.id` | Majasih | `anggota` | `aktif` | Rp 10.000 | Rp 5.000 | Rp 15.000 | Level 0 (<100rb Pokok) |
| 32 | `AGT-2025-032` | Laeliyah | `laeliyah` | `laeliyah@koperasi.id` | Migrant CARE | `anggota` | `aktif` | Rp 500.000 | Rp 35.000 | Rp 535.000 | **Level 2 (Aktif)** |
| 33 | `AGT-2025-033` | Winda Meylani | `winda_meylani` | `winda_meylani@koperasi.id` | Migrant CARE | `pengawas` | `aktif` | Rp 130.000 | Rp 25.000 | Rp 155.000 | **Level 1 · Pengawas Koperasi** |
| 34 | `AGT-2025-034` | Laely Khiyaroh | `laely_khiyaroh` | `laely_khiyaroh@koperasi.id` | Migrant CARE | `pengawas` | `aktif` | Rp 130.000 | Rp 20.000 | Rp 150.000 | **Level 1 · Pengawas Koperasi** |
| 35 | `AGT-2025-035` | Wanidi | `wanidi` | `wanidi@koperasi.id` | Migrant CARE | `anggota` | `aktif` | Rp 180.000 | Rp 40.000 | Rp 220.000 | Level 1 (<500rb Pokok) |
| 36 | `AGT-2025-036` | Turniah | `turniah` | `turniah@koperasi.id` | Majasih | `anggota` | `aktif` | Rp 100.000 | Rp 5.000 | Rp 105.000 | Level 1 (<500rb Pokok) |
| 37 | `AGT-2025-037` | Kusmini | `kusmini` | `kusmini@koperasi.id` | Jatisawit | `anggota` | `aktif` | Rp 60.000 | Rp 15.000 | Rp 75.000 | Level 0 (<100rb Pokok) |
| 38 | `AGT-2025-038` | Solihah | `solihah` | `solihah@koperasi.id` | Jatisawit | `anggota` | `aktif` | Rp 50.000 | Rp 10.000 | Rp 60.000 | Level 0 (<100rb Pokok) |
| 39 | `AGT-2025-039` | Istiayah | `istiayah` | `istiayah@koperasi.id` | Jatisawit | `anggota` | `aktif` | Rp 150.000 | Rp 15.000 | Rp 165.000 | Level 1 (<500rb Pokok) |
| 40 | `AGT-2025-040` | Uswatuh H | `uswatuh_h` | `uswatuh_h@koperasi.id` | Jatisawit | `anggota` | `aktif` | Rp 100.000 | Rp 10.000 | Rp 110.000 | Level 1 (<500rb Pokok) |
| 41 | `AGT-2025-041` | Laelatus Sobah | `laelatus_sobah` | `laelatus_sobah@koperasi.id` | Jatisawit | `anggota` | `aktif` | Rp 100.000 | Rp 10.000 | Rp 110.000 | Level 1 (<500rb Pokok) |
| 42 | `AGT-2025-042` | Fuadah | `fuadah` | `fuadah@koperasi.id` | Jatisawit | `anggota` | `aktif` | Rp 150.000 | Rp 15.000 | Rp 165.000 | Level 1 (<500rb Pokok) |
| 43 | `AGT-2025-043` | Kusmiyati | `kusmiyati` | `kusmiyati@koperasi.id` | Jatisawit | `anggota` | `aktif` | Rp 50.000 | Rp 5.000 | Rp 55.000 | Level 0 (<100rb Pokok) |
| 44 | `AGT-2025-044` | Masturoh | `masturoh` | `masturoh@koperasi.id` | Jatisawit | `anggota` | `aktif` | Rp 60.000 | Rp 15.000 | Rp 75.000 | Level 0 (<100rb Pokok) |
| 45 | `AGT-2025-045` | Karniah | `karniah` | `karniah@koperasi.id` | Jatisawit | `anggota` | `aktif` | Rp 60.000 | Rp 15.000 | Rp 75.000 | Level 0 (<100rb Pokok) |
| 46 | `AGT-2025-046` | Warinih | `warinih` | `warinih@koperasi.id` | Weden | `calon_anggota` | `menunggu_sp` | Rp 0 | Rp 0 | Rp 0 | Menunggu SP |
| 47 | `AGT-2025-047` | Nuryati | `nuryati` | `nuryati@koperasi.id` | Majasih | `calon_anggota` | `menunggu_sp` | Rp 0 | Rp 0 | Rp 0 | Menunggu SP |
| 48 | `AGT-2025-048` | Yeni Silviyani | `yeni_silviyani` | `yeni_silviyani@koperasi.id` | Majasih | `calon_anggota` | `menunggu_sp` | Rp 0 | Rp 0 | Rp 0 | Menunggu SP |

---

## 3. Total Rekapitulasi Keuangan Simpanan (Terverifikasi PostgreSQL)

- **Total Simpanan Pokok:** `Rp 20.490.000` (`79` transaksi `diterima`)
- **Total Simpanan Wajib:** `Rp 4.695.000` (`92` transaksi `diterima`)
- **Grand Total Simpanan:** `Rp 25.185.000`
- **Jumlah Anggota Tercatat:** `48 Anggota` (`AGT-2025-001` s/d `AGT-2025-048`, `users.id` `7..54`)
- **Total Akun Sistem (`users`):** `50 Pengguna` (`admin` + `superadmin` + `48` anggota/pengurus)
- **Jumlah Transaksi Disuntikkan:** `171 Transaksi Mutasi` (Saldo Awal + Setoran Januari–September 2025)
