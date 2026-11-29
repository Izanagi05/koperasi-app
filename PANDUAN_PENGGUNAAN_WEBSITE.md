# Buku Panduan Penggunaan Website — Koperasi Konsumen Desa Peduli Buruh Migran Indramayu

Panduan ini khusus membahas cara menggunakan **Website Publik**, **Portal Calon Anggota & Anggota**, serta **Dashboard Pengurus & Admin** pada aplikasi web (`appfiks/`).

---

## 1. Akses Website & Persiapan Awal

- **Alamat Lokal (Pengembangan):** `http://localhost:5173` (terhubung ke Backend API `http://127.0.0.1:8000/api`).
- **Browser yang Disarankan:** Google Chrome, Microsoft Edge, atau Mozilla Firefox versi terbaru (desktop maupun mobile browser).
- **Kredensial Uji Resmi:** Daftar akun pengurus (`ketua`, `sekretaris`, `bendahara`, `pengawas`, `admin`, `superadmin`) dan 48 akun anggota DESBUMI tersedia di [`data_acc.md`](data_acc.md).

---

## 2. Website Publik (Landing Page)

Pengunjung umum dapat mengakses halaman utama (`/`) maupun tautan langsung per bagian tanpa login:

| Bagian | URL Langsung | Fungsi Utama |
|---|---|---|
| **Beranda / Hero** | `/` | Ringkasan profil koperasi, jumlah anggota DESBUMI, dan tombol **Daftar Calon Anggota**. |
| **Tentang Koperasi** | `/tentang-koperasi` | Legalitas (Akta No. 29 tanggal 17 Mei 2023), visi, dan 4 misi koperasi. |
| **Layanan Simpan Pinjam** | `/layanan-simpan-pinjam` | Informasi produk Simpanan (`POKOK`, `WAJIB`, `SUKARELA`) dan produk Pinjaman aktif. |
| **Galeri Kegiatan** | `/galeri-kegiatan` | Carousel polaroid & arsip foto aktivitas koperasi (terpisah dari berita aplikasi mobile). |
| **Simulasi Pinjaman** | `/simulasi-pinjaman` | Kalkulator interaktif untuk menghitung estimasi cicilan pokok + bunga per bulan sesuai jenis pinjaman & tenor. |
| **Alur Keanggotaan** | `/alur-keanggotaan` | Penjelasan langkah pendaftaran dari calon anggota hingga aktivasi penuh. |
| **Lokasi & Kontak** | `/kantor-dan-kontak` | Alamat sekretariat, WhatsApp/email resmi, jam operasional, dan peta interaktif (Leaflet). |

---

## 3. Cara Pendaftaran Calon Anggota & Aktivasi (Estafet 3 Tahap)

1. **Pendaftaran Online (`/register`):**
   - Klik **Daftar Calon Anggota** di halaman utama atau buka `/register`.
   - Isi data diri sesuai KTP, unggah foto KTP, dan buat akun login.
   - Setelah dikirim, status akun menjadi **`Menunggu Verifikasi`** (`calon_anggota`).
2. **Verifikasi Berkas oleh Sekretaris / Ketua / Admin:**
   - Pengurus memeriksa kelengkapan data & KTP di dashboard.
   - Jika disetujui, status berubah menjadi **`Menunggu SP`** (Simpanan Pokok awal minimal **Rp 100.000**).
   - Jika ada kekurangan data, status menjadi **`Menunggu Revisi`** agar calon anggota dapat memperbaiki berkas.
3. **Setoran Awal Simpanan Pokok & Aktivasi:**
   - Calon anggota masuk ke portal (`/login` → `/calon-anggota/simpanan-pokok/bayar`) lalu mengunggah bukti transfer setoran awal Simpanan Pokok (minimal **Rp 100.000**, batas akumulasi maksimal **Rp 1.000.000**).
   - Setelah Bendahara/Ketua/Admin memvalidasi setoran (`diterima`), status keanggotaan otomatis berubah menjadi **`Aktif`** (peran naik menjadi `anggota`, Level 1).

---

## 4. Portal Anggota (`/anggota/...`)

Setelah berstatus **`Aktif`**, anggota dapat login di `/login` menggunakan **Email**, **Username**, atau **Nomor Anggota** (`AGT-2025-xxx`):

- **Dashboard (`/anggota/dashboard`):** Ringkasan total simpanan, level keanggotaan (Level 1 `<500rb`, Level 2 `500rb–<1jt`, Level 3 `>=1jt`), status pinjaman aktif, dan ringkasan SHU.
- **Profil (`/anggota/profil`):** Melihat data keanggotaan, identitas, dan pembaruan profil akun.
- **Simpanan (`/anggota/simpanan`):**
  - Melihat saldo **Simpanan Pokok**, **Simpanan Wajib** (standar Rp 5.000/bulan), dan **Simpanan Sukarela**.
  - Mengajukan setor atau tarik simpanan melalui menu **Transaksi Simpanan** (`/anggota/simpanan/transaksi/baru`) dengan mengunggah bukti transfer.
- **Pinjaman (`/anggota/pinjaman`):**
  - **Ajukan Pinjaman (`/anggota/pinjaman/ajukan`):** Memilih jenis pinjaman (*Pinjaman Reguler*, *Penutup SP*, *Modal Usaha Mikro*, atau *Darurat Kesejahteraan*), nominal, tenor, dan skema angsuran (`tetap` / `bebas`).
  - **Detail & Bayar Angsuran (`/anggota/pinjaman/:id/bayar`):** Melihat jadwal cicilan, sisa pokok, dan mengunggah bukti pembayaran angsuran.
- **Riwayat Transaksi (`/anggota/riwayat-transaksi`):** Daftar seluruh transaksi simpanan dan pinjaman beserta status (`menunggu`, `diterima`, `ditolak`).
- **SHU (`/anggota/shu`):** Melihat estimasi dan riwayat pembagian Sisa Hasil Usaha (SHU) per periode tahun buku.

---

## 5. Dashboard Pengurus & Admin (`/admin/...`)

Pengurus (`ketua`, `sekretaris`, `bendahara`, `pengawas`, `admin`) masuk melalui `/login` dan diarahkan ke dashboard sesuai perannya.

### 5.1 Pintasan Pencarian Global (`Ctrl + K`)
Di seluruh halaman `/admin/...`, tekan **`Ctrl + K`** (Windows/Linux) atau **`Cmd + K`** (Mac), atau klik tombol pencarian di bilah atas untuk langsung melompat ke modul, anggota, pinjaman, transaksi, atau halaman CMS mana pun.

### 5.2 Ringkasan Modul Pengurus

| Menu Utama | Sub-Menu Penting | Peran Terkait & Fungsi |
|---|---|---|
| **Dashboard** | `/admin/dashboard` (+ sub-dashboard per peran) | Ringkasan KPI koperasi, antrean verifikasi, arus kas, dan grafik simpan pinjam. |
| **Keanggotaan** | `Ringkasan`, `Calon`, `Anggota Aktif`, `Verifikasi` | Verifikasi data/KTP calon anggota (`Sekretaris`/`Ketua`/`Admin`), tambah anggota manual, kelola status keluar/aktif. |
| **Simpanan** | `Ringkasan`, `Rekening`, `Transaksi`, `Jenis`, `Aturan` | Validasi setoran/penarikan anggota (`Bendahara`/`Ketua`/`Admin`), input setoran tunai offline, atur jenis & aturan simpanan. |
| **Pinjaman** | `Pengajuan`, `Persetujuan`, `Pencairan`, `Angsuran`, `Pembayaran`, `Perpanjangan`, `Jenis`, `Aturan` | Persetujuan berjenjang 2 tahap (`Bendahara` & `Ketua`), pencairan dana ke rekening kas, verifikasi pembayaran angsuran. |
| **Keuangan** | `Ringkasan`, `Transaksi`, `Pemasukan`, `Pengeluaran`, `Kas & Bank`, `Kategori` | Pencatatan kas masuk/keluar operasional, saldo akun kas/bank, dan kategori transaksi. |
| **Persediaan & Inventaris** | `/admin/persediaan/...` & `/admin/inventaris-kantor/...` | Manajemen barang unit usaha, pembelian/penjualan, mutasi stok, aset inventaris kantor & penyusutan. |
| **Akuntansi & Laporan** | `Akun`, `Periode`, `Saldo Awal`, `Jurnal`, `Neraca Saldo`, `PHU`, `Neraca`, `Arus Kas` | Pembukuan jurnal umum, buku besar, serta laporan keuangan koperasi (PHU, Neraca, Arus Kas). |
| **SHU** | `Periode`, `Skema`, `Perhitungan`, `Penerima`, `Potongan`, `Pembayaran` | Perhitungan pembagian SHU anggota sesuai skema jasa modal & jasa usaha, potongan, hingga pencairan. |
| **Konten (CMS Website)** | `Branding`, `Hero`, `Tentang & Misi`, `Pengurus`, `Layanan`, `Galeri`, `Kontak`, `FAQ` | Mengatur seluruh tampilan Landing Page Website secara real-time (lihat §6). |
| **Sistem** | `Pengguna`, `Peran`, `Hak Akses`, `Audit Log`, `Pengaturan` | Manajemen akun pengguna, otorisasi peran, jejak audit aktivitas (`Pengawas`/`Admin`/`Ketua`), dan pengaturan sistem. |

---

## 6. Panduan Khusus CMS Website (`/admin/konten`)

Menu **Konten** hanya mengelola tampilan **Website Publik** (terpisah dari berita khusus aplikasi mobile):

1. **8 Tab Pengaturan:**
   - **Branding (`/admin/konten`):** Logo navbar, judul situs, tagline, dan favicon.
   - **Hero (`/admin/konten/hero`):** Badge akta, judul utama hero, deskripsi, teks tombol CTA, dan foto banner.
   - **Tentang & Misi (`/admin/konten/tentang`):** Headline, deskripsi profil, akta pendirian, visi, foto profil, dan daftar Misi (`Tambah`/`Edit`/`Hapus`).
   - **Pengurus (`/admin/konten/pengurus`):** Struktur pengurus yang ditampilkan di website publik.
   - **Layanan (`/admin/konten/layanan`):** Kartu layanan simpan pinjam & unit usaha pada landing page.
   - **Galeri (`/admin/konten/galeri`):** Tambah/ubah/hapus foto dokumentasi kegiatan untuk section *Galeri Aktivitas Koperasi* di landing page. *(Catatan: Berita dari CMS Mobile tidak masuk ke sini).*
   - **Kontak (`/admin/konten/kontak`):** Alamat, telepon, WhatsApp, email, jam operasional, koordinat peta (`latitude`, `longitude`, `zoom`), dan tautan Google Maps.
   - **FAQ (`/admin/konten/faq`):** Pertanyaan yang sering diajukan beserta jawabannya.
2. **Draf Otomatis & Simpan Semua:**
   - Perubahan form tersimpan sementara di browser (*auto-draft*). Klik **Simpan Semua** / **Simpan Perubahan Web** untuk mempublikasikan perubahan ke server sekaligus, atau **Reset Draf** untuk membatalkan perubahan lokal.
   - Perubahan pada modal item (`Misi`, `Pengurus`, `Layanan`, `Galeri`, `FAQ`) langsung tersimpan ke server begitu menekan tombol simpan di dalam modal.

---

## 7. Tips & Pemecahan Masalah Singkat

- **Gagal login / sesi habis (`401`):** Login ulang di `/login`; token JWT otomatis diperbarui.
- **Gambar gagal terunggah:** Pastikan format gambar `JPG`, `PNG`, `WebP`, atau `SVG`. Sistem otomatis mengompresi gambar di browser sebelum dikirim ke server.
- **Perubahan CMS belum terlihat di tab Landing Page lain:** Tekan `Ctrl + R` (refresh) pada tab Landing Page agar mengambil konten publik terbaru dari `/api/cms/content`.
