# Dokumentasi Arsitektur Database: `Migrantcare` (PostgreSQL)

> **Koperasi Konsumen Desa Peduli Buruh Migran Indramayu**  
> **Database Engine**: PostgreSQL 14+  
> **Nama Database**: `Migrantcare`  
> **Backend Framework**: Laravel 10 (PHP 8.2+)  
> **Status**: Dokumen Spesifikasi Resmi Skema & Relasi Database (Single Source of Truth)

---

## 1. Konfigurasi Lingkungan (`api/.env`)

Konfigurasi koneksi PostgreSQL pada file [api/.env](file:///c:/TUGAS/Semester%205/OpsiProyek1/api/.env):

```env
DB_CONNECTION=pgsql
DB_HOST=127.0.0.1
DB_PORT=5432
DB_DATABASE=Migrantcare
DB_USERNAME=postgres
DB_PASSWORD=your_password_here
```

---

## 2. Diagram Hubungan Entitas (Entity-Relationship Diagram)

```mermaid
erDiagram
    users ||--o| members : "memiliki profil"
    users ||--o| officers : "memiliki jabatan kepengurusan"
    users ||--o{ officers : "mengangkat/membuat akun"
    members ||--o| officers : "dapat diangkat menjadi"
    users ||--o{ audit_logs : "mencatat aktivitas"
    
    members ||--o{ savings_transactions : "mencatat setoran"
    members ||--o{ loans : "mengajukan pinjaman"
    members ||--o{ installment_payments : "mengirim bukti bayar"
    
    loans ||--|{ loan_periods : "terbagi dalam siklus 3 bulan"
    loans ||--|{ loan_installments : "memiliki jadwal cicilan"
    loans ||--o{ installment_payments : "menerima pembayaran"
    
    cash_transactions }o--o| loans : "terkait pencairan/cicilan"
    cash_transactions }o--o| savings_transactions : "terkait setoran simpanan"
    cash_transactions }o--o| installment_payments : "terkait verifikasi bayar"
    
    inventory_items }o--|| users : "dikelola oleh"
    cms_branding }o--|| users : "diperbarui oleh"
    cms_hero }o--|| users : "diperbarui oleh"
    cms_about }o--|| users : "diperbarui oleh"
    cms_about ||--|{ cms_about_missions : "memiliki butir misi"
    cms_services }o--|| users : "dikelola oleh"
    cms_gallery_activities }o--o| users : "diunggah oleh"
    cms_contact_info }o--|| users : "diperbarui oleh"
    cms_faqs }o--o| users : "dikelola oleh"
    cms_contents }o--|| users : "diperbarui oleh"

    users {
        bigint id PK
        string name
        string username UK "Username login unik"
        string email UK
        string phone UK
        string password
        enum role "ketua, bendahara, sekretaris, pengawas, anggota, calon_anggota"
        string avatar_url
        boolean is_active "Status akun aktif/nonaktif"
        boolean must_change_password "Wajib ganti password awal"
        string initial_password_hint "Catatan password awal untuk serah terima"
    }

    officers {
        bigint id PK
        bigint user_id FK, UK
        bigint member_id FK "Opsional jika dari anggota"
        string position_title "e.g. Ketua Pengurus, Bendahara Kas"
        enum role "ketua, sekretaris, bendahara, pengawas"
        string role_tag "Label peran struktur e.g. Pimpinan Eksekutif"
        text duty "Tupoksi / rincian tugas"
        string sk_number "Nomor SK Pengangkatan"
        integer term_start_year "e.g. 2023"
        integer term_end_year "e.g. 2028"
        string badge_color "Warna tag badge UI"
        string avatar_url "Foto pengurus"
        integer display_order "Urutan tampil di landing page"
        boolean is_public_displayed "Tampil di landing page"
        enum status "ACTIVE, INACTIVE, DEMISIONER"
        bigint appointed_by_user_id FK "Ketua/Superadmin pembuat"
        date appointed_at
    }

    members {
        bigint id PK
        bigint user_id FK, UK
        string member_number UK "e.g. AGT-2024-001"
        string full_name
        char nik "16 digit UK"
        enum gender "Laki-laki, Perempuan, Lainnya"
        string ktp_image_url
        enum status "PENDING_VERIFICATION, PAYMENT_PENDING, ACTIVE, INACTIVE"
        boolean simpanan_pokok_paid
        decimal simpanan_pokok_paid_amount "500.000 / 1.000.000"
        enum simpanan_pokok_status "UNPAID, PARTIAL_500K, PAID_FULL"
        boolean is_loan_feature_unlocked "TRUE jika >= 500rb"
        boolean is_legacy_member "Data lama mitra"
    }

    savings_transactions {
        bigint id PK
        string reference_number UK "SP-xxx, SW-xxx"
        bigint member_id FK
        enum type "POKOK, WAJIB"
        decimal amount
        enum source "KAS_TUNAI, BANK"
        date transaction_date
        bigint recorded_by_user_id FK
    }

    loans {
        bigint id PK
        string loan_number UK "PJM-2026-001"
        bigint member_id FK
        decimal principal_amount
        integer tenor_months "3, 6, 9, 12"
        enum status "SUBMITTED, VERIFIED_BENDAHARA, APPROVED_KETUA, ACTIVE, EXTENDED, PAID_OFF, REJECTED"
        decimal monthly_installment
        decimal remaining_balance
        decimal paid_balance
        enum fund_source "KAS_TUNAI, BANK"
        bigint bendahara_verified_by FK
        bigint ketua_approved_by FK
        bigint disbursed_by FK
    }

    loan_periods {
        bigint id PK
        bigint loan_id FK
        integer period_number "1, 2, 3..."
        decimal admin_fee_amount "Flat Rp30.000 (Nihil Denda)"
        boolean admin_fee_paid
        enum status "ACTIVE, COMPLETED, EXTENDED"
    }

    loan_installments {
        bigint id PK
        bigint loan_id FK
        integer month_number "1..tenor"
        date due_date
        decimal amount
        decimal paid_amount
        enum status "UPCOMING, DUE, PAID, OVERDUE"
    }

    installment_payments {
        bigint id PK
        string payment_number UK "BYR-xxx"
        bigint loan_id FK
        bigint member_id FK
        decimal amount
        enum method "QRIS, BANK_TRANSFER, TUNAI"
        string proof_image_url
        enum status "PENDING_VERIFIKASI, TERVERIFIKASI, DITOLAK"
        bigint verified_by_user_id FK
    }

    cash_transactions {
        bigint id PK
        string reference_number UK "CSH-xxx"
        enum type "INCOME, EXPENSE"
        enum category "Buku Kas & Biaya Operasional"
        decimal amount
        enum source "KAS_TUNAI, BANK"
        string recipient_or_vendor "Penerima biaya operasional"
        text description
        bigint recorded_by_user_id FK
    }

    inventory_items {
        bigint id PK
        string item_code UK "INV-xxx, AST-xxx"
        string name
        enum category "ELEKTRONIK, FURNITUR, KENDARAAN, PERLENGKAPAN_KANTOR, LAINNYA"
        integer quantity
        string unit "Unit, Pcs, Set, Buah"
        enum condition "BAIK, RUSAK_RINGAN, RUSAK_BERAT, HILANG"
        decimal purchase_price
        date purchase_date
        string location
        string pic
    }

    cms_branding {
        bigint id PK
        string logo_url "URL Logo Navbar"
        string site_title "Nama Web Koperasi"
        string tagline "Slogan Brand"
        bigint updated_by_user_id FK
    }

    cms_hero {
        bigint id PK
        string badge
        string title_line1
        string title_highlight
        string title_line2
        text description
        string cta_text
        string image_url "Foto Hero Section"
        string member_count_badge
        string tagline_badge
        boolean is_active
        bigint updated_by_user_id FK
    }

    cms_about {
        bigint id PK
        string badge
        string headline
        text description
        string image_url "Foto Tim/Kantor Tentang"
        string image_caption
        string legal_number "Akta Notaris"
        string legal_date "Tanggal Pendirian"
        string jurisdiction "Kedudukan Hukum"
        string foundation_principle "Asas Gotong Royong"
        text vision "Visi Koperasi"
        boolean is_active
        bigint updated_by_user_id FK
    }

    cms_about_missions {
        bigint id PK
        bigint about_id FK
        integer mission_order
        string num_label "01..04"
        string title
        text description
        string tag
        boolean is_active
    }

    cms_services {
        bigint id PK
        string code UK "simpan-pinjam, sembako, dll"
        string tag "Layanan Finansial Mikro, dll"
        string title
        text description
        jsonb points "Array poin keunggulan"
        string footer_note
        integer order_index
        boolean is_active
        bigint updated_by_user_id FK
    }

    cms_gallery_activities {
        bigint id PK
        string title "Judul kegiatan universal"
        string date "Tanggal kegiatan"
        string location "Lokasi kegiatan"
        string image_url "URL Foto Dokumentasi"
        text description "Opsional (Clean Mode)"
        boolean is_featured
        integer order_index
        boolean is_active
        bigint created_by_user_id FK
    }

    cms_contact_info {
        bigint id PK
        text address
        string phone
        string whatsapp
        string email
        string operating_hours
        text google_maps_url
        boolean is_active
        bigint updated_by_user_id FK
    }

    cms_faqs {
        bigint id PK
        text question
        text answer
        integer order_index
        boolean is_active
    }

    cms_contents {
        bigint id PK
        string section_key UK
        jsonb content_payload "Flexible JSON Cache"
        bigint updated_by_user_id FK
    }

    audit_logs {
        bigint id PK
        timestamp timestamp
        bigint user_id FK
        string user_name
        string user_role
        enum action "CREATE, UPDATE, DELETE, VERIFY, APPROVE, DISBURSE, EXTEND"
        enum module "ANGGOTA, SIMPANAN, PINJAMAN, KAS, INVENTARIS, CMS, PENGATURAN"
        string entity_id
        text description
    }
```

---

## 3. Rincian Kamus Data (Data Dictionary)

### 3.1. Tabel `users`
Menyimpan akun otentikasi login untuk seluruh pengguna sistem koperasi (RBAC).

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `name` | `VARCHAR(255)` | NOT NULL | - | Nama lengkap pengguna |
| `username` | `VARCHAR(100)` | NOT NULL | - | Username unik otentikasi login (UNIQUE) |
| `email` | `VARCHAR(255)` | NOT NULL | - | Email login (UNIQUE) |
| `phone` | `VARCHAR(30)` | NOT NULL | - | Nomor WhatsApp / Telepon aktif (UNIQUE) |
| `password` | `VARCHAR(255)` | NOT NULL | - | Hashed password (Bcrypt/Argon2) |
| `role` | `user_role_enum` | NOT NULL | `'calon_anggota'` | `'ketua'`, `'bendahara'`, `'sekretaris'`, `'pengawas'`, `'anggota'`, `'calon_anggota'` |
| `avatar_url` | `VARCHAR(500)` | NULL | NULL | URL foto profil |
| `is_active` | `BOOLEAN` | NOT NULL | `TRUE` | Status akun aktif/nonaktif |
| `must_change_password` | `BOOLEAN` | NOT NULL | `FALSE` | Wajib ganti password awal saat login pertama kali |
| `initial_password_hint` | `VARCHAR(255)` | NULL | NULL | Catatan password awal sementara untuk serah terima akun |
| `remember_token` | `VARCHAR(100)` | NULL | NULL | Token Remember Me Laravel |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu registrasi |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembaruan profil |

---

### 3.2. Tabel `members`
Menyimpan profil fisik, nomor keanggotaan, verifikasi KTP, dan hak akses pinjaman anggota koperasi.

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `user_id` | `BIGINT` | NOT NULL | - | Relasi ke `users.id` (UNIQUE) |
| `member_number` | `VARCHAR(50)` | NOT NULL | - | Nomor Anggota Resmi (`AGT-2024-001`, `AGT-LAMA-001`) (UNIQUE) |
| `full_name` | `VARCHAR(255)` | NOT NULL | - | Nama lengkap sesuai KTP |
| `nik` | `CHAR(16)` | NOT NULL | - | 16 digit Nomor Induk Kependudukan (UNIQUE) |
| `email` | `VARCHAR(255)` | NOT NULL | - | Email kontak anggota |
| `phone` | `VARCHAR(30)` | NOT NULL | - | Nomor kontak WhatsApp anggota |
| `address` | `TEXT` | NOT NULL | - | Alamat domisili lengkap |
| `occupation` | `VARCHAR(100)` | NOT NULL | - | Pekerjaan (e.g. PMI Purna, Wiraswasta) |
| `birth_date` | `DATE` | NOT NULL | - | Tanggal lahir |
| `birth_place` | `VARCHAR(100)` | NOT NULL | - | Tempat lahir |
| `gender` | `gender_enum` | NOT NULL | `'Laki-laki'` | **Revisi Mitra**: `'Laki-laki'`, `'Perempuan'`, `'Lainnya'` |
| `ktp_image_url` | `VARCHAR(500)` | NULL | NULL | **Revisi Mitra**: URL/path berkas foto KTP |
| `status` | `member_status_enum` | NOT NULL | `'PENDING_VERIFICATION'` | `'PENDING_VERIFICATION'`, `'PAYMENT_PENDING'`, `'ACTIVE'`, `'INACTIVE'` |
| `registration_date` | `DATE` | NOT NULL | `CURRENT_DATE` | Tanggal pendaftaran online |
| `verified_at` | `TIMESTAMP` | NULL | NULL | Tanggal verifikasi fisik oleh Sekretaris |
| `verified_by_user_id` | `BIGINT` | NULL | NULL | Relasi ke `users.id` (Sekretaris) |
| `activated_at` | `TIMESTAMP` | NULL | NULL | Tanggal status keanggotaan menjadi aktif |
| `simpanan_pokok_paid` | `BOOLEAN` | NOT NULL | `FALSE` | Status pembayaran Simpanan Pokok (minimal 500rb) |
| `simpanan_pokok_paid_at` | `TIMESTAMP` | NULL | NULL | Waktu pembayaran simpanan pokok pertama |
| `simpanan_pokok_receipt_number` | `VARCHAR(50)` | NULL | NULL | Nomor kuitansi setoran simpanan pokok |
| `simpanan_pokok_paid_amount` | `DECIMAL(12,2)` | NOT NULL | `0.00` | Akumulasi Simpanan Pokok (0, 500.000, 1.000.000) |
| `simpanan_pokok_status` | `simpanan_pokok_status_enum` | NOT NULL | `'UNPAID'` | `'UNPAID'`, `'PARTIAL_500K'`, `'PAID_FULL'` |
| `is_loan_feature_unlocked` | `BOOLEAN` | NOT NULL | `FALSE` | **Aturan Khusus Mitra**: Langsung `TRUE` saat setoran mencapai minimal **Rp500.000** |
| `is_legacy_member` | `BOOLEAN` | NOT NULL | `FALSE` | Flag data anggota sebelum sistem dibuat |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp buat data |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pembaruan |

---

### 3.3. Tabel `savings_transactions`
Buku mutasi setoran Simpanan Pokok dan Simpanan Wajib rutin (kelipatan Rp5.000).

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `reference_number` | `VARCHAR(50)` | NOT NULL | - | Nomor Referensi Kuitansi (`SP-2026-001`, `SW-2026-001`) (UNIQUE) |
| `member_id` | `BIGINT` | NOT NULL | - | Relasi ke `members.id` |
| `type` | `savings_type_enum` | NOT NULL | - | `'POKOK'` (Maks Rp1.000.000) atau `'WAJIB'` (@Rp5.000/bln) |
| `amount` | `DECIMAL(12,2)` | NOT NULL | - | Nominal setoran |
| `transaction_date` | `DATE` | NOT NULL | `CURRENT_DATE` | Tanggal transaksi |
| `source` | `cash_source_enum` | NOT NULL | `'KAS_TUNAI'` | `'KAS_TUNAI'` atau `'BANK'` |
| `recorded_by_user_id` | `BIGINT` | NOT NULL | - | Relasi ke `users.id` (Bendahara) |
| `notes` | `TEXT` | NULL | NULL | Catatan setoran |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pencatatan |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pembaruan |

---

### 3.4. Tabel `loans`
Pencatatan pengajuan pinjaman anggota, alur verifikasi dua tahap (*Dual Approval*), dan saldo pinjaman.

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `loan_number` | `VARCHAR(50)` | NOT NULL | - | Kode Pengajuan Pinjaman (`PJM-2026-001`) (UNIQUE) |
| `member_id` | `BIGINT` | NOT NULL | - | Relasi ke `members.id` |
| `principal_amount` | `DECIMAL(12,2)` | NOT NULL | - | Pokok pinjaman |
| `tenor_months` | `INTEGER` | NOT NULL | - | Tenor pengajuan (3, 6, 9, 12 bulan) |
| `purpose` | `TEXT` | NOT NULL | - | Tujuan pengajuan pinjaman |
| `status` | `loan_status_enum` | NOT NULL | `'SUBMITTED'` | `'SUBMITTED'`, `'REVIEWED'`, `'VERIFIED_BENDAHARA'`, `'APPROVED_KETUA'`, `'ACTIVE'`, `'EXTENDED'`, `'PAID_OFF'`, `'REJECTED'`, `'DEFAULTED'` |
| `monthly_installment` | `DECIMAL(12,2)` | NOT NULL | - | Angsuran pokok bulanan (`principal / tenor`) |
| `total_repayment` | `DECIMAL(12,2)` | NOT NULL | - | Pokok + total biaya admin periode |
| `total_admin_fees` | `DECIMAL(12,2)` | NOT NULL | - | Akumulasi biaya admin (Rp30.000 / siklus 3 bulan) |
| `remaining_balance` | `DECIMAL(12,2)` | NOT NULL | - | Sisa saldo pokok pinjaman belum lunas |
| `paid_balance` | `DECIMAL(12,2)` | NOT NULL | `0.00` | Akumulasi pokok pinjaman yang telah dilunasi |
| `application_date` | `DATE` | NOT NULL | `CURRENT_DATE` | Tanggal pengajuan |
| `bendahara_verified_at` | `TIMESTAMP` | NULL | NULL | **Tahap 1**: Waktu verifikasi likuiditas kas & anggota oleh Bendahara |
| `bendahara_verified_by` | `BIGINT` | NULL | NULL | Relasi ke `users.id` (Bendahara) |
| `bendahara_notes` | `TEXT` | NULL | NULL | Catatan evaluasi Bendahara |
| `ketua_approved_at` | `TIMESTAMP` | NULL | NULL | **Tahap 2**: Waktu persetujuan final oleh Ketua Koperasi |
| `ketua_approved_by` | `BIGINT` | NULL | NULL | Relasi ke `users.id` (Ketua) |
| `ketua_notes` | `TEXT` | NULL | NULL | Catatan persetujuan Ketua |
| `rejected_at` | `TIMESTAMP` | NULL | NULL | Waktu penolakan pengajuan |
| `rejected_by` | `BIGINT` | NULL | NULL | Relasi ke `users.id` yang menolak |
| `rejection_reason` | `TEXT` | NULL | NULL | Alasan penolakan pinjaman |
| `disbursed_at` | `TIMESTAMP` | NULL | NULL | Waktu pencairan dana pinjaman |
| `disbursed_by` | `BIGINT` | NULL | NULL | Relasi ke `users.id` (Bendahara pencair) |
| `fund_source` | `cash_source_enum` | NOT NULL | `'KAS_TUNAI'` | **Revisi Mitra**: Sumber dana pinjaman (`'KAS_TUNAI'` atau `'BANK'`) |
| `completed_at` | `TIMESTAMP` | NULL | NULL | Tanggal pinjaman lunas penuh |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp buat data |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pembaruan |

---

### 3.5. Tabel `loan_periods`
Manajemen siklus evaluasi 3 bulan pinjaman koperasi tanpa bunga bergulung dan tanpa denda.

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `loan_id` | `BIGINT` | NOT NULL | - | Relasi ke `loans.id` |
| `period_number` | `INTEGER` | NOT NULL | `1` | Nomor Periode (1, 2, 3...) |
| `start_date` | `DATE` | NOT NULL | - | Tanggal mulai siklus 3 bulan |
| `end_date` | `DATE` | NOT NULL | - | Tanggal akhir siklus 3 bulan |
| `admin_fee_amount` | `DECIMAL(12,2)` | NOT NULL | `30000.00` | Biaya Administrasi Flat Rp30.000 per periode |
| `admin_fee_paid` | `BOOLEAN` | NOT NULL | `FALSE` | Status pembayaran biaya admin periode |
| `admin_fee_paid_at` | `TIMESTAMP` | NULL | NULL | Waktu pelunasan biaya admin |
| `status` | `period_status_enum` | NOT NULL | `'ACTIVE'` | `'ACTIVE'`, `'COMPLETED'`, `'EXTENDED'` |
| `notes` | `TEXT` | NULL | NULL | Catatan evaluasi periode tanpa denda |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pencatatan |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pembaruan |

---

### 3.6. Tabel `loan_installments`
Jadwal angsuran bulanan pokok pinjaman.

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `loan_id` | `BIGINT` | NOT NULL | - | Relasi ke `loans.id` |
| `period_id` | `BIGINT` | NOT NULL | - | Relasi ke `loan_periods.id` |
| `month_number` | `INTEGER` | NOT NULL | - | Angsuran bulan ke (1, 2, 3...) |
| `due_date` | `DATE` | NOT NULL | - | Tanggal jatuh tempo angsuran |
| `amount` | `DECIMAL(12,2)` | NOT NULL | - | Nominal angsuran pokok terjadwal |
| `paid_amount` | `DECIMAL(12,2)` | NOT NULL | `0.00` | Nominal yang sudah dibayar |
| `paid_at` | `TIMESTAMP` | NULL | NULL | Waktu pelunasan angsuran |
| `status` | `installment_status_enum` | NOT NULL | `'UPCOMING'` | `'UPCOMING'`, `'DUE'`, `'PAID'`, `'OVERDUE'` |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp buat data |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pembaruan |

---

### 3.7. Tabel `installment_payments`
Manajemen bukti bayar angsuran anggota melalui QRIS dinamis, transfer rekening bank, atau kas tunai.

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `payment_number` | `VARCHAR(50)` | NOT NULL | - | Nomor Bukti Bayar (`BYR-2026-001`) (UNIQUE) |
| `loan_id` | `BIGINT` | NOT NULL | - | Relasi ke `loans.id` |
| `member_id` | `BIGINT` | NOT NULL | - | Relasi ke `members.id` |
| `amount` | `DECIMAL(12,2)` | NOT NULL | - | Nominal yang dibayarkan anggota |
| `method` | `payment_method_enum` | NOT NULL | - | `'QRIS'`, `'BANK_TRANSFER'`, `'TUNAI'` |
| `proof_image_url` | `VARCHAR(500)` | NULL | NULL | Path/URL unggahan bukti struk/screenshot QRIS |
| `status` | `payment_status_enum` | NOT NULL | `'PENDING_VERIFIKASI'` | `'PENDING_VERIFIKASI'`, `'TERVERIFIKASI'`, `'DITOLAK'` |
| `submitted_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pengiriman bukti bayar |
| `verified_at` | `TIMESTAMP` | NULL | NULL | Waktu verifikasi oleh Bendahara |
| `verified_by_user_id` | `BIGINT` | NULL | NULL | Relasi ke `users.id` (Bendahara) |
| `rejection_reason` | `TEXT` | NULL | NULL | Alasan jika bukti ditolak oleh Bendahara |
| `notes` | `TEXT` | NULL | NULL | Catatan tambahan |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pencatatan |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pembaruan |

---

### 3.8. Tabel `cash_transactions`
Buku Kas & Bank / Jurnal Umum. Menyimpan mutasi kas masuk (simpanan, admin fee, cicilan) dan kas keluar (pencairan pinjaman, biaya operasional mitra di luar anggota).

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `reference_number` | `VARCHAR(50)` | NOT NULL | - | Nomor Kuitansi Jurnal (`CSH-xxx`) (UNIQUE) |
| `type` | `cash_type_enum` | NOT NULL | - | `'INCOME'` (Penerimaan) atau `'EXPENSE'` (Pengeluaran) |
| `category` | `cash_category_enum` | NOT NULL | - | Kategori kas masuk / keluar operasional |
| `amount` | `DECIMAL(14,2)` | NOT NULL | - | Nominal transaksi (Rupiah) |
| `date` | `DATE` | NOT NULL | `CURRENT_DATE` | Tanggal pembukuan |
| `description` | `TEXT` | NOT NULL | - | Keterangan transaksi |
| `related_id` | `VARCHAR(100)` | NULL | NULL | ID dokumen terkait (`loan_id`, `savings_id`, `payment_id`) |
| `recorded_by_user_id` | `BIGINT` | NOT NULL | - | Relasi ke `users.id` (Bendahara pembuku) |
| `source` | `cash_source_enum` | NOT NULL | `'KAS_TUNAI'` | `'KAS_TUNAI'` atau `'BANK'` |
| `recipient_or_vendor` | `VARCHAR(255)` | NULL | NULL | **Revisi Mitra**: Penerima/vendor biaya operasional |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pencatatan |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pembaruan |

---

### 3.9. Tabel `inventory_items`
Pencatatan sarana kantor, perangkat teknologi, furniture, dan aset operasional fisik koperasi.

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `item_code` | `VARCHAR(50)` | NOT NULL | - | Kode Aset/Inventaris (`INV-001`, `AST-ELK-001`) (UNIQUE) |
| `name` | `VARCHAR(255)` | NOT NULL | - | Nama barang inventaris |
| `category` | `inventory_category_enum` | NOT NULL | - | `'ELEKTRONIK'`, `'FURNITUR'`, `'KENDARAAN'`, `'PERLENGKAPAN_KANTOR'`, `'LAINNYA'` |
| `quantity` | `INTEGER` | NOT NULL | `1` | Jumlah kuantitas barang |
| `unit` | `VARCHAR(50)` | NOT NULL | `'Unit'` | Satuan barang (`Unit`, `Pcs`, `Set`, `Buah`) |
| `condition` | `inventory_condition_enum` | NOT NULL | `'BAIK'` | `'BAIK'`, `'RUSAK_RINGAN'`, `'RUSAK_BERAT'`, `'HILANG'` |
| `purchase_price` | `DECIMAL(14,2)` | NOT NULL | `0.00` | Nilai perolehan/harga beli (Rupiah) |
| `purchase_date` | `DATE` | NOT NULL | - | Tanggal perolehan aset |
| `location` | `VARCHAR(255)` | NOT NULL | - | Lokasi penempatan barang (e.g. Ruang Sekretariat) |
| `pic` | `VARCHAR(255)` | NOT NULL | - | Penanggung jawab barang (PIC) |
| `notes` | `TEXT` | NULL | NULL | Keterangan kondisi / spesifikasi aset |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pencatatan |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pembaruan |

---

### 3.10. Tabel-Tabel CMS Web Landing Page

Sistem CMS landing page dirancang secara modular dan dapat dikelola langsung oleh **Ketua (Superadmin)** dan **Sekretaris**. Setiap perubahan dicatat ke `audit_logs` dengan modul `'CMS'`.

#### A. Tabel `cms_branding` (Logo Navbar & Identitas Brand)
Menyimpan logo resmi pada navbar, favicon, dan identitas utama aplikasi publik.

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `logo_url` | `VARCHAR(500)` | NOT NULL | `'/assets/logo.png'` | URL berkas logo navbar koperasi |
| `site_title` | `VARCHAR(255)` | NOT NULL | `'Koperasi Buruh Migran'` | Nama tampilan utama pada navbar dan meta title |
| `tagline` | `VARCHAR(255)` | NOT NULL | `'Peduli Buruh Migran Indramayu'` | Slogan pendamping nama organisasi |
| `favicon_url` | `VARCHAR(500)` | NULL | NULL | URL favicon browser |
| `updated_by_user_id` | `BIGINT` | NOT NULL | - | Relasi ke `users.id` yang terakhir memperbarui |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembuatan |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembaruan |

#### B. Tabel `cms_hero` (Hero Section & Foto Utama)
Menyimpan teks headline promosi, badge keanggotaan, tombol CTA, serta foto utama hero section.

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `badge` | `VARCHAR(100)` | NOT NULL | - | Label badge (e.g. `'Mandiri, Adil & Sejahtera'`) |
| `title_line1` | `VARCHAR(255)` | NOT NULL | - | Baris judul pertama |
| `title_highlight` | `VARCHAR(255)` | NOT NULL | - | Teks judul yang di-highlight warna emas/hijau |
| `title_line2` | `VARCHAR(255)` | NOT NULL | - | Baris judul kedua |
| `description` | `TEXT` | NOT NULL | - | Narasi deskripsi hero section |
| `cta_text` | `VARCHAR(100)` | NOT NULL | `'Ajukan Pinjaman'` | Teks tombol aksi utama (CTA) |
| `image_url` | `VARCHAR(500)` | NOT NULL | - | URL foto utama hero (dokumentasi anggota/koperasi) |
| `member_count_badge` | `VARCHAR(100)` | NOT NULL | `'500+ Anggota Aktif'` | Teks badge overlay pencapaian anggota |
| `tagline_badge` | `VARCHAR(100)` | NOT NULL | `'Berizin Kemenkop UKM'` | Teks badge overlay status legalitas |
| `is_active` | `BOOLEAN` | NOT NULL | `TRUE` | Status aktif hero |
| `updated_by_user_id` | `BIGINT` | NOT NULL | - | Relasi ke `users.id` pengunggah/penyunting |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembuatan |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembaruan |

#### C. Tabel `cms_about` (Section Tentang: Narasi, Legalitas, Foto Tim, & Visi)
Menyimpan profil lembaga, deskripsi sejarah, foto tim/kantor beserta keterangannya, 4 parameter legalitas, dan pernyataan visi koperasi.

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `badge` | `VARCHAR(100)` | NOT NULL | `'Tentang Kami'` | Label badge section |
| `headline` | `VARCHAR(255)` | NOT NULL | - | Judul utama sub-section profil koperasi |
| `description` | `TEXT` | NOT NULL | - | Narasi lengkap sejarah pendirian & komitmen advokasi |
| `image_url` | `VARCHAR(500)` | NOT NULL | - | URL foto tim/pengurus/kantor sekretariat |
| `image_caption` | `VARCHAR(255)` | NOT NULL | - | Keterangan/caption di bawah foto tim |
| `legal_number` | `VARCHAR(150)` | NOT NULL | - | Nomor Akta Notaris pendirian |
| `legal_date` | `VARCHAR(100)` | NOT NULL | - | Tanggal penetapan legalitas koperasi |
| `jurisdiction` | `VARCHAR(150)` | NOT NULL | - | Wilayah kerja / kedudukan hukum (Indramayu) |
| `foundation_principle` | `VARCHAR(150)` | NOT NULL | - | Asas landasan koperasi (Kekeluargaan & Gotong Royong) |
| `vision` | `TEXT` | NOT NULL | - | Pernyataan visi jangka panjang koperasi |
| `is_active` | `BOOLEAN` | NOT NULL | `TRUE` | Status aktif |
| `updated_by_user_id` | `BIGINT` | NOT NULL | - | Relasi ke `users.id` |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembuatan |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembaruan |

#### D. Tabel `cms_about_missions` (Item Misi Dinamis)
Menyimpan daftar butir misi koperasi yang dapat ditambah, diurutkan, dan disunting secara dinamis.

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `about_id` | `BIGINT` | NOT NULL | - | Relasi ke `cms_about.id` (ON DELETE CASCADE) |
| `mission_order` | `INTEGER` | NOT NULL | `1` | Urutan tampilan misi |
| `num_label` | `VARCHAR(10)` | NOT NULL | `'01'` | Label angka estetik (01, 02, 03, 04, dst) |
| `title` | `VARCHAR(255)` | NOT NULL | - | Judul ringkas butir misi |
| `description` | `TEXT` | NOT NULL | - | Penjelasan implementasi butir misi |
| `tag` | `VARCHAR(100)` | NOT NULL | - | Kategori fokus (e.g. `'Inklusi Finansial'`, `'Edukasi Purna'`) |
| `is_active` | `BOOLEAN` | NOT NULL | `TRUE` | Status aktif tampil |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembuatan |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembaruan |

> [!IMPORTANT]
> **Klausul Statis (Immutable Architectural Component)**:  
> Sub-bagian **Fokus Pemberdayaan & Identitas** (6 kartu nilai: *Perlindungan Hak PMI, Edukasi Literasi Finansial, Inkubasi Usaha Mandiri, Gotong Royong Komunitas, Transparansi Syariah-Koperasi, Akses Modal Terbuka*) sengaja **TIDAK DIBERIKAN FORM EDIT CMS**.  
> **Dasar Keputusan**: 6 nilai ini merupakan piagam ideologis dan komitmen konstitusi AD/ART pendirian Koperasi Konsumen Desa Peduli Buruh Migran Indramayu. Menguncinya sebagai komponen statis menjamin nilai perjuangan buruh migran tidak dapat diubah secara sepihak.

#### E. Tabel `cms_services` (Section Layanan)
Menyimpan unit-unit layanan resmi koperasi beserta poin keunggulan dalam format JSONB.

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `code` | `VARCHAR(50)` | NOT NULL | - | Kode unik layanan (`'simpan-pinjam'`, `'sembako'`, `'pelatihan'`, dll) (UNIQUE) |
| `tag` | `VARCHAR(100)` | NOT NULL | - | Label pilar layanan (e.g. `'Layanan Finansial Mikro'`) |
| `title` | `VARCHAR(255)` | NOT NULL | - | Nama layanan |
| `description` | `TEXT` | NOT NULL | - | Uraian manfaat dan kemudahan layanan bagi anggota |
| `points` | `JSONB` | NOT NULL | `'[]'` | Daftar butir rincian keunggulan/syarat layanan |
| `footer_note` | `VARCHAR(255)` | NOT NULL | - | Catatan penutup/syarat (e.g. `'Bunga bersaing & transparan'`) |
| `order_index` | `INTEGER` | NOT NULL | `0` | Urutan kartu di grid layanan |
| `is_active` | `BOOLEAN` | NOT NULL | `TRUE` | Status aktif |
| `updated_by_user_id` | `BIGINT` | NOT NULL | - | Relasi ke `users.id` |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembuatan |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembaruan |

#### F. Tabel `cms_gallery_activities` (Dokumentasi Galeri Universal)
Menyimpan foto dokumentasi kegiatan tanpa pemisah kategori yang rumit (universal) dan berorientasi tampilan clean (judul, tanggal, lokasi, foto).

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `title` | `VARCHAR(255)` | NOT NULL | - | Judul kegiatan / dokumentasi foto |
| `date` | `VARCHAR(100)` | NOT NULL | - | Tanggal pelaksanaan (e.g. `'15 Februari 2024'`) |
| `location` | `VARCHAR(255)` | NULL | NULL | Lokasi pelaksanaan (e.g. `'Desa Juntinyuat'`) |
| `image_url` | `VARCHAR(500)` | NOT NULL | - | Tautan foto dokumentasi |
| `description` | `TEXT` | NULL | NULL | Deskripsi tambahan (opsional, galeri mengutamakan clean UI) |
| `category` | `VARCHAR(50)` | NOT NULL | `'UNIVERSAL'` | Kategori universal tanpa tab filter di frontend |
| `is_featured` | `BOOLEAN` | NOT NULL | `FALSE` | Tanda dokumentasi sorotan/unggulan |
| `order_index` | `INTEGER` | NOT NULL | `0` | Urutan carousel polaroid |
| `is_active` | `BOOLEAN` | NOT NULL | `TRUE` | Status tampil di galeri |
| `created_by_user_id` | `BIGINT` | NULL | NULL | Relasi ke `users.id` (Ketua/Sekretaris pengunggah) |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembuatan |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembaruan |

#### G. Tabel `cms_contact_info` (Informasi Kontak & Jam Kerja)
Menyimpan nomor kontak resmi, WhatsApp, email pengaduan, alamat sekretariat, jam pelayanan, dan tautan Google Maps.

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `address` | `TEXT` | NOT NULL | - | Alamat fisik lengkap kantor sekretariat koperasi |
| `phone` | `VARCHAR(50)` | NOT NULL | - | Nomor telepon resmi kantor |
| `whatsapp` | `VARCHAR(50)` | NOT NULL | - | Nomor WhatsApp layanan anggota/konsultasi |
| `email` | `VARCHAR(100)` | NOT NULL | - | Email korespondensi resmi |
| `operating_hours` | `VARCHAR(150)` | NOT NULL | - | Jam dan hari pelayanan kantor (e.g. `'Senin - Jumat: 08:00 - 16:00'`) |
| `google_maps_url` | `TEXT` | NULL | NULL | Tautan peta lokasi Google Maps |
| `is_active` | `BOOLEAN` | NOT NULL | `TRUE` | Status aktif |
| `updated_by_user_id` | `BIGINT` | NOT NULL | - | Relasi ke `users.id` |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembuatan |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu pembaruan |

#### H. Tabel `cms_faqs` & `cms_contents` (Komponen Pendukung)
- `cms_faqs`: Menyimpan daftar pertanyaan umum & jawaban resmi.
- `cms_contents`: Menyimpan snapshot payload konfigurasi JSONB (`section_key`, `content_payload`) untuk kebutuhan cache cepat / single API hydration.

---

### 3.11. Tabel `officers` (Manajemen Pengurus & Struktur Organisasi Landing Page)
Menyimpan legalitas struktur kepengurusan koperasi (Ketua, Sekretaris, Bendahara, Badan Pengawas), SK pengangkatan, masa jabatan, foto formal, peran struktur, serta tupoksi kerja. Modul ini dikelola eksklusif oleh **Ketua (Superadmin)** dan terhubung langsung ke landing page pada sub-section **Struktur Pengurus**.

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `user_id` | `BIGINT` | NOT NULL | - | Relasi ke `users.id` akun login (UNIQUE) |
| `member_id` | `BIGINT` | NULL | NULL | Relasi ke `members.id` jika pengurus berasal dari anggota koperasi |
| `position_title` | `VARCHAR(100)` | NOT NULL | - | Nomenklatur jabatan (e.g. *Ketua Pengurus*, *Bendahara Kas & Bank*, *Sekretaris I*, *Ketua Pengawas*) |
| `role` | `user_role_enum` | NOT NULL | - | Hak akses sistem: `'ketua'`, `'sekretaris'`, `'bendahara'`, `'pengawas'` |
| `role_tag` | `VARCHAR(100)` | NOT NULL | `'Pengurus Harian'` | Label peran organisasi (e.g. `'Pimpinan Eksekutif'`, `'Otoritas Keuangan Kas'`) |
| `duty` | `TEXT` | NULL | NULL | Uraian tupoksi & wewenang operasional pengurus |
| `sk_number` | `VARCHAR(100)` | NULL | NULL | Nomor SK Pengangkatan / Berita Acara RAT / Akta Notaris |
| `term_start_year` | `INTEGER` | NOT NULL | - | Tahun mulai periode jabatan (e.g. `2023`) |
| `term_end_year` | `INTEGER` | NOT NULL | - | Tahun berakhir masa jabatan (e.g. `2028`) |
| `badge_color` | `VARCHAR(50)` | NOT NULL | `'emerald'` | Warna aksen badge UI (`'amber'`, `'emerald'`, `'blue'`, `'purple'`) |
| `avatar_url` | `VARCHAR(500)` | NULL | NULL | Foto formal pengurus untuk kartu struktur |
| `display_order` | `INTEGER` | NOT NULL | `0` | Urutan bagan susunan kepengurusan di landing page |
| `is_public_displayed` | `BOOLEAN` | NOT NULL | `TRUE` | Menentukan apakah ditampilkan di bagan struktur landing page |
| `status` | `officer_status_enum` | NOT NULL | `'ACTIVE'` | Status kepengurusan: `'ACTIVE'`, `'INACTIVE'`, `'DEMISIONER'` |
| `appointed_by_user_id` | `BIGINT` | NULL | NULL | Relasi ke `users.id` Ketua/Superadmin yang mengangkat |
| `appointed_at` | `DATE` | NOT NULL | `CURRENT_DATE` | Tanggal resmi pengangkatan / penerbitan akun |
| `notes` | `TEXT` | NULL | NULL | Catatan tugas khusus / bidang pembinaan internal |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pembuatan |
| `updated_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp pembaruan |

---

### 3.12. Tabel `audit_logs`
Pencatatan jejak audit (*Audit Trail*) kepatuhan UU Perkoperasian untuk transparansi dan persiapan Rapat Anggota Tahunan (RAT).

| Kolom | Tipe Data | Nullable | Default | Keterangan |
|---|---|---|---|---|
| `id` | `BIGSERIAL` | NOT NULL | - | Primary Key |
| `timestamp` | `TIMESTAMP` | NOT NULL | `NOW()` | Waktu aksi terjadi |
| `user_id` | `BIGINT` | NULL | NULL | Relasi ke `users.id` pelaksana |
| `user_name` | `VARCHAR(255)` | NOT NULL | - | Nama pelaksana aksi |
| `user_role` | `VARCHAR(50)` | NOT NULL | - | Peran saat aksi dilakukan |
| `action` | `audit_action_enum` | NOT NULL | - | `'CREATE'`, `'UPDATE'`, `'DELETE'`, `'VERIFY'`, `'APPROVE'`, `'DISBURSE'`, `'EXTEND'` |
| `module` | `audit_module_enum` | NOT NULL | - | `'ANGGOTA'`, `'SIMPANAN'`, `'PINJAMAN'`, `'KAS'`, `'INVENTARIS'`, `'CMS'`, `'PENGURUS'`, `'PENGATURAN'` |
| `entity_id` | `VARCHAR(100)` | NOT NULL | - | ID dokumen yang diubah |
| `description` | `TEXT` | NOT NULL | - | Deskripsi lengkap kronologi aksi |
| `ip_address` | `VARCHAR(45)` | NULL | NULL | Alamat IP pemohon |
| `user_agent` | `TEXT` | NULL | NULL | Browser/klien pemohon |
| `created_at` | `TIMESTAMP` | NOT NULL | `NOW()` | Timestamp simpan log |

---

## 4. Skrip DDL PostgreSQL Resmi (`schema.sql`)

Skrip DDL berikut dapat dieksekusi langsung pada database PostgreSQL `Migrantcare`:

```sql
-- =========================================================================
-- DATABASE: Migrantcare
-- ENGINE: PostgreSQL 14+
-- ENCODING: UTF8
-- SISTEM INFORMASI KOPERASI PEDULI BURUH MIGRAN INDRAMAYU
-- =========================================================================

-- Pastikan ekstensi UUID tersedia jika dibutuhkan
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. ENUM TYPES
CREATE TYPE user_role_enum AS ENUM (
    'ketua',
    'bendahara',
    'sekretaris',
    'pengawas',
    'anggota',
    'calon_anggota'
);

CREATE TYPE gender_enum AS ENUM (
    'Laki-laki',
    'Perempuan',
    'Lainnya'
);

CREATE TYPE member_status_enum AS ENUM (
    'PENDING_VERIFICATION',
    'PAYMENT_PENDING',
    'ACTIVE',
    'INACTIVE'
);

CREATE TYPE simpanan_pokok_status_enum AS ENUM (
    'UNPAID',
    'PARTIAL_500K',
    'PAID_FULL'
);

CREATE TYPE savings_type_enum AS ENUM (
    'POKOK',
    'WAJIB'
);

CREATE TYPE cash_source_enum AS ENUM (
    'KAS_TUNAI',
    'BANK'
);

CREATE TYPE loan_status_enum AS ENUM (
    'SUBMITTED',
    'REVIEWED',
    'VERIFIED_BENDAHARA',
    'APPROVED_KETUA',
    'ACTIVE',
    'EXTENDED',
    'PAID_OFF',
    'REJECTED',
    'DEFAULTED'
);

CREATE TYPE period_status_enum AS ENUM (
    'ACTIVE',
    'COMPLETED',
    'EXTENDED'
);

CREATE TYPE installment_status_enum AS ENUM (
    'UPCOMING',
    'DUE',
    'PAID',
    'OVERDUE'
);

CREATE TYPE payment_method_enum AS ENUM (
    'QRIS',
    'BANK_TRANSFER',
    'TUNAI'
);

CREATE TYPE payment_status_enum AS ENUM (
    'PENDING_VERIFIKASI',
    'TERVERIFIKASI',
    'DITOLAK'
);

CREATE TYPE cash_type_enum AS ENUM (
    'INCOME',
    'EXPENSE'
);

CREATE TYPE cash_category_enum AS ENUM (
    'SIMPANAN_POKOK',
    'SIMPANAN_WAJIB',
    'BIAYA_ADMIN_PINJAMAN',
    'PEMBAYARAN_CICILAN',
    'PENCAIRAN_PINJAMAN',
    'OPERASIONAL_MASUK',
    'BIAYA_OPERASIONAL_ATK',
    'BIAYA_OPERASIONAL_LISTRIK_AIR',
    'BIAYA_OPERASIONAL_SEWA',
    'BIAYA_OPERASIONAL_PERAWATAN',
    'BIAYA_OPERASIONAL_LAINNYA'
);

CREATE TYPE inventory_category_enum AS ENUM (
    'ELEKTRONIK',
    'FURNITUR',
    'KENDARAAN',
    'PERLENGKAPAN_KANTOR',
    'LAINNYA'
);

CREATE TYPE inventory_condition_enum AS ENUM (
    'BAIK',
    'RUSAK_RINGAN',
    'RUSAK_BERAT',
    'HILANG'
);

CREATE TYPE audit_action_enum AS ENUM (
    'CREATE',
    'UPDATE',
    'DELETE',
    'VERIFY',
    'APPROVE',
    'DISBURSE',
    'EXTEND'
);

CREATE TYPE audit_module_enum AS ENUM (
    'ANGGOTA',
    'SIMPANAN',
    'PINJAMAN',
    'KAS',
    'INVENTARIS',
    'CMS',
    'PENGURUS',
    'PENGATURAN'
);

CREATE TYPE officer_status_enum AS ENUM (
    'ACTIVE',
    'INACTIVE',
    'DEMISIONER'
);

CREATE TYPE cms_gallery_category_enum AS ENUM (
    'ORGANISASI',
    'PELATIHAN',
    'UNIT_USAHA',
    'ADVOKASI',
    'SOSIAL'
);

-- =========================================================================
-- 2. TABEL OTENTIKASI & PENGGUNA
-- =========================================================================
CREATE TABLE users (
    id BIGSERIAL PRIMARY KEY,
    name VARCHAR(255) NOT NULL,
    username VARCHAR(100) NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL UNIQUE,
    phone VARCHAR(30) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    role user_role_enum NOT NULL DEFAULT 'calon_anggota',
    avatar_url VARCHAR(500),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    must_change_password BOOLEAN NOT NULL DEFAULT FALSE,
    initial_password_hint VARCHAR(255),
    remember_token VARCHAR(100),
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

-- =========================================================================
-- 3. TABEL ANGGOTA
-- =========================================================================
CREATE TABLE members (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    member_number VARCHAR(50) NOT NULL UNIQUE,
    full_name VARCHAR(255) NOT NULL,
    nik CHAR(16) NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL,
    phone VARCHAR(30) NOT NULL,
    address TEXT NOT NULL,
    occupation VARCHAR(100) NOT NULL,
    birth_date DATE NOT NULL,
    birth_place VARCHAR(100) NOT NULL,
    gender gender_enum NOT NULL DEFAULT 'Laki-laki',
    ktp_image_url VARCHAR(500),
    status member_status_enum NOT NULL DEFAULT 'PENDING_VERIFICATION',
    registration_date DATE NOT NULL DEFAULT CURRENT_DATE,
    verified_at TIMESTAMP WITHOUT TIME ZONE,
    verified_by_user_id BIGINT REFERENCES users(id) ON DELETE SET NULL,
    activated_at TIMESTAMP WITHOUT TIME ZONE,
    simpanan_pokok_paid BOOLEAN NOT NULL DEFAULT FALSE,
    simpanan_pokok_paid_at TIMESTAMP WITHOUT TIME ZONE,
    simpanan_pokok_receipt_number VARCHAR(50),
    simpanan_pokok_paid_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    simpanan_pokok_status simpanan_pokok_status_enum NOT NULL DEFAULT 'UNPAID',
    is_loan_feature_unlocked BOOLEAN NOT NULL DEFAULT FALSE,
    is_legacy_member BOOLEAN NOT NULL DEFAULT FALSE,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_members_status ON members(status);
CREATE INDEX idx_members_nik ON members(nik);
CREATE INDEX idx_members_loan_unlocked ON members(is_loan_feature_unlocked);

-- =========================================================================
-- 3B. TABEL MANAJEMEN PENGURUS KOPERASI (OFFICERS)
-- =========================================================================
CREATE TABLE officers (
    id BIGSERIAL PRIMARY KEY,
    user_id BIGINT NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    member_id BIGINT REFERENCES members(id) ON DELETE SET NULL,
    position_title VARCHAR(100) NOT NULL,
    role user_role_enum NOT NULL,
    role_tag VARCHAR(100) NOT NULL DEFAULT 'Pengurus Harian',
    duty TEXT,
    sk_number VARCHAR(100),
    term_start_year INTEGER NOT NULL,
    term_end_year INTEGER NOT NULL,
    badge_color VARCHAR(50) NOT NULL DEFAULT 'emerald',
    avatar_url VARCHAR(500),
    display_order INTEGER NOT NULL DEFAULT 0,
    is_public_displayed BOOLEAN NOT NULL DEFAULT TRUE,
    status officer_status_enum NOT NULL DEFAULT 'ACTIVE',
    appointed_by_user_id BIGINT REFERENCES users(id) ON DELETE SET NULL,
    appointed_at DATE NOT NULL DEFAULT CURRENT_DATE,
    notes TEXT,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_officers_role ON officers(role);
CREATE INDEX idx_officers_status ON officers(status);
CREATE INDEX idx_officers_user_id ON officers(user_id);
CREATE INDEX idx_officers_display_order ON officers(display_order);

-- =========================================================================
-- 4. TABEL SIMPANAN POKOK & WAJIB
-- =========================================================================
CREATE TABLE savings_transactions (
    id BIGSERIAL PRIMARY KEY,
    reference_number VARCHAR(50) NOT NULL UNIQUE,
    member_id BIGINT NOT NULL REFERENCES members(id) ON DELETE RESTRICT,
    type savings_type_enum NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    transaction_date DATE NOT NULL DEFAULT CURRENT_DATE,
    source cash_source_enum NOT NULL DEFAULT 'KAS_TUNAI',
    recorded_by_user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    notes TEXT,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_savings_member_id ON savings_transactions(member_id);
CREATE INDEX idx_savings_type ON savings_transactions(type);

-- =========================================================================
-- 5. TABEL PINJAMAN & PERSETUJUAN
-- =========================================================================
CREATE TABLE loans (
    id BIGSERIAL PRIMARY KEY,
    loan_number VARCHAR(50) NOT NULL UNIQUE,
    member_id BIGINT NOT NULL REFERENCES members(id) ON DELETE RESTRICT,
    principal_amount DECIMAL(12,2) NOT NULL,
    tenor_months INTEGER NOT NULL,
    purpose TEXT NOT NULL,
    status loan_status_enum NOT NULL DEFAULT 'SUBMITTED',
    monthly_installment DECIMAL(12,2) NOT NULL,
    total_repayment DECIMAL(12,2) NOT NULL,
    total_admin_fees DECIMAL(12,2) NOT NULL,
    remaining_balance DECIMAL(12,2) NOT NULL,
    paid_balance DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    application_date DATE NOT NULL DEFAULT CURRENT_DATE,
    bendahara_verified_at TIMESTAMP WITHOUT TIME ZONE,
    bendahara_verified_by BIGINT REFERENCES users(id) ON DELETE SET NULL,
    bendahara_notes TEXT,
    ketua_approved_at TIMESTAMP WITHOUT TIME ZONE,
    ketua_approved_by BIGINT REFERENCES users(id) ON DELETE SET NULL,
    ketua_notes TEXT,
    rejected_at TIMESTAMP WITHOUT TIME ZONE,
    rejected_by BIGINT REFERENCES users(id) ON DELETE SET NULL,
    rejection_reason TEXT,
    disbursed_at TIMESTAMP WITHOUT TIME ZONE,
    disbursed_by BIGINT REFERENCES users(id) ON DELETE SET NULL,
    fund_source cash_source_enum NOT NULL DEFAULT 'KAS_TUNAI',
    completed_at TIMESTAMP WITHOUT TIME ZONE,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_loans_member_id ON loans(member_id);
CREATE INDEX idx_loans_status ON loans(status);

-- =========================================================================
-- 6. TABEL PERIODE PINJAMAN (3 BULANAN)
-- =========================================================================
CREATE TABLE loan_periods (
    id BIGSERIAL PRIMARY KEY,
    loan_id BIGINT NOT NULL REFERENCES loans(id) ON DELETE CASCADE,
    period_number INTEGER NOT NULL DEFAULT 1,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    admin_fee_amount DECIMAL(12,2) NOT NULL DEFAULT 30000.00,
    admin_fee_paid BOOLEAN NOT NULL DEFAULT FALSE,
    admin_fee_paid_at TIMESTAMP WITHOUT TIME ZONE,
    status period_status_enum NOT NULL DEFAULT 'ACTIVE',
    notes TEXT,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_periods_loan_id ON loan_periods(loan_id);

-- =========================================================================
-- 7. TABEL JADWAL CICILAN BULANAN
-- =========================================================================
CREATE TABLE loan_installments (
    id BIGSERIAL PRIMARY KEY,
    loan_id BIGINT NOT NULL REFERENCES loans(id) ON DELETE CASCADE,
    period_id BIGINT NOT NULL REFERENCES loan_periods(id) ON DELETE CASCADE,
    month_number INTEGER NOT NULL,
    due_date DATE NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    paid_amount DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    paid_at TIMESTAMP WITHOUT TIME ZONE,
    status installment_status_enum NOT NULL DEFAULT 'UPCOMING',
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_installments_loan_id ON loan_installments(loan_id);
CREATE INDEX idx_installments_status ON loan_installments(status);

-- =========================================================================
-- 8. TABEL PEMBAYARAN ANGSURAN (QRIS / TRANSFER)
-- =========================================================================
CREATE TABLE installment_payments (
    id BIGSERIAL PRIMARY KEY,
    payment_number VARCHAR(50) NOT NULL UNIQUE,
    loan_id BIGINT NOT NULL REFERENCES loans(id) ON DELETE RESTRICT,
    member_id BIGINT NOT NULL REFERENCES members(id) ON DELETE RESTRICT,
    amount DECIMAL(12,2) NOT NULL,
    method payment_method_enum NOT NULL,
    proof_image_url VARCHAR(500),
    status payment_status_enum NOT NULL DEFAULT 'PENDING_VERIFIKASI',
    submitted_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    verified_at TIMESTAMP WITHOUT TIME ZONE,
    verified_by_user_id BIGINT REFERENCES users(id) ON DELETE SET NULL,
    rejection_reason TEXT,
    notes TEXT,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_payments_loan_id ON installment_payments(loan_id);
CREATE INDEX idx_payments_status ON installment_payments(status);

-- =========================================================================
-- 9. TABEL BUKU KAS & BIAYA OPERASIONAL
-- =========================================================================
CREATE TABLE cash_transactions (
    id BIGSERIAL PRIMARY KEY,
    reference_number VARCHAR(50) NOT NULL UNIQUE,
    type cash_type_enum NOT NULL,
    category cash_category_enum NOT NULL,
    amount DECIMAL(14,2) NOT NULL,
    date DATE NOT NULL DEFAULT CURRENT_DATE,
    description TEXT NOT NULL,
    related_id VARCHAR(100),
    recorded_by_user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    source cash_source_enum NOT NULL DEFAULT 'KAS_TUNAI',
    recipient_or_vendor VARCHAR(255),
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_cash_type ON cash_transactions(type);
CREATE INDEX idx_cash_category ON cash_transactions(category);
CREATE INDEX idx_cash_date ON cash_transactions(date);

-- =========================================================================
-- 10. TABEL INVENTARIS KOPERASI
-- =========================================================================
CREATE TABLE inventory_items (
    id BIGSERIAL PRIMARY KEY,
    item_code VARCHAR(50) NOT NULL UNIQUE,
    name VARCHAR(255) NOT NULL,
    category inventory_category_enum NOT NULL,
    quantity INTEGER NOT NULL DEFAULT 1,
    unit VARCHAR(50) NOT NULL DEFAULT 'Unit',
    condition inventory_condition_enum NOT NULL DEFAULT 'BAIK',
    purchase_price DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    purchase_date DATE NOT NULL,
    location VARCHAR(255) NOT NULL,
    pic VARCHAR(255) NOT NULL,
    notes TEXT,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_inventory_category ON inventory_items(category);
CREATE INDEX idx_inventory_condition ON inventory_items(condition);

-- =========================================================================
-- 11. TABEL CMS WEB LANDING PAGE (MODULAR ARCHITECTURE)
-- =========================================================================

-- 11A. TABEL BRANDING & LOGO NAVBAR
CREATE TABLE cms_branding (
    id BIGSERIAL PRIMARY KEY,
    logo_url VARCHAR(500) NOT NULL DEFAULT '/assets/logo.png',
    site_title VARCHAR(255) NOT NULL DEFAULT 'Koperasi Buruh Migran',
    tagline VARCHAR(255) NOT NULL DEFAULT 'Peduli Buruh Migran Indramayu',
    favicon_url VARCHAR(500),
    updated_by_user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

-- 11B. TABEL HERO SECTION & FOTO UTAMA
CREATE TABLE cms_hero (
    id BIGSERIAL PRIMARY KEY,
    badge VARCHAR(100) NOT NULL,
    title_line1 VARCHAR(255) NOT NULL,
    title_highlight VARCHAR(255) NOT NULL,
    title_line2 VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    cta_text VARCHAR(100) NOT NULL DEFAULT 'Ajukan Pinjaman',
    image_url VARCHAR(500) NOT NULL,
    member_count_badge VARCHAR(100) NOT NULL DEFAULT '500+ Anggota Aktif',
    tagline_badge VARCHAR(100) NOT NULL DEFAULT 'Berizin Kemenkop UKM',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    updated_by_user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

-- 11C. TABEL SECTION TENTANG (PROFIL, LEGALITAS, FOTO TIM, & VISI)
-- Catatan: Blok 'Fokus Pemberdayaan & Identitas' (6 Nilai Inti) bersifat statis di frontend (AD/ART immutable)
CREATE TABLE cms_about (
    id BIGSERIAL PRIMARY KEY,
    badge VARCHAR(100) NOT NULL DEFAULT 'Tentang Kami',
    headline VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    image_url VARCHAR(500) NOT NULL,
    image_caption VARCHAR(255) NOT NULL,
    legal_number VARCHAR(150) NOT NULL,
    legal_date VARCHAR(100) NOT NULL,
    jurisdiction VARCHAR(150) NOT NULL,
    foundation_principle VARCHAR(150) NOT NULL,
    vision TEXT NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    updated_by_user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

-- 11D. TABEL BUTIR MISI DINAMIS KOPERASI
CREATE TABLE cms_about_missions (
    id BIGSERIAL PRIMARY KEY,
    about_id BIGINT NOT NULL REFERENCES cms_about(id) ON DELETE CASCADE,
    mission_order INTEGER NOT NULL DEFAULT 1,
    num_label VARCHAR(10) NOT NULL DEFAULT '01',
    title VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    tag VARCHAR(100) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_cms_missions_about_id ON cms_about_missions(about_id);
CREATE INDEX idx_cms_missions_order ON cms_about_missions(mission_order);

-- 11E. TABEL SECTION LAYANAN KOPERASI
CREATE TABLE cms_services (
    id BIGSERIAL PRIMARY KEY,
    code VARCHAR(50) NOT NULL UNIQUE,
    tag VARCHAR(100) NOT NULL,
    title VARCHAR(255) NOT NULL,
    description TEXT NOT NULL,
    points JSONB NOT NULL DEFAULT '[]'::jsonb,
    footer_note VARCHAR(255) NOT NULL,
    order_index INTEGER NOT NULL DEFAULT 0,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    updated_by_user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_cms_services_order ON cms_services(order_index);
CREATE INDEX idx_cms_services_is_active ON cms_services(is_active);

-- 11F. TABEL DOKUMENTASI AKTIVITAS GALERI UNIVERSAL (POLAROID CAROUSEL)
CREATE TABLE cms_gallery_activities (
    id BIGSERIAL PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    category VARCHAR(50) NOT NULL DEFAULT 'UNIVERSAL',
    date VARCHAR(100) NOT NULL,
    location VARCHAR(255),
    image_url VARCHAR(500) NOT NULL,
    description TEXT,
    is_featured BOOLEAN NOT NULL DEFAULT FALSE,
    order_index INTEGER NOT NULL DEFAULT 0,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_by_user_id BIGINT REFERENCES users(id) ON DELETE SET NULL,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_cms_gallery_is_featured ON cms_gallery_activities(is_featured);
CREATE INDEX idx_cms_gallery_order ON cms_gallery_activities(order_index);

-- 11G. TABEL INFORMASI KONTAK & KANTOR SEKRETARIAT
CREATE TABLE cms_contact_info (
    id BIGSERIAL PRIMARY KEY,
    address TEXT NOT NULL,
    phone VARCHAR(50) NOT NULL,
    whatsapp VARCHAR(50) NOT NULL,
    email VARCHAR(100) NOT NULL,
    operating_hours VARCHAR(150) NOT NULL,
    google_maps_url TEXT,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    updated_by_user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

-- 11H. TABEL FAQ PUBLIK
CREATE TABLE cms_faqs (
    id BIGSERIAL PRIMARY KEY,
    question TEXT NOT NULL,
    answer TEXT NOT NULL,
    order_index INTEGER NOT NULL DEFAULT 0,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_cms_faqs_order ON cms_faqs(order_index);

-- 11I. TABEL SNAPSHOT PAYLOAD KONTEN (CACHE / FAST HYDRATION)
CREATE TABLE cms_contents (
    id BIGSERIAL PRIMARY KEY,
    section_key VARCHAR(50) NOT NULL UNIQUE,
    content_payload JSONB NOT NULL,
    updated_by_user_id BIGINT NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

-- =========================================================================
-- 12. TABEL AUDIT TRAIL LOG
-- =========================================================================
CREATE TABLE audit_logs (
    id BIGSERIAL PRIMARY KEY,
    timestamp TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW(),
    user_id BIGINT REFERENCES users(id) ON DELETE SET NULL,
    user_name VARCHAR(255) NOT NULL,
    user_role VARCHAR(50) NOT NULL,
    action audit_action_enum NOT NULL,
    module audit_module_enum NOT NULL,
    entity_id VARCHAR(100) NOT NULL,
    description TEXT NOT NULL,
    ip_address VARCHAR(45),
    user_agent TEXT,
    created_at TIMESTAMP WITHOUT TIME ZONE NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_audit_module ON audit_logs(module);
CREATE INDEX idx_audit_timestamp ON audit_logs(timestamp);
CREATE INDEX idx_audit_user_id ON audit_logs(user_id);
```

---

## 5. Ringkasan Aturan Bisnis & Integrasi Backend

1. **Uang Kas & Sumber Dana**:
   - Kas Koperasi bersumber dari Simpanan Pokok + Simpanan Wajib + Pendapatan Biaya Admin Pinjaman.
   - Pencairan pinjaman mengambil saldo dari Kas Tunai atau Rekening Bank (`fund_source`).
2. **Kelonggaran Setoran Awal 500rb**:
   - Jika `members.simpanan_pokok_paid_amount >= 500000`, maka kolom `members.is_loan_feature_unlocked` bernilai `TRUE`, status keanggotaan `ACTIVE`, dan `simpanan_pokok_status` diset ke `'PARTIAL_500K'`. Sisa 500rb dapat dilunasi bertahap.
3. **Alur Verifikasi Pinjaman (*Dual Approval*)**:
   - Pengajuan anggota (`SUBMITTED`) ➔ Diverifikasi kelayakan kas oleh **Bendahara** (`VERIFIED_BENDAHARA`) ➔ Disetujui final oleh **Ketua** (`APPROVED_KETUA`) ➔ Dicairkan oleh Bendahara (`ACTIVE`), membukukan kas keluar pokok & kas masuk biaya admin.
4. **Biaya Operasional Luar Anggota**:
   - Dicatat manual oleh Bendahara pada `cash_transactions` dengan kategori biaya operasional (ATK, listrik, sewa, perawatan).
5. **Nihil Denda Pinjaman**:
   - Keterlambatan atau perpanjangan tenor siklus 3 bulan hanya dikenakan biaya administrasi flat Rp30.000 per siklus, tanpa denda harian atau bunga bergulung.
6. **Hak Istimewa Ketua / Superadmin (Manajemen Pengurus)**:
   - Ketua Pengurus bertindak sebagai Superadmin yang memiliki hak eksklusif untuk:
     - Menerbitkan akun pengurus baru (`users` & `officers`) dengan kredensial username dan password awal sementara.
     - Mengangkat anggota aktif koperasi menjadi pengurus struktural.
     - Mereset password awal pengurus jika terjadi kendala akses atau pergantian personil kepengurusan.
     - Menetapkan nomor SK pengangkatan, periode masa jabatan, dan menonaktifkan status pengurus.
     - Seluruh aktivitas penerbitan akun dan modifikasi hak akses terekam otomatis pada tabel `audit_logs` dengan modul `'PENGURUS'`.
7. **Arsitektur CMS Landing Page & Pengecualian Statis (Integritas AD/ART)**:
   - **Hak Akses & Otoritas**: Modul CMS dapat dikelola secara penuh oleh **Ketua (Superadmin)** dan **Sekretaris**. Setiap pembaruan teks, tautan gambar, atau susunan data terekam otomatis ke `audit_logs` dengan modul `'CMS'`.
   - **Cakupan 7 Area Landing Page**:
     1. **Logo Navbar & Branding**: Dikelola melalui tabel `cms_branding` (URL berkas logo navbar, judul aplikasi, tagline, dan favicon).
     2. **Hero Section Beserta Foto**: Dikelola melalui tabel `cms_hero` (baris judul, highlight, deskripsi, teks CTA, badge anggota, badge perizinan, dan URL foto hero utama).
     3. **Semua Data di Section Tentang**: Dikelola melalui tabel `cms_about` (headline profil, narasi sejarah, foto tim/kantor, caption foto, 4 parameter legalitas: Akta Notaris, Tanggal, Kedudukan, Asas Koperasi, dan pernyataan visi) serta tabel `cms_about_missions` (daftar butir misi dinamis dengan urutan, nomor label, judul, deskripsi, dan tag fokus).
     4. **Struktur Pengurus**: Terintegrasi langsung dengan tabel `officers` (nama pengurus, foto formal, jabatan struktural, peran organisasi, nomor SK, masa bakti, badge warna, dan uraian tugas operasional/tupoksi).
     5. **Section Layanan**: Dikelola melalui tabel `cms_services` (kode unik, pilar layanan, judul, uraian ringkas, butir poin keunggulan berformat JSONB, dan catatan penutup).
     6. **Galeri Aktivitas Universal**: Dikelola melalui tabel `cms_gallery_activities` (dokumentasi kegiatan berbasis carousel polaroid universal tanpa kategori yang rumit, mengedepankan keselarasan visual dan clean UX).
     7. **Informasi Kontak**: Dikelola melalui tabel `cms_contact_info` (alamat fisik kantor sekretariat, telepon, nomor WhatsApp layanan, email pengaduan, jadwal operasional kantor, dan tautan Google Maps).
   - **Klausul Statis (Immutable Foundation Component)**:
     - Sub-bagian **Fokus Pemberdayaan & Identitas** (6 Nilai Inti: *Perlindungan Hak PMI, Edukasi Literasi Finansial, Inkubasi Usaha Mandiri, Gotong Royong Komunitas, Transparansi Syariah-Koperasi, Akses Modal Terbuka*) **sengaja tidak disediakan form CMS / immutable**.
     - **Dasar Penetapan**: 6 nilai tersebut merupakan piagam konstitusi AD/ART dan komitmen perlindungan buruh migran saat pendirian koperasi, sehingga wajib dikunci di level source code untuk menjaga keaslian prinsip organisasi.
