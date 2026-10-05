# PRD — Sistem Informasi Koperasi

**## Sistem Informasi Manajemen Koperasi Simpan Pinjam**

---

# 1. Product Overview

**Sistem Informasi Koperasi** adalah aplikasi berbasis web yang digunakan untuk mengelola proses keanggotaan, simpanan, pinjaman, transaksi keuangan, laporan, serta monitoring aktivitas koperasi secara terintegrasi.

Sistem terdiri dari dua platform utama:

1. **Public / Member Web**
2. **Admin / Management Web**

Sistem dirancang untuk menggantikan proses administrasi manual menjadi proses digital yang lebih:

* Terstruktur
* Transparan
* Mudah digunakan
* Akurat
* Efisien
* Mudah dimonitor
* Profesional

---

# 2. Product Goals

Sistem Informasi Koperasi dirancang untuk:

1. Mempermudah calon anggota melakukan pendaftaran.
2. Membantu pengurus mengelola data anggota.
3. Mengelola simpanan pokok dan simpanan wajib secara terstruktur.
4. Mempermudah proses pengajuan dan pengelolaan pinjaman.
5. Mengelola pembayaran angsuran pinjaman.
6. Mengelola perpanjangan periode pinjaman.
7. Mencatat transaksi pemasukan dan pengeluaran koperasi.
8. Menyediakan dashboard kondisi keuangan koperasi.
9. Menyediakan laporan yang mudah dipahami.
10. Menyediakan audit trail untuk aktivitas pengurus.
11. Menerapkan akses berdasarkan role pengguna.
12. Meningkatkan transparansi informasi bagi anggota dan pengawas.

---

# 3. Target Experience

Pengalaman yang ingin dibangun:

* Professional
* Trustworthy
* User Friendly
* Clean
* Modern
* Informative
* Efficient
* Financial-oriented
* Accessible
* Easy to understand

Sistem tidak boleh terasa seperti aplikasi administrasi lama yang penuh tabel dan form.

Antarmuka harus tetap terasa:

> **Modern financial management system yang profesional tetapi mudah digunakan oleh pengguna dengan tingkat kemampuan teknologi yang berbeda.**

---

# 4. User Roles

Sistem memiliki beberapa role utama.

## 4.1 Calon Anggota

Calon anggota adalah pengguna yang belum menjadi anggota aktif koperasi.

Hak akses:

* Melihat company profile koperasi.
* Melakukan registrasi.
* Mengisi biodata.
* Melihat status pendaftaran.
* Melihat informasi proses verifikasi.
* Mendapatkan informasi pembayaran Simpanan Pokok.

---

## 4.2 Anggota

Anggota merupakan pengguna yang telah diverifikasi dan diaktifkan oleh pengurus.

Hak akses:

* Melihat profil.
* Melihat status keanggotaan.
* Melihat saldo simpanan.
* Melihat riwayat simpanan.
* Melihat Simpanan Pokok.
* Melihat Simpanan Wajib.
* Mengajukan pinjaman.
* Melihat status pengajuan pinjaman.
* Melihat detail pinjaman.
* Melihat jadwal angsuran.
* Melihat riwayat pembayaran.
* Melihat status perpanjangan periode.
* Melihat biaya administrasi periode.
* Melihat riwayat aktivitas akun.

---

## 4.3 Ketua

Ketua merupakan role dengan akses tertinggi dalam sistem.

Hak akses:

* Mengakses seluruh dashboard.
* Mengelola dan memonitor anggota.
* Mengelola simpanan.
* Mengelola pinjaman.
* Mengelola transaksi keuangan.
* Mengakses laporan.
* Melihat analytics.
* Melihat audit trail.
* Mengakses seluruh data sesuai kewenangan sistem.

---

## 4.4 Bendahara

Bendahara bertanggung jawab terhadap pengelolaan keuangan koperasi.

Hak akses:

* Mengelola simpanan.
* Mencatat pembayaran.
* Mengelola transaksi kas.
* Mencatat pemasukan.
* Mencatat pengeluaran.
* Mengelola pembayaran pinjaman.
* Mengelola biaya administrasi pinjaman.
* Melihat kondisi kas.
* Melihat laporan keuangan.
* Melihat transaksi keuangan.

---

## 4.5 Sekretaris

Sekretaris bertanggung jawab terhadap administrasi anggota dan administrasi pinjaman.

Hak akses:

* Mengelola data anggota.
* Memverifikasi pendaftaran anggota.
* Mengelola biodata anggota.
* Mengelola administrasi pengajuan pinjaman.
* Memeriksa kelengkapan dokumen.
* Mengelola data pinjaman.
* Membantu proses administrasi pinjaman.
* Melihat data anggota dan pinjaman.

---

## 4.6 Pengawas

Pengawas memiliki akses **read-only**.

Hak akses:

* Melihat dashboard.
* Melihat data anggota.
* Melihat data simpanan.
* Melihat data pinjaman.
* Melihat transaksi keuangan.
* Melihat laporan.
* Melihat analytics.
* Melihat aktivitas koperasi.

Pengawas tidak dapat:

* Mengubah data.
* Menghapus data.
* Menyetujui transaksi.
* Mengubah status anggota.
* Mengubah status pinjaman.

---

# 5. Platform Structure

Sistem terdiri dari:

### Public / Member Web

Digunakan oleh:

* Pengunjung
* Calon anggota
* Anggota

### Admin / Management Web

Digunakan oleh:

* Ketua
* Bendahara
* Sekretaris
* Pengawas

---

# 6. Public Website

Public website menjadi halaman awal sebelum pengguna masuk ke sistem.

---

## 6.1 Landing / Company Profile

Menampilkan informasi koperasi.

Informasi dapat meliputi:

* Nama koperasi
* Tentang koperasi
* Visi dan misi
* Layanan koperasi
* Informasi simpanan
* Informasi pinjaman
* Informasi keanggotaan
* Kontak koperasi
* Lokasi koperasi
* CTA pendaftaran anggota

Tujuan:

> Memberikan informasi yang jelas dan membangun kepercayaan sebelum pengguna melakukan registrasi.

---

## 6.2 Registration CTA

Pengunjung dapat memilih:

```text
Daftar Menjadi Anggota
        ↓
Registrasi
        ↓
Isi Biodata
```

---

# 7. Member Registration

Proses pendaftaran anggota dilakukan melalui sistem.

Flow:

```text
Public Website
      ↓
Register
      ↓
Isi Biodata
      ↓
Submit Registration
      ↓
Menunggu Verifikasi Offline
      ↓
Datang ke Kantor Koperasi
      ↓
Verifikasi Identitas
      ↓
Pembayaran Simpanan Pokok
      ↓
Konfirmasi Pengurus
      ↓
Akun Diaktifkan
      ↓
Member Dashboard
```

---

## 7.1 Registration Form

Data yang dapat diminta:

* Nama lengkap
* NIK / identitas
* Tempat dan tanggal lahir
* Jenis kelamin
* Alamat
* Nomor telepon
* Email
* Pekerjaan
* Data pendukung lainnya sesuai kebutuhan koperasi

---

## 7.2 Offline Verification

Setelah registrasi online selesai, calon anggota harus datang ke kantor koperasi.

Pengurus melakukan:

* Verifikasi identitas.
* Pemeriksaan biodata.
* Pemeriksaan dokumen.
* Konfirmasi pembayaran.
* Aktivasi status anggota.

---

## 7.3 Simpanan Pokok

Simpanan Pokok:

> **Rp1.000.000**

Ketentuan:

* Dibayarkan satu kali saat awal menjadi anggota.
* Menjadi bagian dari proses aktivasi keanggotaan.
* Status pembayaran dicatat oleh sistem.

---

# 8. Member Dashboard

Dashboard anggota menjadi pusat informasi personal.

Informasi utama:

* Status keanggotaan.
* Total simpanan.
* Simpanan Pokok.
* Simpanan Wajib.
* Pinjaman aktif.
* Total angsuran.
* Angsuran berikutnya.
* Status pinjaman.
* Riwayat transaksi.

Dashboard harus menggunakan informasi yang mudah dipahami.

Contoh struktur:

```text
Member Dashboard

┌────────────────────────────────────┐
│ Status Keanggotaan                 │
│ AKTIF                              │
└────────────────────────────────────┘

┌──────────────┬──────────────┐
│ Total        │ Pinjaman     │
│ Simpanan     │ Aktif        │
└──────────────┴──────────────┘

┌────────────────────────────────────┐
│ Jadwal Angsuran                    │
└────────────────────────────────────┘

┌────────────────────────────────────┐
│ Aktivitas Terbaru                  │
└────────────────────────────────────┘
```

---

# 9. Savings Management

Sistem mengelola dua jenis simpanan utama:

## 9.1 Simpanan Pokok

Nominal:

> **Rp1.000.000**

Dibayarkan:

> **Satu kali saat awal menjadi anggota.**

---

## 9.2 Simpanan Wajib

Nominal:

> **Rp5.000 / bulan**

Dibayarkan secara berkala setiap bulan.

Sistem harus dapat mencatat:

* Periode pembayaran.
* Tanggal pembayaran.
* Nominal.
* Status pembayaran.
* Riwayat pembayaran.
* Total simpanan.

---

# 10. Savings Dashboard

Member dapat melihat:

* Total Simpanan Pokok.
* Total Simpanan Wajib.
* Total seluruh simpanan.
* Riwayat pembayaran.
* Status pembayaran bulan berjalan.

Visualisasi dapat menggunakan:

* Balance summary.
* Transaction timeline.
* Monthly savings chart.
* Progress indicator.

---

# 11. Loan Management

Sistem menyediakan fitur pengajuan dan pengelolaan pinjaman anggota.

Flow:

```text
Member
  ↓
Pengajuan Pinjaman
  ↓
Pemeriksaan Administrasi
  ↓
Verifikasi Pengurus
  ↓
Persetujuan
  ↓
Pencairan
  ↓
Pinjaman Berjalan
  ↓
Pembayaran Angsuran
  ↓
Lunas
```

---

# 12. Loan Application

Anggota dapat mengajukan pinjaman melalui sistem.

Data pengajuan meliputi:

* Nominal pinjaman.
* Tenor.
* Tujuan pinjaman.
* Data pendukung.
* Informasi kemampuan pembayaran sesuai kebutuhan sistem.

Sistem menampilkan estimasi:

* Jumlah periode.
* Estimasi angsuran.
* Biaya administrasi.
* Total kewajiban.

---

# 13. Loan Administration

Setelah pengajuan dibuat:

### Sekretaris

Melakukan pemeriksaan administrasi:

* Data anggota.
* Kelengkapan pengajuan.
* Dokumen pendukung.
* Informasi pinjaman.

### Bendahara

Mengelola aspek keuangan:

* Persetujuan sesuai kewenangan.
* Pencairan.
* Pencatatan transaksi.
* Pembayaran angsuran.
* Biaya administrasi.

### Ketua

Memiliki akses monitoring dan pengelolaan keseluruhan proses sesuai kewenangan.

---

# 14. Loan Status

Status pinjaman:

```text
Diajukan
    ↓
Diproses
    ↓
Disetujui
    ↓
Dicairkan
    ↓
Berjalan
    ↓
Diperpanjang
    ↓
Lunas
```

Status dapat berubah sesuai proses aktual pinjaman.

---

# 15. Loan Period

Pinjaman menggunakan periode pembayaran.

Sistem harus dapat menghitung:

* Tenor.
* Periode pembayaran.
* Angsuran.
* Tanggal jatuh tempo.
* Total pembayaran.
* Sisa kewajiban.
* Status periode.

Perhitungan tanggal dan periode harus konsisten dan akurat.

---

# 16. Loan Administration Fee

Biaya administrasi:

> **Rp30.000 setiap periode 3 bulan.**

Biaya tersebut bukan denda.

Contoh:

```text
Periode 1
Bulan 1–3
Biaya Administrasi
Rp30.000
```

Apabila pinjaman belum lunas:

```text
Periode 1
Bulan 1–3
       ↓
Belum Lunas
       ↓
Perpanjangan
       ↓
Periode 2
Bulan 4–6
Biaya Administrasi
Rp30.000
```

Jika masih belum lunas, periode dapat diperpanjang kembali dengan biaya administrasi periode berikutnya.

---

# 17. Loan Extension Rule

**Sistem tidak menerapkan denda keterlambatan.**

Jika pinjaman belum lunas ketika periode berakhir:

```text
Periode Berakhir
       ↓
Pinjaman Belum Lunas
       ↓
Perpanjangan 3 Bulan
       ↓
Biaya Administrasi Rp30.000
       ↓
Periode Baru
```

Proses dapat berulang sampai pinjaman lunas.

### Important Business Rule

```text
NO PENALTY

NO DAILY FINE

NO LATE FINE

ONLY PERIOD EXTENSION
+
ADMINISTRATION FEE
```

Biaya administrasi perpanjangan dicatat sebagai **pendapatan koperasi**.

---

# 18. Loan Payment

Member dapat melihat:

* Total pinjaman.
* Total yang telah dibayar.
* Sisa pinjaman.
* Angsuran.
* Periode aktif.
* Biaya administrasi.
* Riwayat pembayaran.

Setiap pembayaran dicatat dalam sistem.

Informasi pembayaran:

```text
Tanggal
Nominal
Jenis Transaksi
Periode
Status
```

---

# 19. Loan Detail

Halaman detail pinjaman menampilkan:

* Nominal awal.
* Tanggal pencairan.
* Tenor.
* Periode aktif.
* Total pembayaran.
* Total sisa.
* Jadwal angsuran.
* Riwayat pembayaran.
* Riwayat perpanjangan.
* Biaya administrasi.
* Status pinjaman.

---

# 20. Financial Management

Admin dapat mengelola transaksi keuangan koperasi.

Jenis transaksi:

### Pemasukan

Contoh:

* Simpanan Pokok.
* Simpanan Wajib.
* Pembayaran pinjaman.
* Biaya administrasi pinjaman.
* Biaya administrasi perpanjangan periode.
* Pendapatan lainnya.

### Pengeluaran

Contoh:

* Pengeluaran operasional.
* Pembelian kebutuhan koperasi.
* Pengeluaran lainnya.

---

# 21. Cash Management

Sistem menyediakan informasi kondisi kas koperasi.

Informasi utama:

* Saldo kas.
* Total pemasukan.
* Total pengeluaran.
* Cash flow.
* Transaksi terbaru.

Formula dasar:

```text
Saldo Kas
=
Total Pemasukan
-
Total Pengeluaran
```

---

# 22. Admin Dashboard

Admin dashboard menjadi pusat monitoring koperasi.

Dashboard dapat menampilkan:

### Member

* Total anggota.
* Anggota aktif.
* Calon anggota.
* Pendaftaran baru.

### Savings

* Total Simpanan Pokok.
* Total Simpanan Wajib.
* Pertumbuhan simpanan.

### Loan

* Total pinjaman.
* Pinjaman aktif.
* Pinjaman lunas.
* Pinjaman diperpanjang.
* Total piutang.

### Financial

* Total aset.
* Saldo kas.
* Total pemasukan.
* Total pengeluaran.

---

# 23. Total Assets

Total aset koperasi dapat ditampilkan berdasarkan komponen:

```text
Total Assets
     =
Cash
+
Savings
+
Receivables
```

Dashboard harus menjelaskan komponen aset dengan jelas sehingga angka tidak terasa sebagai angka agregat tanpa konteks.

---

# 24. Financial Analytics

Dashboard menyediakan visualisasi data.

Contoh:

### Savings Trend

Menampilkan perkembangan simpanan berdasarkan periode.

### Loan Trend

Menampilkan perkembangan pinjaman.

### Cash Flow

Menampilkan pemasukan dan pengeluaran.

### Member Growth

Menampilkan pertumbuhan jumlah anggota.

### Loan Status Distribution

Menampilkan distribusi:

* Diajukan
* Diproses
* Disetujui
* Berjalan
* Diperpanjang
* Lunas

Visualisasi harus sederhana dan mudah dibaca.

---

# 25. Member Management

Admin dapat mengelola data anggota.

Fitur:

* List anggota.
* Search.
* Filter.
* Detail anggota.
* Status anggota.
* Biodata.
* Riwayat simpanan.
* Riwayat pinjaman.
* Riwayat transaksi.

Status anggota dapat berupa:

```text
Calon Anggota
     ↓
Menunggu Verifikasi
     ↓
Aktif
```

---

# 26. Registration Verification

Sekretaris/Bendahara dapat memproses calon anggota.

Informasi:

* Data pendaftar.
* Biodata.
* Dokumen.
* Status verifikasi.
* Status Simpanan Pokok.
* Catatan verifikasi.

Flow:

```text
Registration
     ↓
Review
     ↓
Physical Verification
     ↓
Payment Confirmation
     ↓
Approve
     ↓
Active Member
```

---

# 27. Loan Management Dashboard

Admin dapat melihat seluruh pinjaman.

Data:

* Nomor pinjaman.
* Nama anggota.
* Nominal.
* Tenor.
* Periode aktif.
* Angsuran.
* Sisa kewajiban.
* Status.
* Biaya administrasi.
* Riwayat perpanjangan.

Filter berdasarkan:

* Status.
* Periode.
* Anggota.
* Tanggal.
* Nominal.

---

# 28. Transaction Management

Semua transaksi keuangan dicatat secara terstruktur.

Data transaksi:

```text
Transaction ID
Date
Type
Category
Amount
Member
Description
Created By
Status
```

Transaksi harus dapat ditelusuri kembali.

---

# 29. Reporting

Sistem menyediakan laporan untuk pengurus dan pengawas.

Jenis laporan:

* Laporan anggota.
* Laporan simpanan.
* Laporan pinjaman.
* Laporan pembayaran angsuran.
* Laporan pemasukan.
* Laporan pengeluaran.
* Laporan kas.
* Laporan aset.
* Laporan aktivitas.

Laporan harus dapat difilter berdasarkan periode.

---

# 30. Pengawas Monitoring

Pengawas mendapatkan dashboard khusus dengan akses read-only.

Fokus:

```text
Monitoring
   ↓
Financial Overview
   ↓
Member Overview
   ↓
Loan Overview
   ↓
Transaction Overview
   ↓
Reports
```

Pengawas tidak dapat mengubah data.

---

# 31. Audit Trail

Sistem mencatat aktivitas penting yang dilakukan pengurus.

Contoh:

```text
User
Action
Module
Target
Timestamp
Previous Value
New Value
```

Aktivitas yang dapat dicatat:

* Membuat data.
* Mengubah data.
* Menghapus data.
* Mengubah status.
* Menyetujui anggota.
* Menyetujui pinjaman.
* Mencatat pembayaran.
* Mencatat transaksi.

Tujuan:

> Menjaga transparansi dan membantu proses audit.

---

# 32. Notification

Sistem dapat memberikan notifikasi untuk aktivitas penting.

Contoh:

### Member

* Registrasi berhasil.
* Registrasi diverifikasi.
* Akun aktif.
* Pengajuan pinjaman diterima.
* Pengajuan pinjaman diproses.
* Pinjaman disetujui.
* Pinjaman dicairkan.
* Pembayaran tercatat.
* Periode pinjaman diperpanjang.
* Pinjaman lunas.

### Admin

* Pendaftaran baru.
* Pengajuan pinjaman baru.
* Pembayaran baru.
* Periode pinjaman berakhir.
* Pinjaman membutuhkan perpanjangan.

---

# 33. Search & Filtering

Data yang berjumlah besar harus memiliki:

* Search.
* Filter.
* Sorting.
* Pagination.

Minimal diterapkan pada:

* Member.
* Loan.
* Transaction.
* Savings.
* Reports.

---

# 34. Core User Flow

## 34.1 Registration Flow

```text
Public Website
      ↓
Register
      ↓
Biodata
      ↓
Submit
      ↓
Offline Verification
      ↓
Pay Simpanan Pokok
      ↓
Admin Confirmation
      ↓
Account Activated
      ↓
Member Dashboard
```

---

## 34.2 Savings Flow

```text
Member
   ↓
Simpanan
   ↓
View Balance
   ↓
View History
   ↓
Monthly Payment
   ↓
Payment Recorded
```

---

## 34.3 Loan Flow

```text
Member
   ↓
Ajukan Pinjaman
   ↓
Secretary Review
   ↓
Financial Review
   ↓
Approval
   ↓
Disbursement
   ↓
Loan Active
   ↓
Installment Payment
   ↓
Fully Paid?
   ├── YES → Lunas
   │
   └── NO
        ↓
   Extend 3 Months
        ↓
   Admin Fee Rp30.000
        ↓
   New Period
        ↓
   Continue Payment
```

---

# 35. Loan Extension Flow

```text
Periode Aktif
      ↓
Periode Berakhir
      ↓
Check Outstanding Balance
      ↓
┌─────────────────────┐
│ Sudah Lunas?         │
└─────────────────────┘
      ↓
 YES ─────────→ LUNAS

 NO
 ↓
Perpanjangan 3 Bulan
 ↓
Biaya Administrasi
Rp30.000
 ↓
Periode Baru
 ↓
Pembayaran Berlanjut
```

Perpanjangan tidak dianggap sebagai denda.

---

# 36. Financial Business Rules

| Komponen                    | Ketentuan                 |
| --------------------------- | ------------------------- |
| Simpanan Pokok              | Rp1.000.000               |
| Frekuensi Simpanan Pokok    | Satu kali                 |
| Simpanan Wajib              | Rp5.000/bulan             |
| Biaya Administrasi Pinjaman | Rp30.000/3 bulan          |
| Denda Keterlambatan         | Tidak ada                 |
| Perpanjangan                | 3 bulan                   |
| Biaya Perpanjangan          | Rp30.000/periode 3 bulan  |
| Pendapatan Administrasi     | Masuk pendapatan koperasi |
| Batas Perpanjangan          | Sampai pinjaman lunas     |

---

# 37. Status System

## Member Status

```text
Calon Anggota
Menunggu Verifikasi
Aktif
Tidak Aktif
```

## Loan Status

```text
Diajukan
Diproses
Disetujui
Dicairkan
Berjalan
Diperpanjang
Lunas
```

## Payment Status

```text
Menunggu
Tercatat
Dikonfirmasi
```

---

# 38. Public vs Member Experience

### Public

Fokus:

```text
Learn
   ↓
Understand
   ↓
Trust
   ↓
Register
```

### Member

Fokus:

```text
Monitor
   ↓
Transact
   ↓
Manage
   ↓
Understand
```

### Admin

Fokus:

```text
Monitor
   ↓
Manage
   ↓
Verify
   ↓
Record
   ↓
Report
```

### Pengawas

Fokus:

```text
Observe
   ↓
Analyze
   ↓
Audit
```

---

# 39. UX Principles

Sistem harus mengikuti prinsip:

### Clarity

Informasi finansial harus mudah dipahami.

### Transparency

Status transaksi dan pinjaman harus jelas.

### Efficiency

Aktivitas administrasi harus membutuhkan langkah seminimal mungkin.

### Consistency

Komponen dan pola interaksi harus konsisten.

### Error Prevention

Sistem harus membantu mencegah kesalahan input.

### Feedback

Setiap aksi penting harus memberikan feedback.

### Trust

Data finansial harus disajikan secara profesional dan meyakinkan.

---

# 40. Visual & Design Direction

Sistem menggunakan pendekatan:

> **Modern Cooperative Finance + Premium Financial Dashboard**

Karakter visual:

* Professional
* Modern
* Clean
* Trustworthy
* Premium
* Friendly
* Structured
* Aesthetic
* Eye-catching
* Easy to understand

Jangan membuat sistem terlihat seperti:

* Template admin generik.
* Dashboard perbankan lama.
* Sistem pemerintahan yang kaku.
* SaaS dashboard berlebihan.
* Interface yang terlalu penuh card.
* UI dengan terlalu banyak gradient.
* Glassmorphism berlebihan.
* Neon/cyberpunk.

Visual harus terasa seperti produk finansial modern yang benar-benar siap digunakan.

---

# 41. Design Philosophy

Visual hierarchy harus membantu pengguna memahami:

```text
Apa kondisi saya?
      ↓
Apa yang berubah?
      ↓
Apa yang harus saya lakukan?
      ↓
Apa hasil dari tindakan saya?
```

Untuk data finansial:

```text
Value
  ↓
Context
  ↓
Trend
  ↓
Action
```

Jangan menampilkan angka tanpa konteks.

---

# 42. Dashboard Design

Dashboard tidak boleh hanya berupa:

```text
Card
Card
Card
Card
```

Gunakan kombinasi:

* Summary
* Charts
* Tables
* Timeline
* Progress
* Activity
* Contextual actions

Contoh:

```text
Financial Overview

Total Assets
        ↓
Cash + Savings + Receivables

        ↓

Cash Flow Chart

        ↓

Savings / Loan Trends

        ↓

Recent Transactions
```

---

# 43. Financial Data Visualization

Gunakan visualisasi yang mudah dibaca.

Contoh:

### Line Chart

Untuk:

* Pertumbuhan simpanan.
* Pertumbuhan anggota.

### Bar Chart

Untuk:

* Pemasukan vs pengeluaran.
* Pinjaman berdasarkan periode.

### Donut / Distribution Chart

Untuk:

* Status pinjaman.
* Komposisi aset.

### Timeline

Untuk:

* Riwayat transaksi.
* Riwayat pembayaran.
* Riwayat perpanjangan.

Hindari visualisasi yang dekoratif tetapi tidak memberikan informasi.

---

# 44. Loan Visualization

Status pinjaman harus mudah dipahami secara visual.

Contoh:

```text
Pinjaman
Rp10.000.000

██████████████░░░░░░
70% Terbayar

Rp3.000.000
Sisa Kewajiban

Periode:
Bulan 7–9

Status:
Diperpanjang
```

Untuk pinjaman yang diperpanjang, sistem harus menjelaskan:

```text
Periode 1
Bulan 1–3
Admin Rp30.000

        ↓

Perpanjangan

        ↓

Periode 2
Bulan 4–6
Admin Rp30.000
```

---

# 45. Responsive Design

Sistem harus mendukung:

```text
Mobile
Tablet
Desktop
```

Desktop:

* Dashboard luas.
* Data table.
* Analytics.
* Sidebar navigation.

Tablet:

* Sidebar dapat disederhanakan.
* Grid menyesuaikan.

Mobile:

* Fokus pada informasi utama.
* Table dapat berubah menjadi list/card yang lebih mudah dibaca.
* Navigation menggunakan mobile navigation.
* Form menggunakan layout satu kolom.
* CTA utama tetap mudah dijangkau.

Jangan sekadar mengecilkan desktop layout.

---

# 46. Accessibility

Sistem harus mempertahankan:

* Semantic HTML.
* Keyboard navigation.
* Visible focus state.
* Accessible form labels.
* Sufficient contrast.
* Clear error message.
* Readable typography.
* Touch-friendly interaction.
* Reduced motion support.

Visual tidak boleh mengurangi usability.

---

# 47. Technical Scope

Sistem dirancang sebagai aplikasi web dengan arsitektur yang dapat mendukung:

* Public website.
* Member dashboard.
* Admin dashboard.
* Role-based access.
* Financial management.
* Reporting.
* Audit trail.

Teknologi implementasi dapat mengikuti architecture.md.

PRD ini mendefinisikan **product behavior**, bukan keputusan teknis implementasi detail.

---

# 48. Non-Functional Requirements

## Performance

* Dashboard harus dapat dimuat secara efisien.
* List data menggunakan pagination.
* Chart tidak boleh membebani halaman secara berlebihan.
* Asset harus dioptimalkan.

## Security

* Role-based access control.
* Authentication.
* Authorization.
* Validasi input.
* Proteksi data finansial.
* Audit trail.
* Session management.

## Accuracy

Perhitungan harus akurat untuk:

* Simpanan.
* Angsuran.
* Periode.
* Sisa pinjaman.
* Biaya administrasi.
* Cash flow.
* Total aset.

## Usability

Pengguna harus dapat memahami status transaksi tanpa membutuhkan penjelasan teknis.

---

# 49. Error Handling

Sistem harus memberikan feedback yang jelas ketika terjadi:

* Input tidak valid.
* Data belum lengkap.
* Transaksi gagal.
* Pembayaran belum dikonfirmasi.
* Pengajuan belum dapat diproses.
* User tidak memiliki permission.
* Data tidak ditemukan.

Pesan error harus menjelaskan:

```text
Apa yang terjadi?
+
Apa yang harus dilakukan?
```

Hindari error message teknis yang tidak dipahami pengguna.

---

# 50. Empty States

Empty state harus informatif.

Contoh:

### Belum Ada Pinjaman

```text
Belum ada pinjaman aktif.

Ajukan pinjaman ketika Anda membutuhkan
dukungan finansial dari koperasi.
```

### Belum Ada Transaksi

```text
Belum ada transaksi yang tercatat.
```

### Belum Ada Riwayat

```text
Riwayat akan muncul setelah transaksi dilakukan.
```

Empty state tidak boleh terasa seperti halaman rusak.

---

# 51. Confirmation & Destructive Actions

Aksi penting harus memiliki confirmation.

Contoh:

* Menghapus data.
* Mengubah status.
* Menolak pengajuan.
* Membatalkan transaksi.

Informasi confirmation harus menjelaskan konsekuensi.

---

# 52. Notification & Feedback Principle

Setiap aksi penting harus memiliki feedback.

Contoh:

```text
Submit
 ↓
Processing
 ↓
Success
```

atau:

```text
Submit
 ↓
Validation Error
 ↓
User Correction
```

Feedback harus muncul dekat dengan konteks aksi.

---

# 53. Core Product Flow

Keseluruhan sistem:

```text
PUBLIC
  ↓
Company Profile
  ↓
Registration
  ↓
Verification
  ↓
Member
  ↓
Savings
  ↓
Loan
  ↓
Payment
  ↓
Extension if Needed
  ↓
Loan Completion
  ↓
Financial Records
  ↓
Reports
  ↓
Monitoring
```

---

# 54. Complete System Flow

```text
                    PUBLIC
                      │
                      ▼
              Company Profile
                      │
                      ▼
                 Registration
                      │
                      ▼
                  Biodata
                      │
                      ▼
            Offline Verification
                      │
                      ▼
          Simpanan Pokok Rp1.000.000
                      │
                      ▼
             Account Activated
                      │
                      ▼
               MEMBER DASHBOARD
                      │
          ┌───────────┴───────────┐
          ▼                       ▼
      SIMPANAN                 PINJAMAN
          │                       │
          ▼                       ▼
     Monthly Saving         Loan Application
          │                       │
          ▼                       ▼
      Transaction           Administration
                                  │
                                  ▼
                              Approval
                                  │
                                  ▼
                              Disbursement
                                  │
                                  ▼
                              Installment
                                  │
                     ┌────────────┴────────────┐
                     ▼                         ▼
                  LUNAS                  BELUM LUNAS
                     │                         │
                     │                         ▼
                     │                 Extension 3 Months
                     │                         │
                     │                 Admin Rp30.000
                     │                         │
                     │                         ▼
                     │                  New Loan Period
                     │                         │
                     └────────────┬────────────┘
                                  ▼
                         FINANCIAL RECORDS
                                  │
                                  ▼
                         REPORT & ANALYTICS
                                  │
                         ┌────────┴────────┐
                         ▼                 ▼
                       KETUA           PENGAWAS
```

---

# 55. Design Asset Direction

Aset visual harus mendukung kesan koperasi modern dan profesional.

Aset yang dapat digunakan:

* Cooperative logo.
* Financial illustrations.
* Member illustrations.
* Saving illustrations.
* Loan illustrations.
* Transaction illustrations.
* Dashboard decorative assets.
* Empty-state illustrations.
* Status illustrations.
* Icons.
* Data visualization elements.

Aset tidak boleh terasa seperti stock illustration generik.

Gunakan visual yang:

* Consistent.
* Minimal.
* Premium.
* Relevant terhadap konteks koperasi.
* Memiliki visual language yang sama.

---

# 56. Component Direction

Komponen utama:

### Navigation

* Public Navbar
* Member Navbar
* Admin Sidebar
* Mobile Navigation
* User Profile Dropdown

### Form

* Input
* Select
* Date Picker
* Currency Input
* File Upload
* Search
* Filter

### Data

* Data Table
* Stat Card
* Chart
* Transaction List
* Timeline
* Progress
* Status Badge

### Feedback

* Toast
* Modal
* Confirmation
* Alert
* Empty State
* Loading State
* Error State

### Financial

* Balance Card
* Savings Summary
* Loan Summary
* Payment Schedule
* Loan Progress
* Cash Flow
* Asset Breakdown

---

# 57. Interaction Principles

User harus selalu memahami:

```text
Apa yang bisa diklik?
Apa yang sedang terjadi?
Apa yang baru saja berubah?
Apa yang harus dilakukan selanjutnya?
```

Primary action harus terlihat jelas.

Secondary action harus lebih tenang.

Dangerous action harus memiliki visual distinction.

---

# 58. Microinteraction

Gunakan microinteraction secara terukur untuk:

* Button hover.
* Form validation.
* Successful payment.
* Status changes.
* Loan approval.
* Registration verification.
* Dropdown.
* Modal.
* Chart interaction.
* Table filtering.
* Navigation.

Animasi tidak boleh mengganggu pekerjaan administratif.

---

# 59. Motion Direction

Motion harus:

* Smooth.
* Professional.
* Subtle.
* Responsive.
* Purposeful.

Gunakan animasi untuk:

```text
Navigation
Feedback
Transition
Data reveal
Progress
```

Hindari:

* Excessive animation.
* Random floating elements.
* Excessive parallax pada dashboard.
* Animasi pada setiap card.
* Motion yang memperlambat pekerjaan admin.

Landing page dapat memiliki motion lebih ekspresif dibandingkan dashboard.

---

# 60. Design Decision Rule

Ketika memilih antara:

**Visual effect**

dan

**Information clarity**

pilih information clarity.

Ketika memilih antara:

**More decoration**

dan

**Better hierarchy**

pilih better hierarchy.

Ketika memilih antara:

**Complex interaction**

dan

**Faster workflow**

pilih faster workflow.

Ketika memilih antara:

**Generic dashboard pattern**

dan

**Purpose-built financial experience**

pilih purpose-built financial experience.

---

# 61. Product Principles

Sistem Informasi Koperasi harus selalu mempertahankan:

> **Professionalism**

Informasi finansial harus terasa serius dan terpercaya.

> **Transparency**

Status dan transaksi harus dapat dipahami.

> **Simplicity**

Proses kompleks harus dibuat sederhana bagi pengguna.

> **Consistency**

Semua halaman menggunakan pola desain yang konsisten.

> **Accuracy**

Informasi finansial dan periode harus akurat.

> **Accessibility**

Sistem dapat digunakan oleh berbagai tipe pengguna.

---

# 62. Definition of Done

Fitur dianggap selesai apabila:

* Sesuai dengan PRD.
* Role permission berjalan.
* Data dapat diproses dengan benar.
* Validasi berjalan.
* Status berubah sesuai flow.
* Perhitungan finansial benar.
* Responsive.
* Accessible.
* Loading state tersedia.
* Error state tersedia.
* Empty state tersedia.
* Feedback tersedia.
* Tidak merusak fitur lain.
* UI konsisten dengan design system.

---

# 63. Source of Truth

Dokumentasi sistem terdiri dari:

```text
PRD.md
   ↓
Product Requirements
   ↓
design.md
   ↓
Visual & UX Rules
   ↓
architecture.md
   ↓
Technical Implementation
```

**PRD.md** menentukan:

* Apa yang harus dilakukan sistem.
* Siapa yang dapat melakukan sesuatu.
* Bagaimana proses bisnis berjalan.
* Business rules.
* User flow.
* Status.
* Data yang dibutuhkan.

**design.md** menentukan:

* Bagaimana sistem terlihat.
* Bagaimana sistem terasa.
* Visual identity.
* UX.
* Interaction.
* Motion.

**architecture.md** menentukan:

* Bagaimana sistem diimplementasikan.
* Struktur aplikasi.
* Komponen.
* Data architecture.
* Technical rules.

Jika terjadi konflik:

```text
PRD
 ↓
Product behavior

design.md
 ↓
Visual / UX

architecture.md
 ↓
Technical implementation
```

Jangan mengubah business rule tanpa instruksi.

Jangan menambahkan fitur yang tidak terdapat dalam requirement.

Jangan mengubah alur pinjaman tanpa alasan bisnis yang jelas.

**Khusus pinjaman:**

> **Tidak ada denda keterlambatan.**

Jika pinjaman belum lunas pada akhir periode:

> **Periode diperpanjang 3 bulan dan dikenakan biaya administrasi Rp30.000 untuk periode baru tersebut.**

Proses dapat berulang sampai pinjaman lunas.
