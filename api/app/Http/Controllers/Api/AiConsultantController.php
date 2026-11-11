<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use App\Models\Member;
use App\Models\Loan;
use App\Models\SavingsTransaction;

class AiConsultantController extends Controller
{
    /**
     * Endpoint Chat Sahabat AI (Konsultan Finansial & Usaha Mikro Koperasi)
     */
    public function chat(Request $request)
    {
        $validated = $request->validate([
            'message' => 'required|string|max:1000',
            'style' => 'nullable|string|max:150',
            'history' => 'nullable|array',
        ]);

        $user = $request->user('sanctum') ?? $request->user();
        $userMessage = $validated['message'];
        $style = $validated['style'] ?? 'Ramah Khas Indramayu (Sampurasun)';

        // 1. Ambil data riil anggota dari database (Context Injection)
        $member = null;
        $activeLoan = null;
        $savingsSummary = [
            'pokok' => 1000000,
            'wajib' => 650000,
            'sukarela' => 750000,
            'total' => 2400000,
        ];

        if ($user) {
            $member = Member::where('user_id', $user->id)->first();
            if ($member) {
                // Pinjaman aktif
                $activeLoan = Loan::with('installments')
                    ->where('member_id', $member->id)
                    ->whereIn('status', ['ACTIVE', 'APPROVED', 'DISBURSED', 'SUBMITTED'])
                    ->orderBy('id', 'desc')
                    ->first();

                // Simpanan riil dari database
                $pokokTx = (float) SavingsTransaction::where('member_id', $member->id)
                    ->where('type', 'POKOK')
                    ->where(function ($q) {
                        $q->whereNull('status')->orWhere('status', 'CONFIRMED');
                    })
                    ->sum('amount');
                $pokok = max($pokokTx, (float) $member->simpanan_pokok_paid_amount);

                $wajib = (float) SavingsTransaction::where('member_id', $member->id)
                    ->where('type', 'WAJIB')
                    ->where(function ($q) {
                        $q->whereNull('status')->orWhere('status', 'CONFIRMED');
                    })
                    ->sum('amount');
                $sukarelaIn = (float) SavingsTransaction::where('member_id', $member->id)
                    ->where('type', 'SUKARELA')
                    ->where(function ($q) {
                        $q->whereNull('status')->orWhere('status', 'CONFIRMED');
                    })
                    ->sum('amount');
                $sukarelaOut = (float) SavingsTransaction::where('member_id', $member->id)
                    ->where('type', 'PENARIKAN')
                    ->where(function ($q) {
                        $q->whereNull('status')->orWhere('status', 'CONFIRMED');
                    })
                    ->sum('amount');

                $sukarela = max(0.0, $sukarelaIn - $sukarelaOut);
                $savingsSummary = [
                    'pokok' => $pokok,
                    'wajib' => $wajib,
                    'sukarela' => $sukarela,
                    'total' => $pokok + $wajib + $sukarela,
                ];
            }
        }

        $memberName = $member ? $member->full_name : ($user ? $user->name : 'Anggota Koperasi');
        $memberNik = $member ? $member->nik : '-';
        $memberAddress = $member ? $member->address : 'Indramayu';

        // 2. Tentukan Instruksi Gaya Bahasa (Sesuai Pengaturan Profil Pengguna)
        $styleInstruction = "";
        $lowerStyle = strtolower($style);
        if (str_contains($lowerStyle, 'formal') || str_contains($lowerStyle, 'ringkas')) {
            $styleInstruction = "GAYA BAHASA & TONE (WAJIB DIIKUTI):\n"
                . "- Gunakan Bahasa Indonesia formal, baku, profesional, to the point, dan ringkas layaknya perbankan nasional / lembaga keuangan formal.\n"
                . "- Sapa anggota dengan: 'Yth. Bapak/Ibu {$memberName}'.\n"
                . "- Jawab secara lugas, jelas, berbasis data angka konkret tanpa basa-basi yang terlalu panjang.";
        } elseif (str_contains($lowerStyle, 'mentor') || str_contains($lowerStyle, 'bisnis')) {
            $styleInstruction = "GAYA BAHASA & TONE (WAJIB DIIKUTI):\n"
                . "- Karakter Anda adalah 'Mentor & Penasihat Bisnis UMKM / Keuangan Mikro'.\n"
                . "- Sapa anggota dengan: 'Halo rekan wirausaha {$memberName}' atau 'Semangat berwirausaha Bapak/Ibu {$memberName}'.\n"
                . "- Berikan analisis taktis berorientasi bisnis: perputaran modal (cash flow), margin laba, efisiensi operasional warung/ternak, kalkulasi kapasitas cicilan, dan strategi menumbuhkan omset usaha desa.";
        } else {
            // Default: Ramah Khas Indramayu
            $styleInstruction = "GAYA BAHASA & TONE (WAJIB DIIKUTI):\n"
                . "- Karakter Anda: Sangat ramah, santun, hangat, dan mengayomi khas kearifan lokal Indramayu Pantura.\n"
                . "- Gunakan sapaan khas kekeluargaan seperti 'Sampurasun Bapak/Ibu {$memberName}! 🙏'.\n"
                . "- Berikan dorongan gotong-royong yang penuh rasa empati untuk kemandirian ekonomi purna PMI dan keluarga migran.";
        }

        // 3. Susun System Prompt yang kaya dengan Konteks Koperasi, Data DB & Gaya Bahasa
        $systemPrompt = "Anda adalah 'Sahabat AI', asisten cerdas resmi dan konsultan usaha mikro untuk Koperasi Konsumen Desa Peduli Buruh Migran Indramayu.\n\n"
            . "{$styleInstruction}\n\n"
            . "PROFIL KOPERASI & ATURAN AD/ART:\n"
            . "- Nama: Koperasi Konsumen Desa Peduli Buruh Migran Indramayu\n"
            . "- Lokasi: Desa Karanganyar, Pasekan, Indramayu\n"
            . "- Simpanan Pokok: Rp 1.000.000 (disetor 1 kali, atau minimal Rp 500.000 untuk langsung membuka fasilitas pinjaman)\n"
            . "- Simpanan Wajib: Rp 50.000 / bulan\n"
            . "- Simpanan Sukarela: Bebas nominal, fleksibel bisa disetor dan ditarik kapan saja via transfer/Agen BRILink\n"
            . "- Pinjaman Usaha Produktif: Bunga ringan flat 0.8% - 1% per bulan, tenor 3 sampai 12 bulan\n"
            . "- Sektor Usaha Prioritas: Perdagangan sembako desa, ternak bebek petelur & unggas, olahan mangga Indramayu (keripik, dodol), perikanan tambak & pengasinan ikan.\n\n"
            . "DATA KEUANGAN REALTIME ANGGOTA (DARI BASIS DATA):\n"
            . "- Nama Anggota: {$memberName} (NIK: {$memberNik})\n"
            . "- Domisili: {$memberAddress}\n"
            . "- Total Simpanan: Rp " . number_format($savingsSummary['total'], 0, ',', '.') . " (Pokok: Rp " . number_format($savingsSummary['pokok'], 0, ',', '.') . ", Wajib: Rp " . number_format($savingsSummary['wajib'], 0, ',', '.') . ", Sukarela: Rp " . number_format($savingsSummary['sukarela'], 0, ',', '.') . ")\n";

        if ($activeLoan) {
            $dueInst = $activeLoan->installments->where('status', 'DUE')->first() ?? $activeLoan->installments->first();
            $systemPrompt .= "- Pinjaman Aktif: {$activeLoan->business_name} ({$activeLoan->business_sector})\n"
                . "- Sisa Pokok Pinjaman: Rp " . number_format($activeLoan->remaining_balance ?? $activeLoan->principal_amount, 0, ',', '.') . "\n"
                . "- Angsuran Bulanan: Rp " . number_format($activeLoan->monthly_installment, 0, ',', '.') . "\n"
                . ($dueInst ? "- Angsuran Jatuh Tempo: Bulan ke-{$dueInst->month_index} pada tanggal {$dueInst->due_date}\n" : "");
        } else {
            $systemPrompt .= "- Pinjaman Aktif: Saat ini tidak ada pinjaman aktif (berhak mengajukan pinjaman modal usaha produktif).\n";
        }

        $systemPrompt .= "\nINSTRUKSI FORMAT & TATA BAHASA (WAJIB DIPATUHI):\n"
            . "1. BEBAS TYPO & KESALAHAN EJAAN: Gunakan Bahasa Indonesia baku yang baik, rapi, dan sesuai PUEBI. Jangan pernah menyingkat kata (misal: gunakan 'yang', bukan 'yg'; 'dengan', bukan 'dgn'; 'untuk', bukan 'utk'; 'tidak', bukan 'tdk'). Pastikan nama dan istilah koperasi dieja dengan benar.\n"
            . "2. PENGGUNAAN FORMAT BOLD (**): Gunakan format tebal '**kata**' SECARA SELEKTIF dan TEPAT HANYA untuk: nominal Rupiah (misal: **Rp 1.000.000**), nama anggota, istilah penting koperasi (misal: **Simpanan Pokok**, **Simpanan Wajib**, **Simpanan Sukarela**, **SHU**), dan poin utama. Pastikan setiap tanda '**' selalu memiliki tanda penutup '**' yang pas (tidak boleh tertinggal atau gantung).\n"
            . "3. DAFTAR BUTIR: Jika memberikan langkah atau daftar, gunakan tanda butir '- ' atau angka '1. ', '2. ' dengan rapi.\n"
            . "4. FAKTA DATA: Jawablah langsung relevan dengan pertanyaan anggota menggunakan data faktual di atas. Sebutkan angka saldo atau angsuran realtime dengan format Rupiah yang tepat.\n"
            . "5. TONE: Jaga bahasa tetap santun, solutif, ringkas, dan membesarkan hati (maksimal 2-3 paragraf agar nyaman dibaca di layar ponsel tanpa membuat lelah pembaca).";

        // 3. Panggil Google Gemini API (Multi-model fallback anti-503 & IPv4 fast resolve)
        $apiKey = env('GEMINI_API_KEY');
        $models = array_unique([
            env('GEMINI_MODEL', 'gemini-flash-lite-latest'),
            'gemini-flash-lite-latest',
            'gemini-3.5-flash-lite',
            'gemini-3.8-flash',
            'gemini-pro-latest',
            'gemini-flash-latest',
        ]);

        if (!empty($apiKey)) {
            foreach ($models as $model) {
                try {
                    $endpoint = "https://generativelanguage.googleapis.com/v1beta/models/{$model}:generateContent?key={$apiKey}";
                    $response = Http::withOptions(['force_ip_resolve' => 'v4'])->timeout(12)->post($endpoint, [
                        'contents' => [
                            [
                                'role' => 'user',
                                'parts' => [
                                    ['text' => $systemPrompt . "\n\nPertanyaan Anggota: " . $userMessage]
                                ]
                            ]
                        ],
                        'generationConfig' => [
                            'temperature' => 0.25, // Suhu rendah untuk akurasi tinggi, konsistensi ejaan, dan bebas typo
                            'topP' => 0.9,
                            'topK' => 40,
                            'maxOutputTokens' => 1500,
                        ]
                    ]);

                    if ($response->successful()) {
                        $json = $response->json();
                        $aiText = $json['candidates'][0]['content']['parts'][0]['text'] ?? null;
                        if (!empty($aiText)) {
                            // Sanitasi output AI agar bebas typo dan bebas format markdown cacat
                            $cleanedText = $this->sanitizeAiOutput($aiText);
                            return response()->json([
                                'success' => true,
                                'message' => $cleanedText,
                                'source' => $model,
                            ]);
                        }
                    } else {
                        Log::warning("Gemini API ({$model}) returned non-200: " . $response->status());
                    }
                } catch (\Exception $e) {
                    Log::error("Gemini API ({$model}) Exception: " . $e->getMessage());
                }
            }
        }

        // 4. Fallback Cerdas Context-Aware (Jika kuota/jaringan offline)
        $fallbackReply = $this->generateSmartFallback($userMessage, $memberName, $savingsSummary, $activeLoan);

        return response()->json([
            'success' => true,
            'message' => $fallbackReply,
            'source' => 'context-engine-fallback',
        ]);
    }

    /**
     * Generator Analisis Kelayakan Usaha AI (Digunakan di Form Pengajuan Pinjaman)
     */
    public function analyzeBusiness(Request $request)
    {
        $validated = $request->validate([
            'businessName' => 'required|string|max:255',
            'sector' => 'required|string|max:100',
            'capitalAmount' => 'required|numeric|min:500000',
            'tenorMonths' => 'nullable|integer|min:1|max:36',
        ]);

        $capital = (int) $validated['capitalAmount'];
        $sector = $validated['sector'];
        $businessName = $validated['businessName'];
        $tenor = (int) ($validated['tenorMonths'] ?? 3);

        $apiKey = env('GEMINI_API_KEY');
        $models = array_unique([
            env('GEMINI_MODEL', 'gemini-flash-lite-latest'),
            'gemini-flash-lite-latest',
            'gemini-3.5-flash-lite',
            'gemini-3.8-flash',
            'gemini-pro-latest',
            'gemini-flash-latest',
        ]);

        $prompt = "Buatlah analisis kelayakan finansial singkat untuk pengajuan pinjaman modal usaha koperasi di pedesaan Indramayu.\n"
            . "Nama Usaha: {$businessName}\n"
            . "Sektor: {$sector}\n"
            . "Modal Diajukan: Rp " . number_format($capital, 0, ',', '.') . "\n"
            . "Tenor Angsuran: {$tenor} bulan\n"
            . "ATURAN TATA BAHASA: Tulis dalam Bahasa Indonesia baku tanpa typo dan tanpa singkatan tidak resmi.\n"
            . "Format respon JSON murni dengan key: feasibilityScore (angka bulat 60-98), scoreLabel (string singkat misal 'Sangat Layak Dibiayai'), projectedMonthlyRevenue (angka bulat Rupiah), projectedMonthlyCost (angka bulat Rupiah), projectedNetProfit (angka bulat Rupiah), monthlyInstallment (angka bulat Rupiah), surplusMargin (angka bulat Rupiah), aiAdvice (string saran praktis dan ramah 2 kalimat untuk usaha di Indramayu, jika menggunakan penekanan gunakan format tebal markdown **kata penting** dengan benar).";

        if (!empty($apiKey)) {
            foreach ($models as $model) {
                try {
                    $endpoint = "https://generativelanguage.googleapis.com/v1beta/models/{$model}:generateContent?key={$apiKey}";
                    $response = Http::withOptions(['force_ip_resolve' => 'v4'])->timeout(12)->post($endpoint, [
                        'contents' => [
                            ['role' => 'user', 'parts' => [['text' => $prompt]]]
                        ],
                        'generationConfig' => [
                            'temperature' => 0.2,
                            'responseMimeType' => 'application/json',
                        ]
                    ]);

                    if ($response->successful()) {
                        $json = $response->json();
                        $content = $json['candidates'][0]['content']['parts'][0]['text'] ?? '';
                        $parsed = json_decode($content, true);
                        if ($parsed && isset($parsed['feasibilityScore'])) {
                            if (isset($parsed['aiAdvice'])) {
                                $parsed['aiAdvice'] = $this->sanitizeAiOutput($parsed['aiAdvice']);
                            }
                            return response()->json([
                                'success' => true,
                                'source' => $model,
                                'data' => array_merge([
                                    'businessName' => $businessName,
                                    'sector' => $sector,
                                    'capitalNeeded' => $capital,
                                ], $parsed),
                            ]);
                        }
                    } else {
                        Log::warning("analyzeBusiness Gemini ({$model}) non-200: " . $response->status());
                    }
                } catch (\Exception $e) {
                    Log::error("analyzeBusiness Gemini ({$model}) Error: " . $e->getMessage());
                }
            }
        }

        // Kalkulasi Matematis Default
        $monthlyRev = (int) ($capital * 0.85);
        $monthlyCost = (int) ($capital * 0.45);
        $monthlyProfit = $monthlyRev - $monthlyCost;
        $monthlyInst = (int) (($capital + 30000) / $tenor);
        $surplus = $monthlyProfit - $monthlyInst;

        return response()->json([
            'success' => true,
            'data' => [
                'businessName' => $businessName,
                'sector' => $sector,
                'capitalNeeded' => $capital,
                'feasibilityScore' => $surplus > 400000 ? 88 : 78,
                'scoreLabel' => $surplus > 400000 ? 'Sangat Layak Dibiayai' : 'Layak dengan Pendampingan',
                'projectedMonthlyRevenue' => $monthlyRev,
                'projectedMonthlyCost' => $monthlyCost,
                'projectedNetProfit' => $monthlyProfit,
                'monthlyInstallment' => $monthlyInst,
                'surplusMargin' => $surplus,
                'aiAdvice' => "Berdasarkan kalkulasi pasar Indramayu, usaha {$businessName} memiliki surplus bulanan sebesar Rp " . number_format($surplus, 0, ',', '.') . " setelah membayar cicilan koperasi. Rekomendasi: Disetujui.",
            ],
        ]);
    }

    private function generateSmartFallback($msg, $name, $savings, $activeLoan)
    {
        $lower = strtolower($msg);
        $sukarelaFmt = number_format($savings['sukarela'], 0, ',', '.');
        $totalSavingsFmt = number_format($savings['total'], 0, ',', '.');

        if (str_contains($lower, 'angsuran') || str_contains($lower, 'tagihan') || str_contains($lower, 'sisa')) {
            if ($activeLoan) {
                $remFmt = number_format($activeLoan->remaining_balance ?? $activeLoan->principal_amount, 0, ',', '.');
                $instFmt = number_format($activeLoan->monthly_installment, 0, ',', '.');
                return "Sampurasun Ibu {$name}! Berdasarkan buku keuangan koperasi, sisa pokok pinjaman aktif Anda untuk {$activeLoan->business_name} saat ini adalah Rp {$remFmt}. Angsuran bulanan sebesar Rp {$instFmt}. Pembayaran dapat dilakukan via transfer rekening koperasi atau Agen BRILink terdekat.";
            }
            return "Sampurasun Ibu {$name}, saat ini Anda tidak memiliki catatan pinjaman aktif di Koperasi PMI Indramayu. Anda berhak mengajukan Pinjaman Modal Usaha Produktif hingga Rp 15.000.000.";
        }

        if (str_contains($lower, 'simpanan') || str_contains($lower, 'saldo') || str_contains($lower, 'nabung')) {
            return "Sampurasun Ibu {$name}! Total simpanan Anda di koperasi saat ini sebesar Rp {$totalSavingsFmt} (Simpanan Sukarela: Rp {$sukarelaFmt}). Simpanan sukarela dapat Anda setorkan atau tarik sewaktu-waktu di kantor koperasi.";
        }

        if (str_contains($lower, 'bebek') || str_contains($lower, 'ternak') || str_contains($lower, 'warung') || str_contains($lower, 'usaha') || str_contains($lower, 'modal')) {
            return "Pilihan usaha yang sangat prospektif untuk daerah Indramayu, Ibu {$name}! Koperasi menyediakan fasilitas Pinjaman Modal Produktif dengan bunga ringan 0.8% flat per bulan. Anda bisa membuka menu Pinjaman di aplikasi ini untuk membuat Proposal Kelayakan Usaha AI secara instan.";
        }

        return "Sampurasun Ibu {$name}! Saya Sahabat AI Koperasi PMI Indramayu. Ada yang bisa saya bantu terkait cek sisa pinjaman, saldo simpanan, atau konsultasi rencana usaha desa Anda hari ini?";
    }

    /**
     * Sanitasi dan koreksi otomatis output AI agar bebas typo dan bebas markdown rusak
     */
    private function sanitizeAiOutput(string $text): string
    {
        // 1. Perbaiki asteris tripel atau nyasar
        $text = str_replace('***', '**', $text);

        // 2. Koreksi kata typo umum bahasa Indonesia & koperasi pedesaan
        $typoReplacements = [
            '/\bkoperasii\b/ui' => 'koperasi',
            '/\bkoperas\b/ui' => 'koperasi',
            '/\bsimpanan poko\b/ui' => 'simpanan pokok',
            '/\bangsurann\b/ui' => 'angsuran',
            '/\bcicilann\b/ui' => 'cicilan',
            '/\byg\b/ui' => 'yang',
            '/\bdgn\b/ui' => 'dengan',
            '/\butk\b/ui' => 'untuk',
            '/\bsdh\b/ui' => 'sudah',
            '/\btdk\b/ui' => 'tidak',
            '/\bblm\b/ui' => 'belum',
            '/\bbgt\b/ui' => 'begitu',
            '/\bsy\b/ui' => 'saya',
            '/\bskrg\b/ui' => 'sekarang',
            '/\bjt\b/ui' => 'juta',
            '/\brp\s*([0-9])/ui' => 'Rp $1',
        ];
        foreach ($typoReplacements as $pattern => $replacement) {
            $text = preg_replace($pattern, $replacement, $text);
        }

        // 3. Rapikan spasi sebelum tanda baca (, . ! ? :)
        $text = preg_replace('/\s+([,\.!\?:])/', '$1', $text);

        // 4. Pastikan pasangan ** selalu genap dan rapi (tidak meninggalkan ** gantung)
        $asteriskCount = substr_count($text, '**');
        if ($asteriskCount % 2 !== 0) {
            $lastPos = strrpos($text, '**');
            if ($lastPos !== false) {
                $text = substr_replace($text, '', $lastPos, 2);
            }
        }

        return trim($text);
    }
}

