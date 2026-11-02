# Ringkasan Skema Database: `Migrantcare` (PostgreSQL)

> **Koperasi Konsumen Desa Peduli Buruh Migran Indramayu**  
> **Nama Database**: `Migrantcare`  
> **Engine**: PostgreSQL 14+  
> **Konfigurasi Lingkungan**: [api/.env](file:///c:/TUGAS/Semester%205/OpsiProyek1/api/.env) (`DB_CONNECTION=pgsql`)  
> **Dokumentasi Lengkap & DDL SQL**: [api/DATABASE_SCHEMA.md](file:///c:/TUGAS/Semester%205/OpsiProyek1/api/DATABASE_SCHEMA.md)

---

## 1. Daftar Entitas & Tabel Database `Migrantcare`

### A. Modul Inti Keanggotaan, Keuangan & Operasional (10 Tabel)
| # | Nama Tabel | Fungsi & Deskripsi | Relasi Kunci |
|---|---|---|---|
| 1 | `users` | Akun autentikasi login (Ketua/Superadmin, Bendahara, Sekretaris, Pengawas, Anggota). Menyimpan hash password, username, nomor WhatsApp, flag `must_change_password`, dan catatan password awal (`initial_password_hint`). | Induk akun login |
| 2 | `members` | Profil demografis anggota koperasi, NIK, alamat domisili, gender (`Laki-laki`, `Perempuan`, `Lainnya`), preview berkas KTP, status registrasi kantor, dan verifikasi simpanan pokok (Rp500rb / Rp1jt). | `users.id` |
| 3 | `savings_transactions` | Buku besar simpanan (Simpanan Pokok Rp1jt, Simpanan Wajib Rp20rb/bln). Terhubung dengan status verifikasi Bendahara & arus kas koperasi. | `members.id`, `cash_transactions.id` |
| 4 | `loans` | Pengajuan & persetujuan pinjaman anggota (maksimal plafon awal Rp1.000.000). Alur *Dual Approval*: Verifikasi Bendahara lalu Persetujuan Final Ketua. | `members.id`, `users.id` |
| 5 | `loan_periods` | Pelacakan siklus perpanjangan pinjaman (siklus 3 bulanan). Menyimpan biaya administrasi flat Rp30.000 (Nihil denda bergulung). | `loans.id` |
| 6 | `loan_installments` | Jadwal angsuran per bulan (pokok angsuran + jasa koperasi 2% flat). | `loans.id` |
| 7 | `installment_payments` | Pembayaran angsuran oleh anggota (QRIS, transfer bank, tunai), upload bukti bayar, dan verifikasi bendahara. | `loans.id`, `members.id` |
| 8 | `cash_transactions` | Buku kas umum (Kas Masuk & Pengeluaran Operasional / Non-Anggota). Menjaga integritas saldo kas fisik dan bank koperasi. | `loans.id`, `savings_transactions.id` |
| 9 | `inventory_items` | Pencatatan aset tetap dan perlengkapan kantor koperasi (elektronik, furnitur, kendaraan, peralatan kantor). | `users.id` (PIC) |
| 10 | `audit_logs` | Jejak audit (*audit trail*) otomatis semua aksi krusial sistem (termasuk modul `'CMS'` dan `'PENGURUS'`) demi akuntabilitas RAT. | `users.id` |

### B. Modul Kepengurusan Organisasi (1 Tabel)
| # | Nama Tabel | Fungsi & Deskripsi | Relasi Kunci |
|---|---|---|---|
| 11 | **`officers`** | **Manajemen Pengurus & Struktur Organisasi Koperasi**. Dikelola eksklusif oleh **Ketua (Superadmin)** untuk menerbitkan akun dan SK, serta langsung terhubung ke landing page untuk menampilkan foto formal, nomenklatur jabatan, label peran, badge warna, urutan, dan rincian tupoksi. | `users.id`, `members.id`, `appointed_by_user_id` |

### C. Modul CMS Web Landing Page (8 Tabel Modular)
| # | Nama Tabel | Area CMS yang Dikelola | Relasi Kunci |
|---|---|---|---|
| 12 | `cms_branding` | **Logo pada Navbar & Identitas Brand**: URL logo resmi koperasi (`logo_url`), judul situs (`site_title`), slogan (`tagline`), dan favicon. | `users.id` |
| 13 | `cms_hero` | **Hero Section Beserta Foto**: Baris judul 1 & 2, teks highlight, deskripsi, teks tombol CTA, badge jumlah anggota (`member_count_badge`), badge legalitas, serta URL foto utama hero section (`image_url`). | `users.id` |
| 14 | `cms_about` | **Section Tentang (Profil & Legalitas)**: Headline profil, narasi sejarah, foto tim/kantor (`image_url`), caption foto, 4 pilar legalitas (Nomor Akta Notaris, Tanggal SK, Kedudukan Hukum, Asas Koperasi), dan pernyataan visi jangka panjang. | `users.id` |
| 15 | `cms_about_missions` | **Section Tentang (Daftar Misi Dinamis)**: Butir-butir misi koperasi (urutan, nomor estetik `01..04`, judul misi, uraian deskripsi, dan tag fokus bidang). | `cms_about.id` |
| 16 | `cms_services` | **Section Layanan Koperasi**: Katalog layanan resmi (kode unik, tag pilar, nama layanan, deskripsi, poin keunggulan dalam format `JSONB`, dan catatan penutup/bunga). | `users.id` |
| 17 | `cms_gallery_activities` | **Galeri Aktivitas Dokumentasi**: Galeri foto universal (judul kegiatan, tanggal pelaksanaan, lokasi, URL gambar polaroid, status featured, dan urutan carousel tanpa pemisah kategori kaku). | `users.id` |
| 18 | `cms_contact_info` | **Informasi Kontak & Jam Pelayanan**: Alamat kantor sekretariat, telepon kantor, nomor WhatsApp layanan, email korespondensi, jadwal jam operasional, dan tautan Google Maps. | `users.id` |
| 19 | `cms_faqs` & `cms_contents` | **Pendukung & Cache Payload**: Tabel FAQ publik dan tabel key-value JSONB (`cms_contents`) untuk keperluan fast hydration API. | `users.id` |

---

## 2. Arsitektur CMS Landing Page & Kebijakan Integritas AD/ART

Sistem CMS memberikan fleksibilitas penuh bagi **Ketua** dan **Sekretaris** untuk mengelola 7 area utama landing page:

1. **Logo pada Navbar**: Penggantian logo organisasi secara fleksibel tanpa redeploy aplikasi.
2. **Hero Section Beserta Foto**: Pembaruan judul promosi, headline, teks tombol, dan foto dokumentasi utama koperasi.
3. **Semua Data di Section Tentang**:
   - Narasi profil dan sejarah perjuangan purna PMI.
   - Foto kantor/tim pengurus beserta caption.
   - Parameter legalitas: Akta Notaris, Tanggal SK, Kedudukan hukum, dan Asas gotong royong.
   - Visi dan butir-butir misi koperasi yang dapat ditambah/diubah.
4. **Struktur Pengurus**:
   - Terintegrasi langsung dari tabel `officers`.
   - Mengatur foto formal pengurus, nama, jabatan struktural, peran organisasi, masa bakti, nomor SK, dan uraian tupoksi kerja.
5. **Section Layanan**:
   - Menambah, mengubah urutan, dan menyunting katalog layanan (Simpan Pinjam, Sembako, Pelatihan, Advokasi, dll).
   - Mengelola rincian poin manfaat dalam format JSONB.
6. **Galeri Dokumentasi**:
   - Galeri foto universal berbasis polaroid carousel interaktif.
   - Mengedepankan clean UX (fokus visual foto dan judul kegiatan tanpa deskripsi panjang).
7. **Informasi Kontak**:
   - Nomor WhatsApp layanan langsung, telepon kantor, alamat fisik sekretariat, jam operasional, dan peta lokasi.

### Pengecualian Statis (Immutable AD/ART Foundation)
> [!NOTE]
> Sub-section **Fokus Pemberdayaan & Identitas** (6 Kartu Nilai: *Perlindungan Hak PMI, Edukasi Literasi Finansial, Inkubasi Usaha Mandiri, Gotong Royong Komunitas, Transparansi Syariah-Koperasi, Akses Modal Terbuka*) **sengaja tidak dimasukkan ke dalam CMS dan dipertahankan statis di level kode frontend**.  
> **Dasar Keputusan**: 6 nilai inti ini merupakan landasan filosofis permanen dalam AD/ART pendirian Koperasi Konsumen Desa Peduli Buruh Migran Indramayu. Menguncinya mencegah modifikasi sepihak yang dapat merusak asas perjuangan perlindungan buruh migran.

---

## 3. Fitur Superadmin: Manajemen Pengurus (`officers`)

Modul **Manajemen Pengurus** dikhususkan bagi **Ketua (Superadmin)**:
1. **Pembuatan Akun & Kredensial Awal**:
   - Menerbitkan akun baru pengurus lengkap dengan username, email, dan nomor WhatsApp.
   - Menetapkan **Password Awal Sementara** (bisa di-generate otomatis) untuk serah terima jabatan.
   - Mengaktifkan bendera `must_change_password = TRUE` sehingga pengurus wajib membuat password baru saat login pertama.
2. **Promosi Anggota Menjadi Pengurus**:
   - Menghubungkan akun pengurus dengan profil `members` sehingga histori keanggotaan tetap utuh.
3. **Sinkronisasi Landing Page Otomatis**:
   - Pengurus yang berstatus `ACTIVE` dan `is_public_displayed = TRUE` langsung tampil di bagan struktur landing page pada Section Tentang.

---

## 4. Kamus Enum Database (`Migrantcare`)

PostgreSQL Native Enums:
- `user_role_enum`: `'ketua'`, `'sekretaris'`, `'bendahara'`, `'pengawas'`, `'anggota'`, `'calon_anggota'`
- `officer_status_enum`: `'ACTIVE'`, `'INACTIVE'`, `'DEMISIONER'`
- `member_status_enum`: `'PENDING_VERIFICATION'`, `'PAYMENT_PENDING'`, `'ACTIVE'`, `'INACTIVE'`
- `gender_enum`: `'Laki-laki'`, `'Perempuan'`, `'Lainnya'`
- `simpanan_pokok_status_enum`: `'UNPAID'`, `'PARTIAL_500K'`, `'PAID_FULL'`
- `savings_type_enum`: `'POKOK'`, `'WAJIB'`
- `loan_status_enum`: `'SUBMITTED'`, `'REVIEWED'`, `'VERIFIED_BENDAHARA'`, `'APPROVED_KETUA'`, `'ACTIVE'`, `'EXTENDED'`, `'PAID_OFF'`, `'REJECTED'`, `'DEFAULTED'`
- `period_status_enum`: `'ACTIVE'`, `'COMPLETED'`, `'EXTENDED'`
- `installment_status_enum`: `'UPCOMING'`, `'DUE'`, `'PAID'`, `'OVERDUE'`
- `payment_method_enum`: `'QRIS'`, `'BANK_TRANSFER'`, `'TUNAI'`
- `payment_status_enum`: `'PENDING_VERIFIKASI'`, `'TERVERIFIKASI'`, `'DITOLAK'`
- `cash_type_enum`: `'INCOME'`, `'EXPENSE'`
- `audit_module_enum`: `'ANGGOTA'`, `'SIMPANAN'`, `'PINJAMAN'`, `'KAS'`, `'INVENTARIS'`, `'CMS'`, `'PENGURUS'`, `'PENGATURAN'`
- `audit_action_enum`: `'CREATE'`, `'UPDATE'`, `'DELETE'`, `'VERIFY'`, `'APPROVE'`, `'DISBURSE'`, `'EXTEND'`

---

## 5. Referensi Lengkap

Definisi DDL SQL lengkap, pembuatan index, dan relasi foreign key dengan cascading rules dapat dilihat di [DATABASE_SCHEMA.md](file:///c:/TUGAS/Semester%205/OpsiProyek1/api/DATABASE_SCHEMA.md).
