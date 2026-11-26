<?php

namespace Database\Seeders;

use App\Models\CmsContent;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class CmsContentSeeder extends Seeder
{
    public function run(): void
    {
        DB::transaction(function () {

            /*
            |--------------------------------------------------------------------------
            | 1. CMS Branding
            |--------------------------------------------------------------------------
            */

            $brandingData = [
                'logo_url' => '/assets/logo.png',
                'site_title' => 'Koperasi Konsumen Desa Peduli Buruh Migran Indramayu',
                'tagline' => 'Perkumpulan Indonesia untuk Buruh Migran Berdaulat • Indramayu',
                'favicon_url' => '/assets/logo.png',
            ];

            /*
            |--------------------------------------------------------------------------
            | 2. CMS Hero
            |--------------------------------------------------------------------------
            */

            $heroData = [
                'badge' => 'Koperasi Konsumen Berizin Akta No. 29 tanggal 17 Mei 2023',
                'title_line1' => 'Koperasi Peduli',
                'title_highlight' => 'BURUH MIGRAN',
                'title_line2' => 'INDRAMAYU.',
                'description' => 'Wadah ekonomi bersama berlandaskan Pancasila, UUD 1945, dan asas kekeluargaan untuk meningkatkan kesejahteraan anggota serta pemberdayaan komunitas peduli buruh migran di Kabupaten Indramayu.',
                'cta_text' => 'Daftar Calon Anggota',
                'image_url' => 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=800&h=1060&fit=crop&crop=top&auto=format',
                'member_count_badge' => '48 Anggota DESBUMI',
                'tagline_badge' => 'Pemberdayaan Purna PMI & Desa',
                'is_active' => true,
            ];

            /*
            |--------------------------------------------------------------------------
            | 3. CMS About & Missions
            |--------------------------------------------------------------------------
            */

            $missionsData = [
                [
                    'mission_order' => 1,
                    'num_label' => '01',
                    'title' => 'Profesionalisme Pengelola',
                    'description' => 'Meningkatkan profesionalisme pengelola koperasi (pengurus, pengawas dan karyawan).',
                    'tag' => 'Tata Kelola Amanah',
                    'is_active' => true,
                ],
                [
                    'mission_order' => 2,
                    'num_label' => '02',
                    'title' => 'Partisipasi Aktif Anggota',
                    'description' => 'Meningkatkan partisipasi aktif anggota sebagai pengguna jasa koperasi.',
                    'tag' => 'Demokrasi Ekonomi',
                    'is_active' => true,
                ],
                [
                    'mission_order' => 3,
                    'num_label' => '03',
                    'title' => 'Pelayanan & Usaha Koperasi',
                    'description' => 'Meningkatkan pelayanan dan usaha koperasi.',
                    'tag' => 'Kemandirian Finansial',
                    'is_active' => true,
                ],
                [
                    'mission_order' => 4,
                    'num_label' => '04',
                    'title' => 'Kerjasama Usaha Strategis',
                    'description' => 'Melakukan kerjasama usaha yang saling menguntungkan dalam rangka pengembangan koperasi.',
                    'tag' => 'Kolaborasi Luas',
                    'is_active' => true,
                ],
            ];

            $aboutData = [
                'badge' => '( Tentang Kami )',
                'headline' => 'Wadah Ekonomi Bersama Komunitas Peduli Buruh Migran',
                'description' => 'Koperasi Konsumen Desa Peduli Buruh Migran Indramayu hadir sebagai wadah ekonomi bersama yang didirikan berdasarkan Akta Pendirian Nomor 29 tanggal 17 Mei 2023 dan berlokasi di Desa Juntinyuat, Kecamatan Juntinyuat, Kabupaten Indramayu. Berlandaskan Pancasila, UUD 1945, dan asas kekeluargaan, koperasi ini berkomitmen untuk meningkatkan kesejahteraan anggota serta masyarakat melalui pelayanan dan pengembangan usaha koperasi yang berkelanjutan. Dengan mengedepankan prinsip keterbukaan, demokrasi, kemandirian, dan partisipasi aktif anggota, koperasi menjadi ruang kolaborasi dalam memperkuat ekonomi masyarakat serta mendukung pemberdayaan komunitas peduli buruh migran di Kabupaten Indramayu.',
                'image_url' => 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?w=900&auto=format&fit=crop&q=80',
                'image_caption' => 'Akta Pendirian No. 29 Tanggal 17 Mei 2023',
                'legal_number' => 'Akta Pendirian Nomor 29',
                'legal_date' => '17 Mei 2023',
                'jurisdiction' => 'Desa Juntinyuat, Kec. Juntinyuat, Kab. Indramayu',
                'foundation_principle' => 'Pancasila, UUD 1945 & Asas Kekeluargaan',
                'vision' => 'Menjadi Koperasi yang dapat mewujudkan pelayanan yang optimal untuk peningkatan kesejahteraan Anggota Koperasi.',
                'is_active' => true,
                'missions' => $missionsData,
            ];

            /*
            |--------------------------------------------------------------------------
            | 4. CMS Services
            |--------------------------------------------------------------------------
            */

            $servicesData = [
                [
                    'code' => '01',
                    'tag' => 'Pembiayaan Anggota',
                    'title' => 'Simpan Pinjam',
                    'description' => 'Membantu anggota mengakses pembiayaan untuk kebutuhan usaha, pendidikan, dan kebutuhan keluarga.',
                    'points' => [
                        'Simpanan Pokok & Simpanan Wajib gotong royong anggota',
                        'Pembiayaan usaha produktif, pendidikan, dan keluarga',
                        'Pengajuan transparan dan tanpa denda bunga berbunga',
                    ],
                    'footer_note' => 'Tersedia bagi Anggota Aktif Koperasi',
                    'order_index' => 1,
                    'is_active' => true,
                ],
                [
                    'code' => '02',
                    'tag' => 'Usaha Bersama',
                    'title' => 'Unit Usaha',
                    'description' => 'Pengembangan usaha bersama anggota, seperti toko koperasi, produk lokal, dan usaha produktif lainnya.',
                    'points' => [
                        'Pengelolaan toko koperasi & kebutuhan pokok anggota',
                        'Pemasaran produk lokal unggulan anggota & desa',
                        'Pengembangan unit usaha produktif berbasis kolaborasi',
                    ],
                    'footer_note' => 'Mendorong Perputaran Ekonomi Lokal',
                    'order_index' => 2,
                    'is_active' => true,
                ],
                [
                    'code' => '03',
                    'tag' => 'Kapasitas Purna PMI',
                    'title' => 'Pemberdayaan Purna PMI',
                    'description' => 'Pelatihan keterampilan, pendampingan usaha, dan akses pasar bagi purna PMI dan keluarganya.',
                    'points' => [
                        'Pelatihan keterampilan wirausaha purna PMI & keluarga',
                        'Pendampingan manajemen usaha berkelanjutan',
                        'Pembukaan akses pasar produk purna migran',
                    ],
                    'footer_note' => 'Mandiri di Kampung Halaman',
                    'order_index' => 3,
                    'is_active' => true,
                ],
                [
                    'code' => '04',
                    'tag' => 'Advokasi & Edukasi',
                    'title' => 'Informasi & Perlindungan',
                    'description' => 'Edukasi migrasi aman, informasi hak dan kewajiban, serta rujukan layanan jika mengalami masalah.',
                    'points' => [
                        'Edukasi migrasi aman (safe migration) pra-keberangkatan',
                        'Informasi hak dan kewajiban pekerja migran',
                        'Rujukan layanan pendampingan bersama Migrant CARE',
                    ],
                    'footer_note' => 'Sinergi Komunitas Perlindungan Migran',
                    'order_index' => 4,
                    'is_active' => true,
                ],
                [
                    'code' => '05',
                    'tag' => 'Kolaborasi Lokal',
                    'title' => 'Penguatan Ekonomi Desa',
                    'description' => 'Kolaborasi dengan pemerintah desa, lembaga, dan komunitas untuk mendorong ekonomi lokal.',
                    'points' => [
                        'Kemitraan dengan pemerintah desa (DESBUMI) di Indramayu',
                        'Sinergi lembaga & komunitas peduli buruh migran',
                        'Penguatan ekosistem ekonomi lokal berbasis partisipasi',
                    ],
                    'footer_note' => 'Gotong Royong Membangun Desa',
                    'order_index' => 5,
                    'is_active' => true,
                ],
            ];

            /*
            |--------------------------------------------------------------------------
            | 5. CMS Gallery
            |--------------------------------------------------------------------------
            */

            $galleryData = [
                [
                    'title' => 'Rapat Anggota Tahunan (RAT) Tahun Buku 2023-2024',
                    'category' => 'UNIVERSAL',
                    'date' => '15 Februari 2024',
                    'location' => 'Aula Kantor Koperasi Desa Juntinyuat',
                    'image_url' => 'https://images.unsplash.com/photo-1517245386807-bb43f82c33c4?w=900&auto=format&fit=crop&q=80',
                    'description' => 'Musyawarah akbar pertanggungjawaban pengurus, pengesahan laporan keuangan, dan pembagian SHU.',
                    'is_featured' => true,
                    'order_index' => 1,
                    'is_active' => true,
                ],
                [
                    'title' => 'Pelatihan Kewirausahaan & Literasi Finansial Purna PMI',
                    'category' => 'UNIVERSAL',
                    'date' => '20 Mei 2024',
                    'location' => 'Balai Pertemuan Warga Juntinyuat',
                    'image_url' => 'https://images.unsplash.com/photo-1531482615713-2afd69097998?w=900&auto=format&fit=crop&q=80',
                    'description' => 'Pembekalan keterampilan wirausaha mandiri bagi keluarga dan purna buruh migran.',
                    'is_featured' => true,
                    'order_index' => 2,
                    'is_active' => true,
                ],
                [
                    'title' => 'Operasi Pasar Murah & Distribusi Sembako Anggota',
                    'category' => 'UNIVERSAL',
                    'date' => '10 Agustus 2024',
                    'location' => 'Toko Niaga Koperasi Indramayu',
                    'image_url' => 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=900&auto=format&fit=crop&q=80',
                    'description' => 'Penyediaan pasokan sembako terjangkau dan penyerapan produk lokal purna migran.',
                    'is_featured' => false,
                    'order_index' => 3,
                    'is_active' => true,
                ],
                [
                    'title' => 'Penyuluhan Migrasi Aman & Perlindungan Ketenagakerjaan',
                    'category' => 'UNIVERSAL',
                    'date' => '12 Oktober 2024',
                    'location' => 'Kecamatan Juntinyuat, Indramayu',
                    'image_url' => 'https://images.unsplash.com/photo-1577495508048-b635879837f1?w=900&auto=format&fit=crop&q=80',
                    'description' => 'Edukasi prosedur migrasi resmi dan penguatan posko aduan hak perlindungan buruh migran.',
                    'is_featured' => true,
                    'order_index' => 4,
                    'is_active' => true,
                ],
            ];

            /*
            |--------------------------------------------------------------------------
            | 6. CMS Contact Info
            |--------------------------------------------------------------------------
            */

            $contactData = [
                'address' => 'Perumahan Wijaya kusuma, Jalan Melati II Blok C1 Nomor 44, Karangampel - Indramayu',
                'phone' => '+62 813-2385-0043',
                'whatsapp' => '+62 813-2385-0043',
                'email' => 'Indramayu@migrantcare.net',
                'operating_hours' => 'Senin – Jumat: 08:30 – 16:00 WIB | Sabtu: 08:30 – 12:00 WIB',
                'google_maps_url' => 'https://maps.google.com/?q=-6.4633,108.4527',
                'map_title' => 'Kantor Koperasi Peduli Buruh Migran',
                'map_address' => 'Perumahan Wijaya kusuma, Jalan Melati II Blok C1 Nomor 44, Karangampel - Indramayu',
                'latitude' => -6.4633,
                'longitude' => 108.4527,
                'zoom' => 16,
                'is_active' => true,
            ];

            /*
            |--------------------------------------------------------------------------
            | 7. CMS FAQs
            |--------------------------------------------------------------------------
            */

            $faqsData = [
                [
                    'question' => 'Siapa saja yang dapat bergabung menjadi anggota koperasi?',
                    'answer' => 'Keanggotaan terbuka bagi: (1) Pekerja migran (PMI) dan keluarganya, (2) Purna pekerja migran, serta (3) Masyarakat desa yang peduli pada perlindungan buruh migran di Kabupaten Indramayu.',
                    'order_index' => 1,
                    'is_active' => true,
                ],
                [
                    'question' => 'Berapa besaran Simpanan Pokok dan apakah ada kemudahan pembayaran minimal?',
                    'answer' => 'Simpanan Pokok adalah Rp1.000.000 yang dibayarkan satu kali. Untuk kemudahan anggota, dapat menyetorkan pembayaran minimal Rp500.000 terlebih dahulu untuk langsung diverifikasi oleh Bendahara dan membuka akses hak fasilitas pinjaman simpan pinjam.',
                    'order_index' => 2,
                    'is_active' => true,
                ],
                [
                    'question' => 'Apa saja layanan dan unit usaha yang disediakan koperasi?',
                    'answer' => 'Layanan koperasi meliputi: (1) Simpan Pinjam, (2) Unit Usaha (toko koperasi, produk lokal), (3) Pemberdayaan Purna PMI (pelatihan keterampilan, pendampingan usaha, akses pasar), (4) Informasi & Perlindungan (edukasi migrasi aman), serta (5) Penguatan Ekonomi Desa.',
                    'order_index' => 3,
                    'is_active' => true,
                ],
                [
                    'question' => 'Bagaimana cara menghubungi sekretariat Koperasi Peduli Buruh Migran Indramayu?',
                    'answer' => 'Anda dapat menghubungi kontak resmi WhatsApp/Telepon di +62 813-2385-0043, email di Indramayu@migrantcare.net, atau berkunjung langsung ke kantor di Perumahan Wijaya kusuma, Jalan Melati II Blok C1 Nomor 44, Karangampel - Indramayu.',
                    'order_index' => 4,
                    'is_active' => true,
                ],
            ];

            /*
            |--------------------------------------------------------------------------
            | 8. CMS Officers (Struktur Pengurus & Dewan Pengawas)
            |--------------------------------------------------------------------------
            */

            $userByEmail = DB::table('users')->pluck('id', 'email')->all();

            $officersData = [
                [
                    'id' => 'officer-ketua',
                    'user_id' => $userByEmail['ashen_kuraesin@koperasi.id'] ?? 8,
                    'full_name' => 'Ashen Kuraesin',
                    'position_title' => 'Ketua Pengurus',
                    'role' => 'ketua',
                    'role_tag' => 'Ketua Koperasi',
                    'avatar_url' => 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=200&h=200&fit=crop&crop=face',
                    'duty' => 'Penanggung jawab umum arah kebijakan strategis, legalitas operasional, dan representasi resmi koperasi.',
                    'sk_number' => 'SK-01/KOP-PMI/V/2023',
                    'term_start_year' => 2023,
                    'term_end_year' => 2028,
                    'badge_color' => 'emerald',
                    'display_order' => 1,
                    'is_public_displayed' => true,
                    'status' => 'ACTIVE',
                ],
                [
                    'id' => 'officer-pengawas-1',
                    'user_id' => $userByEmail['laely_khiyaroh@koperasi.id'] ?? 40,
                    'full_name' => 'Laely Khiyaroh',
                    'position_title' => 'Pengawas Koperasi',
                    'role' => 'pengawas',
                    'role_tag' => 'Pengawas Independen',
                    'avatar_url' => 'https://images.unsplash.com/photo-1580489944761-15a19d654956?w=200&h=200&fit=crop&crop=face',
                    'duty' => 'Pengawasan independen kepatuhan anggaran dasar, transparansi tata kelola keuangan, dan persiapan audit RAT.',
                    'sk_number' => 'SK-04/KOP-PMI/V/2023',
                    'term_start_year' => 2023,
                    'term_end_year' => 2028,
                    'badge_color' => 'purple',
                    'display_order' => 2,
                    'is_public_displayed' => true,
                    'status' => 'ACTIVE',
                ],
                [
                    'id' => 'officer-pengawas-2',
                    'user_id' => $userByEmail['winda_meylani@koperasi.id'] ?? 39,
                    'full_name' => 'Winda Meylani',
                    'position_title' => 'Pengawas Koperasi',
                    'role' => 'pengawas',
                    'role_tag' => 'Pengawas Independen',
                    'avatar_url' => 'https://images.unsplash.com/photo-1534528741775-53994a69daeb?w=200&h=200&fit=crop&crop=face',
                    'duty' => 'Pemantauan operasional unit usaha, pemeriksaan berkala simpan pinjam, dan audit kepatuhan koperasi.',
                    'sk_number' => 'SK-05/KOP-PMI/V/2023',
                    'term_start_year' => 2023,
                    'term_end_year' => 2028,
                    'badge_color' => 'purple',
                    'display_order' => 3,
                    'is_public_displayed' => true,
                    'status' => 'ACTIVE',
                ],
                [
                    'id' => 'officer-sekretaris',
                    'user_id' => $userByEmail['nurliawati@koperasi.id'] ?? 27,
                    'full_name' => 'Nurliawati',
                    'position_title' => 'Sekretaris',
                    'role' => 'sekretaris',
                    'role_tag' => 'Administrasi & Keanggotaan',
                    'avatar_url' => 'https://images.unsplash.com/photo-1544005313-94ddf0286df2?w=200&h=200&fit=crop&crop=face',
                    'duty' => 'Pengelolaan tata usaha organisasi, verifikasi dokumen fisik pendaftaran anggota, dan inventaris aset kantor.',
                    'sk_number' => 'SK-02/KOP-PMI/V/2023',
                    'term_start_year' => 2023,
                    'term_end_year' => 2028,
                    'badge_color' => 'blue',
                    'display_order' => 4,
                    'is_public_displayed' => true,
                    'status' => 'ACTIVE',
                ],
                [
                    'id' => 'officer-bendahara',
                    'user_id' => $userByEmail['wiwin_c@koperasi.id'] ?? 16,
                    'full_name' => 'Wiwin C',
                    'position_title' => 'Bendahara',
                    'role' => 'bendahara',
                    'role_tag' => 'Pengelola Keuangan & Simpan Pinjam',
                    'avatar_url' => 'https://images.unsplash.com/photo-1567532939604-b6b5b0db2604?w=200&h=200&fit=crop&crop=face',
                    'duty' => 'Pengelolaan buku kas, pencatatan simpanan pokok/wajib anggota, dan verifikasi pencairan pinjaman.',
                    'sk_number' => 'SK-03/KOP-PMI/V/2023',
                    'term_start_year' => 2023,
                    'term_end_year' => 2028,
                    'badge_color' => 'amber',
                    'display_order' => 5,
                    'is_public_displayed' => true,
                    'status' => 'ACTIVE',
                ],
            ];

            /*
            |--------------------------------------------------------------------------
            | 9. Simpan Seluruh CMS ke Satu Tabel
            |--------------------------------------------------------------------------
            */

            $cmsSections = [
                'branding' => $brandingData,
                'hero' => $heroData,
                'about' => $aboutData,
                'officers' => $officersData,
                'services' => $servicesData,
                'gallery' => $galleryData,
                'contact' => $contactData,
                'faqs' => $faqsData,
            ];

            foreach ($cmsSections as $sectionKey => $payload) {
                CmsContent::updateOrCreate(
                    [
                        'section_key' => $sectionKey,
                    ],
                    [
                        'content_payload' => $payload,
                    ]
                );
            }

            \App\Http\Controllers\Cms\CmsPublicController::clearCache();
        });
    }
}