<?php

namespace App\Http\Controllers\Ai;

use App\Http\Controllers\Controller;
use App\Models\Pinjaman\JenisPinjaman;
use App\Models\Pinjaman\Pinjaman;
use App\Models\Simpanan\JenisSimpanan;
use App\Models\Simpanan\TransaksiSimpanan;
use App\Services\CmsAiAssistantService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Throwable;

class AiConsultantController extends Controller
{
    /**
     * Endpoint Chat Sahabat AI (Konsultan Finansial & Usaha Mikro Koperasi).
     */
    public function chat(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'message' => ['required', 'string', 'max:1500'],
            'style' => ['nullable', 'string', 'max:150'],
            'history' => ['nullable', 'array', 'max:20'],
        ]);

        $user = auth('api')->user() ?? $request->user('api');
        $user?->loadMissing(['peran', 'anggota']);

        $userMessage = trim((string) $validated['message']);
        $style = (string) ($validated['style'] ?? 'Ramah Khas Indramayu (Sampurasun)');

        $anggota = $user?->anggota;
        $savingsSummary = $this->resolveSavingsSummary($anggota?->id_anggota);
        $activeLoan = $this->resolveActiveLoan($anggota?->id_anggota);
        $loanDetails = $this->extractLoanDetails($activeLoan);
        $coopRules = $this->resolveCooperativeRules();

        $memberContext = [
            'name' => $anggota?->nama_lengkap ?? $user?->name ?? 'Anggota Koperasi',
            'honorific' => $this->resolveHonorific($anggota?->jenis_kelamin),
            'role' => $user?->peran?->nama ?? 'anggota',
            'nik' => $anggota?->nik ?? '-',
            'address' => $anggota?->alamat ?? 'Indramayu',
            'occupation' => $anggota?->pekerjaan ?? 'Wirausaha / Purna PMI',
            'organization' => $anggota?->nama_perusahaan ?? 'Koperasi PMI Indramayu',
            'membership_status' => $anggota?->status_keanggotaan ?? 'aktif',
            'access_level' => (int) ($anggota?->level_akses ?? 0),
        ];

        $systemPrompt = $this->buildSystemPrompt(
            $style,
            $memberContext,
            $savingsSummary,
            $loanDetails,
            $coopRules
        );

        $contents = [];
        if (!empty($validated['history']) && is_array($validated['history'])) {
            foreach (array_slice($validated['history'], -8) as $turn) {
                if (!is_array($turn)) {
                    continue;
                }
                $role = strtolower((string) ($turn['role'] ?? 'user'));
                $text = trim((string) ($turn['text'] ?? ''));
                if ($text === '') {
                    continue;
                }
                $contents[] = [
                    'role' => $role === 'model' || $role === 'ai' ? 'model' : 'user',
                    'parts' => [['text' => $text]],
                ];
            }
        }
        $contents[] = [
            'role' => 'user',
            'parts' => [['text' => $userMessage]],
        ];

        $apiKey = (string) (config('services.gemini.key') ?: env('GEMINI_API_KEY', ''));
        $models = $this->resolveActiveModels();
        $startedAt = microtime(true);

        if ($apiKey !== '') {
            foreach ($models as $model) {
                if ((microtime(true) - $startedAt) >= 18.0) {
                    Log::info("Gemini chat budget exceeded before trying {$model}; using context fallback.");
                    break;
                }

                try {
                    $endpoint = "https://generativelanguage.googleapis.com/v1beta/models/{$model}:generateContent?key={$apiKey}";
                    $response = Http::withOptions(['force_ip_resolve' => 'v4'])
                        ->connectTimeout(3)
                        ->timeout(8)
                        ->post($endpoint, [
                            'systemInstruction' => [
                                'parts' => [['text' => $systemPrompt]],
                            ],
                            'contents' => $contents,
                            'generationConfig' => [
                                'temperature' => 0.3,
                                'topP' => 0.9,
                                'topK' => 40,
                                'maxOutputTokens' => 1400,
                            ],
                        ]);

                    if ($response->successful()) {
                        $json = $response->json();
                        $aiText = $this->extractGeminiText(is_array($json) ? $json : []);
                        if ($aiText !== null && $aiText !== '') {
                            $cleanedText = $this->sanitizeAiOutput($aiText);
                            return $this->success($cleanedText, [
                                'reply' => $cleanedText,
                                'source' => $model,
                            ]);
                        }
                    } else {
                        Log::warning("Gemini API ({$model}) HTTP {$response->status()}: " . substr($response->body(), 0, 300));
                    }
                } catch (Throwable $e) {
                    Log::error("Gemini API ({$model}) exception: " . $e->getMessage());
                }
            }
        }

        $fallbackReply = $this->generateSmartFallback(
            $userMessage,
            $style,
            $memberContext,
            $savingsSummary,
            $loanDetails,
            $coopRules
        );

        return $this->success($fallbackReply, [
            'reply' => $fallbackReply,
            'source' => 'context-engine-fallback',
        ]);
    }

    /**
     * Generator Analisis Kelayakan Usaha AI (Form Pengajuan Pinjaman Mobile).
     */
    public function analyzeBusiness(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'businessName' => ['required', 'string', 'max:255'],
            'sector' => ['required', 'string', 'max:120'],
            'capitalAmount' => ['required', 'numeric', 'min:100000'],
            'tenorMonths' => ['nullable', 'integer', 'min:1', 'max:36'],
        ]);

        $capital = (int) $validated['capitalAmount'];
        $sector = (string) $validated['sector'];
        $businessName = (string) $validated['businessName'];
        $tenor = (int) ($validated['tenorMonths'] ?? 3);

        $apiKey = (string) (config('services.gemini.key') ?: env('GEMINI_API_KEY', ''));
        $models = $this->resolveActiveModels();

        $prompt = "Buatlah analisis kelayakan finansial singkat untuk pengajuan pinjaman modal usaha koperasi di pedesaan Indramayu.\n"
            . "Nama Usaha: {$businessName}\n"
            . "Sektor: {$sector}\n"
            . "Modal Diajukan: Rp " . number_format($capital, 0, ',', '.') . "\n"
            . "Tenor Angsuran: {$tenor} bulan\n"
            . "ATURAN TATA BAHASA: Bahasa Indonesia baku bebas typo.\n"
            . "Kembalikan JSON murni dengan key: feasibilityScore (integer 60-98), scoreLabel (string singkat misal 'Sangat Layak Dibiayai'), projectedMonthlyRevenue (integer Rupiah), projectedMonthlyCost (integer Rupiah), projectedNetProfit (integer Rupiah), monthlyInstallment (integer Rupiah), surplusMargin (integer Rupiah), aiAdvice (string 2 kalimat saran praktis & ramah untuk usaha di Indramayu).";

        if ($apiKey !== '') {
            foreach ($models as $model) {
                try {
                    $endpoint = "https://generativelanguage.googleapis.com/v1beta/models/{$model}:generateContent?key={$apiKey}";
                    $response = Http::withOptions(['force_ip_resolve' => 'v4'])
                        ->timeout(15)
                        ->post($endpoint, [
                            'contents' => [
                                ['role' => 'user', 'parts' => [['text' => $prompt]]],
                            ],
                            'generationConfig' => [
                                'temperature' => 0.2,
                                'responseMimeType' => 'application/json',
                            ],
                        ]);

                    if ($response->successful()) {
                        $json = $response->json();
                        $content = $this->extractGeminiText(is_array($json) ? $json : []) ?? '';
                        $parsed = json_decode((string) $content, true);
                        if (is_array($parsed) && isset($parsed['feasibilityScore'])) {
                            if (isset($parsed['aiAdvice']) && is_string($parsed['aiAdvice'])) {
                                $parsed['aiAdvice'] = $this->sanitizeAiOutput($parsed['aiAdvice']);
                            }
                            return $this->success('Analisis kelayakan usaha Gemini AI berhasil dihitung.', array_merge([
                                'businessName' => $businessName,
                                'sector' => $sector,
                                'capitalNeeded' => $capital,
                                'source' => $model,
                            ], $parsed));
                        }
                    } else {
                        Log::warning("analyzeBusiness Gemini ({$model}) HTTP {$response->status()}");
                    }
                } catch (Throwable $e) {
                    Log::error("analyzeBusiness Gemini ({$model}) exception: " . $e->getMessage());
                }
            }
        }

        $monthlyRev = (int) round($capital * 0.85);
        $monthlyCost = (int) round($capital * 0.45);
        $monthlyProfit = $monthlyRev - $monthlyCost;
        $monthlyInst = (int) round(($capital + 30000) / max(1, $tenor));
        $surplus = $monthlyProfit - $monthlyInst;

        return $this->success('Analisis kelayakan usaha berhasil dihitung.', [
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
            'source' => 'fallback-calculator',
            'aiAdvice' => "Berdasarkan kalkulasi pasar pedesaan Indramayu, usaha **{$businessName}** diproyeksikan menghasilkan surplus **Rp " . number_format(max(0, $surplus), 0, ',', '.') . "**/bulan setelah membayar cicilan koperasi. Jaga disiplin pencatatan kas harian dan sisihkan ke **Simpanan Sukarela**.",
        ]);
    }

    /**
     * AI Vision OCR Scanner untuk memverifikasi struk transfer / bukti bayar DOKU Sandbox.
     */
    public function scanReceipt(Request $request): JsonResponse
    {
        $validated = $request->validate([
            'image_base64' => ['nullable', 'string'],
            'expected_nominal' => ['nullable', 'numeric', 'min:0'],
        ]);

        $expectedNominal = (int) round((float) ($validated['expected_nominal'] ?? 0));
        $rawImage = trim((string) ($validated['image_base64'] ?? ''));

        $mimeType = 'image/jpeg';
        $base64Data = '';
        if ($rawImage !== '') {
            if (preg_match('/^data:(image\/[a-zA-Z0-9.+-]+);base64,(.*)$/s', $rawImage, $matches)) {
                $mimeType = strtolower($matches[1]);
                $base64Data = preg_replace('/\s+/', '', $matches[2]) ?? '';
            } else {
                $base64Data = preg_replace('/\s+/', '', $rawImage) ?? '';
            }
        }

        if ($base64Data === '' || base64_decode($base64Data, true) === false) {
            return $this->failure(
                'Silakan pilih atau ambil foto bukti pembayaran terlebih dahulu agar dapat dipindai AI OCR.',
                null,
                422
            );
        }

        $apiKey = (string) (config('services.gemini.key') ?: env('GEMINI_API_KEY', ''));
        $models = $this->resolveActiveModels();

        $prompt = "Anda adalah sistem AI Vision OCR untuk memverifikasi bukti pembayaran Koperasi Desa PMI Indramayu "
            . "(mendukung struk transfer bank, agen BRILink, QRIS, Virtual Account, maupun bukti pembayaran DOKU Sandbox).\n"
            . "Bacalah gambar struk/bukti bayar terlampir secara jujur sesuai angka dan teks yang terlihat (jangan mengarang angka).\n"
            . "Kembalikan JSON murni TANPA markdown dengan key:\n"
            . "- detectedAmount (integer nominal Rupiah total yang tertera tanpa titik/koma, misal 100000; isi 0 jika tidak terlihat)\n"
            . "- detectedDate (string tanggal transaksi format DD/MM/YYYY dari struk, atau '-' jika tidak terbaca)\n"
            . "- referenceNumber (string nomor referensi/kode bayar/invoice pada struk, atau '-' jika tidak ada)\n"
            . "- senderBank (string kanal/bank pengirim yang terbaca, misal 'BRI BRILink', 'DOKU QRIS Sandbox', 'Mandiri')\n"
            . "- recipientBank (string merchant/rekening tujuan yang terbaca pada struk)\n"
            . "- confidenceScore (float antara 0.0 hingga 0.99 seberapa jelas struk terbaca sebagai bukti pembayaran sah)\n"
            . "- summaryNote (string 1 kalimat singkat Bahasa Indonesia tentang hasil baca struk)";

        if ($apiKey !== '') {
            foreach ($models as $model) {
                try {
                    $endpoint = "https://generativelanguage.googleapis.com/v1beta/models/{$model}:generateContent?key={$apiKey}";
                    $response = Http::withOptions(['force_ip_resolve' => 'v4'])
                        ->timeout(20)
                        ->post($endpoint, [
                            'contents' => [
                                [
                                    'role' => 'user',
                                    'parts' => [
                                        ['text' => $prompt],
                                        [
                                            'inlineData' => [
                                                'mimeType' => $mimeType,
                                                'data' => $base64Data,
                                            ],
                                        ],
                                    ],
                                ],
                            ],
                            'generationConfig' => [
                                'temperature' => 0.1,
                                'responseMimeType' => 'application/json',
                            ],
                        ]);

                    if ($response->successful()) {
                        $json = $response->json();
                        $content = $this->extractGeminiText(is_array($json) ? $json : []) ?? '';
                        $cleanJson = preg_replace('/^```json\s*|\s*```$/i', '', trim($content)) ?? $content;
                        $parsed = json_decode($cleanJson, true);

                        if (is_array($parsed) && array_key_exists('detectedAmount', $parsed)) {
                            $detectedAmount = (int) round((float) preg_replace('/[^\d.]/', '', (string) ($parsed['detectedAmount'] ?? 0)));
                            $confidence = max(0.0, min(0.99, (float) ($parsed['confidenceScore'] ?? 0.85)));
                            $isMatching = $expectedNominal > 0
                                ? ($detectedAmount === $expectedNominal)
                                : ($detectedAmount > 0);

                            return $this->success('Pemindaian struk AI Vision OCR berhasil.', [
                                'detectedAmount' => $detectedAmount,
                                'detectedDate' => (string) ($parsed['detectedDate'] ?? now()->format('d/m/Y')),
                                'referenceNumber' => (string) ($parsed['referenceNumber'] ?? '-'),
                                'senderBank' => (string) ($parsed['senderBank'] ?? 'Bank / E-Wallet'),
                                'recipientBank' => (string) ($parsed['recipientBank'] ?? 'Koperasi PMI Indramayu'),
                                'confidenceScore' => round($confidence, 2),
                                'isAmountMatching' => $isMatching,
                                'summaryNote' => (string) ($parsed['summaryNote'] ?? ''),
                                'source' => $model,
                            ]);
                        }
                    } else {
                        Log::warning("Gemini OCR ({$model}) HTTP {$response->status()}: " . substr($response->body(), 0, 300));
                    }
                } catch (Throwable $e) {
                    Log::error("Gemini OCR ({$model}) exception: " . $e->getMessage());
                }
            }
        }

        return $this->success('Layanan AI Vision OCR sementara tidak terjangkau; silakan lanjutkan verifikasi manual pengurus.', [
            'detectedAmount' => 0,
            'detectedDate' => now()->format('d/m/Y'),
            'referenceNumber' => '-',
            'senderBank' => 'Tidak terbaca otomatis',
            'recipientBank' => 'Koperasi PMI Indramayu',
            'confidenceScore' => 0.0,
            'isAmountMatching' => false,
            'summaryNote' => 'Layanan Gemini Vision sementara tidak terjangkau. Bukti tetap dapat dikirim untuk diverifikasi bendahara.',
            'source' => 'ocr-unavailable-fallback',
        ]);
    }

    /**
     * Endpoint Asisten Konten CMS Pengurus (Opsi A Hybrid: teks terstruktur + generate/rekomendasi foto).
     */
    public function cmsAssistant(Request $request, CmsAiAssistantService $assistantService): JsonResponse
    {
        $validated = $request->validate([
            'prompt' => ['required', 'string', 'max:1500'],
            'target' => ['nullable', 'string', 'in:notification,news,hero,service,faq,general'],
            'generate_image' => ['nullable', 'boolean'],
            'history' => ['nullable', 'array', 'max:12'],
        ]);

        $user = auth('api')->user() ?? $request->user('api');
        $user?->loadMissing('peran');
        $roleName = (string) ($user?->peran?->nama ?? 'pengurus');

        $target = (string) ($validated['target'] ?? 'news');
        $generateImage = array_key_exists('generate_image', $validated)
            ? (bool) $validated['generate_image']
            : in_array($target, ['news', 'hero'], true);

        $result = $assistantService->generateDraft(
            prompt: trim((string) $validated['prompt']),
            target: $target,
            generateImage: $generateImage,
            history: is_array($validated['history'] ?? null) ? $validated['history'] : [],
            officerRole: $roleName
        );

        return $this->success('Draf konten CMS berhasil disiapkan.', $result);
    }

    private function resolveActiveModels(): array
    {
        $configured = (string) (config('services.gemini.model') ?: env('GEMINI_MODEL', 'gemini-flash-lite-latest'));
        $deprecated = ['gemini-2.5-flash', 'gemini-2.0-flash', 'gemini-2.5-flash-lite'];
        if (in_array($configured, $deprecated, true)) {
            $configured = 'gemini-flash-lite-latest';
        }

        return array_values(array_unique(array_filter([
            $configured,
            'gemini-flash-lite-latest',
            'gemini-3.8-flash',
            'gemini-3.5-flash-lite',
            'gemini-flash-latest',
        ])));
    }

    private function extractGeminiText(array $json): ?string
    {
        $parts = $json['candidates'][0]['content']['parts'] ?? [];
        if (!is_array($parts) || $parts === []) {
            return null;
        }

        $buffer = '';
        foreach ($parts as $part) {
            if (!is_array($part) || !empty($part['thought'])) {
                continue;
            }
            if (isset($part['text']) && is_string($part['text'])) {
                $buffer .= $part['text'];
            }
        }

        $trimmed = trim($buffer);
        return $trimmed !== '' ? $trimmed : null;
    }

    private function resolveHonorific(?string $gender): string
    {
        $g = strtolower(trim((string) $gender));
        if (str_contains($g, 'perempuan') || $g === 'p') {
            return 'Ibu';
        }
        if (str_contains($g, 'laki') || $g === 'l') {
            return 'Bapak';
        }
        return 'Bapak/Ibu';
    }

    private function formatGreeting(string $style, string $honorific, string $name): string
    {
        $lowerStyle = strtolower($style);
        if (str_contains($lowerStyle, 'formal') || str_contains($lowerStyle, 'ringkas')) {
            return "Yth. {$honorific} **{$name}**,";
        }
        if (str_contains($lowerStyle, 'mentor') || str_contains($lowerStyle, 'bisnis')) {
            return "Halo {$honorific} **{$name}**, rekan wirausaha!";
        }
        return "Sampurasun {$honorific} **{$name}**!";
    }

    private function resolveSavingsSummary(?int $idAnggota): array
    {
        if (!$idAnggota) {
            return ['pokok' => 0.0, 'wajib' => 0.0, 'sukarela' => 0.0, 'total' => 0.0, 'pending' => 0.0];
        }

        $rows = TransaksiSimpanan::query()
            ->with('simpanan.jenisSimpanan')
            ->where('id_anggota', $idAnggota)
            ->whereIn('status', ['diterima', 'menunggu'])
            ->get();

        $pokok = 0.0;
        $wajib = 0.0;
        $sukarela = 0.0;
        $pending = 0.0;

        foreach ($rows as $row) {
            $nominal = (float) $row->nominal;
            $status = strtolower((string) $row->status);
            $isWithdraw = strtolower((string) $row->jenis_transaksi) === 'tarik';

            if ($status === 'menunggu') {
                if (!$isWithdraw) {
                    $pending += $nominal;
                }
                continue;
            }

            $signed = $isWithdraw ? -$nominal : $nominal;
            $kode = strtoupper((string) ($row->simpanan?->jenisSimpanan?->kode ?? ''));

            if (str_contains($kode, 'POKOK')) {
                $pokok += $signed;
            } elseif (str_contains($kode, 'WAJIB')) {
                $wajib += $signed;
            } else {
                $sukarela += $signed;
            }
        }

        $pokok = max(0.0, $pokok);
        $wajib = max(0.0, $wajib);
        $sukarela = max(0.0, $sukarela);

        return [
            'pokok' => $pokok,
            'wajib' => $wajib,
            'sukarela' => $sukarela,
            'total' => $pokok + $wajib + $sukarela,
            'pending' => $pending,
        ];
    }

    private function resolveActiveLoan(?int $idAnggota): ?Pinjaman
    {
        if (!$idAnggota) {
            return null;
        }

        return Pinjaman::query()
            ->with(['jenisPinjaman', 'periode.angsuran'])
            ->where('id_anggota', $idAnggota)
            ->whereIn('status', ['aktif', 'disetujui', 'diajukan'])
            ->orderByDesc('id_pinjaman')
            ->first();
    }

    private function extractLoanDetails(?Pinjaman $activeLoan): ?array
    {
        if (!$activeLoan) {
            return null;
        }

        $allInstallments = $activeLoan->periode
            ->flatMap(fn($p) => $p->angsuran)
            ->sortBy('nomor_angsuran')
            ->values();

        $paidCount = 0;
        $overdueList = [];
        $unpaidList = [];

        foreach ($allInstallments as $inst) {
            $st = strtolower((string) $inst->status);
            $sisaTagihan = (float) ($inst->sisa_tagihan ?? $inst->total_tagihan ?? 0);
            if (in_array($st, ['lunas', 'dibayar'], true) || $sisaTagihan <= 0) {
                $paidCount++;
                continue;
            }

            $unpaidList[] = $inst;
            $isOverdue = $st === 'terlambat'
                || ($inst->tanggal_jatuh_tempo && $inst->tanggal_jatuh_tempo->isPast());
            if ($isOverdue) {
                $overdueList[] = $inst;
            }
        }

        $nextDue = $unpaidList[0] ?? null;
        $pokokPinjaman = (float) ($activeLoan->jumlah_pokok_disetujui ?? $activeLoan->jumlah_pokok_pengajuan ?? 0);
        $sisaPinjaman = (float) ($activeLoan->sisa_pinjaman ?? $activeLoan->total_kewajiban ?? $pokokPinjaman);
        $tenor = (int) ($activeLoan->tenor_bulan_disetujui ?? $activeLoan->tenor_bulan_diajukan ?? 3);

        $overdueTotal = array_reduce(
            $overdueList,
            fn(float $carry, $inst) => $carry + (float) ($inst->sisa_tagihan ?? $inst->total_tagihan ?? 0),
            0.0
        );

        return [
            'nomor' => (string) ($activeLoan->nomor_pengajuan ?? ('PJM-' . $activeLoan->id_pinjaman)),
            'status' => strtolower((string) $activeLoan->status),
            'skema' => strtolower((string) ($activeLoan->skema_pembayaran ?? 'tetap')),
            'tujuan' => trim((string) ($activeLoan->tujuan ?? 'Modal Usaha')) ?: 'Modal Usaha',
            'jenis' => (string) ($activeLoan->jenisPinjaman?->nama ?? 'Pinjaman Produktif'),
            'pokok' => $pokokPinjaman,
            'sisa_pinjaman' => $sisaPinjaman,
            'tenor' => $tenor,
            'total_installments' => $allInstallments->count(),
            'paid_count' => $paidCount,
            'unpaid_count' => count($unpaidList),
            'overdue_count' => count($overdueList),
            'overdue_total' => $overdueTotal,
            'next_due' => $nextDue ? [
                'nomor' => (int) $nextDue->nomor_angsuran,
                'nominal' => (float) ($nextDue->sisa_tagihan > 0 ? $nextDue->sisa_tagihan : $nextDue->total_tagihan),
                'due_date' => $nextDue->tanggal_jatuh_tempo ? $nextDue->tanggal_jatuh_tempo->format('d M Y') : '-',
                'status' => strtolower((string) $nextDue->status),
            ] : null,
        ];
    }

    private function resolveCooperativeRules(): array
    {
        $savingsTypes = [];
        $loanProducts = [];

        try {
            $savingsTypes = JenisSimpanan::query()
                ->where('status_aktif', true)
                ->orderBy('id_jenis_simpanan')
                ->get()
                ->map(fn($s) => [
                    'kode' => (string) $s->kode,
                    'nama' => (string) $s->nama,
                    'nominal_standar' => $s->nominal_standar !== null ? (float) $s->nominal_standar : null,
                    'minimal_setoran' => (float) ($s->minimal_setoran ?? 5000),
                    'bisa_ditarik' => (bool) $s->bisa_ditarik,
                    'deskripsi' => (string) ($s->deskripsi ?? ''),
                ])
                ->all();

            $loanProducts = JenisPinjaman::query()
                ->where('status', 'aktif')
                ->orderBy('id_jenis_pinjaman')
                ->get()
                ->map(fn($p) => [
                    'nama' => (string) $p->nama,
                    'min' => (float) $p->minimal_pinjaman,
                    'max' => (float) $p->maksimal_pinjaman,
                    'jasa' => (float) $p->persentase_jasa,
                    'admin' => (float) $p->biaya_administrasi,
                    'periode_bulan' => (int) ($p->periode_biaya_bulan ?? 3),
                    'min_tenor' => (int) ($p->minimal_tenor ?? 1),
                    'max_tenor' => (int) ($p->maksimal_tenor ?? 12),
                ])
                ->all();
        } catch (Throwable $e) {
            Log::warning('resolveCooperativeRules failed: ' . $e->getMessage());
        }

        return [
            'savings' => $savingsTypes,
            'loans' => $loanProducts,
        ];
    }

    private function buildSystemPrompt(
        string $style,
        array $member,
        array $savingsSummary,
        ?array $loanDetails,
        array $coopRules
    ): string {
        $name = $member['name'];
        $honorific = $member['honorific'];
        $lowerStyle = strtolower($style);

        if (str_contains($lowerStyle, 'formal') || str_contains($lowerStyle, 'ringkas')) {
            $styleInstruction = "GAYA BAHASA & TONE (WAJIB DIIKUTI):\n"
                . "- Gunakan Bahasa Indonesia formal, baku, profesional, dan ringkas layaknya lembaga keuangan terpercaya.\n"
                . "- Sapa anggota di awal dengan tepat: 'Yth. {$honorific} {$name},'.";
        } elseif (str_contains($lowerStyle, 'mentor') || str_contains($lowerStyle, 'bisnis')) {
            $styleInstruction = "GAYA BAHASA & TONE (WAJIB DIIKUTI):\n"
                . "- Berperan sebagai Mentor & Penasihat Bisnis UMKM / Keuangan Mikro.\n"
                . "- Sapa anggota di awal dengan: 'Halo {$honorific} {$name}, rekan wirausaha!'.\n"
                . "- Berikan analisis praktis arus kas, perputaran modal, margin laba, dan kapasitas cicilan.";
        } else {
            $styleInstruction = "GAYA BAHASA & TONE (WAJIB DIIKUTI):\n"
                . "- Ramah, santun, hangat, dan solutif khas kearifan lokal Indramayu.\n"
                . "- Sapa anggota di awal dengan: 'Sampurasun {$honorific} {$name}!'.";
        }

        $savingsLines = [];
        foreach ($coopRules['savings'] as $sp) {
            $std = $sp['nominal_standar'] !== null ? 'Rp ' . number_format($sp['nominal_standar'], 0, ',', '.') : 'fleksibel (min. Rp ' . number_format($sp['minimal_setoran'], 0, ',', '.') . ')';
            $savingsLines[] = "  * {$sp['nama']} ({$sp['kode']}): standar {$std}. {$sp['deskripsi']}";
        }
        $savingsRuleText = $savingsLines !== []
            ? implode("\n", $savingsLines)
            : "  * Simpanan Pokok: Rp 100.000 awal s.d. Rp 1.000.000 penuh.\n  * Simpanan Wajib: Rp 5.000/bulan.\n  * Simpanan Sukarela: bebas disetor/ditarik minimal Rp 5.000.";

        $loanLines = [];
        foreach ($coopRules['loans'] as $lp) {
            $loanLines[] = "  * {$lp['nama']}: plafon Rp " . number_format($lp['min'], 0, ',', '.')
                . " s.d. Rp " . number_format($lp['max'], 0, ',', '.')
                . ", jasa {$lp['jasa']}%/bulan, admin Rp " . number_format($lp['admin'], 0, ',', '.')
                . "/{$lp['periode_bulan']} bulan, tenor {$lp['min_tenor']}-{$lp['max_tenor']} bulan.";
        }
        $loanRuleText = $loanLines !== []
            ? implode("\n", $loanLines)
            : "  * Pinjaman Reguler: jasa 1%/bulan, admin Rp 30.000/3 bulan, tenor 1-12 bulan.";

        $pendingNote = $savingsSummary['pending'] > 0
            ? " (ditambah Rp " . number_format($savingsSummary['pending'], 0, ',', '.') . " menunggu verifikasi bendahara)"
            : '';

        $prompt = "Anda adalah 'Sahabat AI', asisten cerdas resmi dan konsultan usaha mikro untuk Koperasi Jasa Peduli Buruh Migran Indramayu.\n\n"
            . "{$styleInstruction}\n\n"
            . "ATURAN & PRODUK RESMI KOPERASI (BASIS DATA AKTUAL):\n"
            . "- Lokasi Kantor: Desa Karanganyar, Kecamatan Pasekan, Kabupaten Indramayu.\n"
            . "- Leveling Keanggotaan (berdasarkan Simpanan Pokok diterima): Level 0 (< Rp 100.000), Level 1 (Rp 100.000 s.d. < Rp 500.000 = anggota aktif & Simpanan Wajib terbuka), Level 2 (Rp 500.000 s.d. < Rp 1.000.000 = akses pembiayaan terbuka), Level 3 (>= Rp 1.000.000 = akses penuh semua layanan koperasi).\n"
            . "- Jenis Simpanan:\n{$savingsRuleText}\n"
            . "- Produk Pinjaman Aktif:\n{$loanRuleText}\n"
            . "- Kanal Transaksi Resmi: Transfer Bank, QRIS DOKU, Agen BRILink, atau Tunai melalui Bendahara di kantor koperasi.\n\n"
            . "DATA KEUANGAN REALTIME ANGGOTA:\n"
            . "- Nama Anggota: {$name} (NIK: {$member['nik']}, Peran: {$member['role']})\n"
            . "- Pekerjaan / Usaha: {$member['occupation']} ({$member['organization']})\n"
            . "- Domisili: {$member['address']}\n"
            . "- Status Keanggotaan: {$member['membership_status']} | Level Akses: Level {$member['access_level']}\n"
            . "- Total Simpanan Diterima: Rp " . number_format($savingsSummary['total'], 0, ',', '.')
            . " (Pokok: Rp " . number_format($savingsSummary['pokok'], 0, ',', '.')
            . ", Wajib: Rp " . number_format($savingsSummary['wajib'], 0, ',', '.')
            . ", Sukarela: Rp " . number_format($savingsSummary['sukarela'], 0, ',', '.') . "){$pendingNote}\n";

        if ($loanDetails) {
            $prompt .= "- Pinjaman Aktif ({$loanDetails['nomor']}, status: {$loanDetails['status']}, skema: {$loanDetails['skema']}): {$loanDetails['tujuan']} ({$loanDetails['jenis']})\n"
                . "- Pokok Pinjaman: Rp " . number_format($loanDetails['pokok'], 0, ',', '.')
                . " | Tenor: {$loanDetails['tenor']} bulan"
                . " | Sisa Pokok Pinjaman: Rp " . number_format($loanDetails['sisa_pinjaman'], 0, ',', '.') . "\n"
                . "- Progres Angsuran: {$loanDetails['paid_count']} dari {$loanDetails['total_installments']} angsuran lunas"
                . ($loanDetails['overdue_count'] > 0
                    ? " (PERHATIAN: {$loanDetails['overdue_count']} angsuran berstatus TERLAMBAT dengan total tagihan tertunggak Rp " . number_format($loanDetails['overdue_total'], 0, ',', '.') . ").\n"
                    : ".\n");

            if ($loanDetails['next_due']) {
                $nd = $loanDetails['next_due'];
                $prompt .= "- Tagihan Berikutnya: Bulan ke-{$nd['nomor']} sebesar Rp "
                    . number_format($nd['nominal'], 0, ',', '.')
                    . " (jatuh tempo {$nd['due_date']}, status: {$nd['status']}).\n";
            }
        } else {
            $prompt .= "- Pinjaman Aktif: Tidak ada pinjaman berjalan saat ini.\n";
        }

        $prompt .= "\nINSTRUKSI WAJIB KUALITAS & FORMAT:\n"
            . "1. Jawab tepat sasaran sesuai permintaan user berdasarkan DATA KEUANGAN REALTIME dan ATURAN RESMI di atas. Jangan mengarang angka pinjaman/simpanan lain.\n"
            . "2. Jika user meminta menghitung modal usaha atau mencatat omset/pengeluaran kas warung, langsung berikan rincian perhitungan angka yang rapi, selisih laba/surplus bersih, dan saran praktis yang membumi.\n"
            . "3. Jika anggota menanyakan pinjaman baru sementara masih ada angsuran terlambat, sampaikan dengan santun bahwa pelunasan angsuran tertunggak menjadi prioritas sebelum pengajuan berikutnya.\n"
            . "4. DILARANG memakai heading Markdown (#, ##, ###), garis pemisah (---), tabel (|---|), atau backtick (`). Gunakan teks biasa, bullet '- ', penomoran '1. 2. 3.', dan bold '**teks**' yang selalu berpasangan.\n"
            . "5. Panjang jawaban ideal untuk layar HP: ringkas, terstruktur, maksimal sekitar 150-220 kata dan selalu tuntas sampai titik akhir kalimat.";

        return $prompt;
    }

    private function generateSmartFallback(
        string $msg,
        string $style,
        array $member,
        array $savings,
        ?array $loanDetails,
        array $coopRules
    ): string {
        $lower = strtolower($msg);
        $greeting = $this->formatGreeting($style, $member['honorific'], $member['name']);
        $pokokFmt = number_format($savings['pokok'], 0, ',', '.');
        $wajibFmt = number_format($savings['wajib'], 0, ',', '.');
        $sukarelaFmt = number_format($savings['sukarela'], 0, ',', '.');
        $totalSavingsFmt = number_format($savings['total'], 0, ',', '.');

        // 1. Catat Kas Warung / Omset & Belanja Stok
        if (str_contains($lower, 'catat') || str_contains($lower, 'omset') || str_contains($lower, 'omzet') || str_contains($lower, 'penjualan') || str_contains($lower, 'belanja') || str_contains($lower, 'kas warung')) {
            $omset = $this->extractAmountNearKeyword($msg, ['omset', 'omzet', 'penjualan', 'masuk', 'pemasukan']);
            $belanja = $this->extractAmountNearKeyword($msg, ['belanja', 'stok', 'kulak', 'keluar', 'pengeluaran', 'modal']);

            if ($omset > 0 || $belanja > 0) {
                $surplus = $omset - $belanja;
                $marginPct = $omset > 0 ? round(($surplus / $omset) * 100, 1) : 0.0;
                $tabungSarankan = $surplus > 0 ? (int) (round(($surplus * 0.2) / 1000) * 1000) : 0;

                $reply = "{$greeting} Berikut ringkasan pencatatan kas usaha harian Anda:\n"
                    . "- **Pemasukan / Omset:** Rp " . number_format($omset, 0, ',', '.') . "\n"
                    . "- **Pengeluaran Belanja Stok:** Rp " . number_format($belanja, 0, ',', '.') . "\n"
                    . "- **Surplus Kas Harian:** **Rp " . number_format($surplus, 0, ',', '.') . "**"
                    . ($omset > 0 ? " (margin sekitar {$marginPct}%)" : '') . "\n\n";

                if ($surplus > 0 && $loanDetails && $loanDetails['next_due']) {
                    $nd = $loanDetails['next_due'];
                    $reply .= "Saran pengelolaan: sisihkan minimal **Rp " . number_format(max(10000, $tabungSarankan), 0, ',', '.')
                        . "** hari ini untuk cadangan cicilan **{$loanDetails['nomor']}** (tagihan ke-{$nd['nomor']} sebesar **Rp "
                        . number_format($nd['nominal'], 0, ',', '.') . "**) dan tabungan **Simpanan Sukarela**. "
                        . "Untuk menyetor resmi ke rekening koperasi, gunakan menu **Simpanan > Setor** atau **Pinjaman > Bayar Angsuran**.";
                } elseif ($surplus > 0) {
                    $reply .= "Kas usaha hari ini positif! Sisihkan sekitar 20% (**Rp " . number_format(max(5000, $tabungSarankan), 0, ',', '.')
                        . "**) ke **Simpanan Sukarela** melalui menu **Simpanan > Setor** agar modal cadangan warung terus bertumbuh.";
                } else {
                    $reply .= "Pengeluaran stok hari ini masih lebih besar dari omset karena pengisian barang. Catat stok masuk agar perputaran modal besok tetap terpantau.";
                }

                return $reply;
            }

            return "{$greeting} Anda dapat menuliskan angka pemasukan dan pengeluaran harian, misalnya: \"Omset hari ini Rp 350.000 dan belanja stok Rp 200.000\", agar saya langsung menghitung laba bersih dan porsi tabungan usaha Anda.";
        }

        // 2. Sisa Angsuran & Jadwal Pinjaman
        if (str_contains($lower, 'angsuran') || str_contains($lower, 'tagihan') || str_contains($lower, 'cicilan') || str_contains($lower, 'jadwal') || (str_contains($lower, 'sisa') && str_contains($lower, 'pinjam'))) {
            if ($loanDetails) {
                $sisaFmt = number_format($loanDetails['sisa_pinjaman'], 0, ',', '.');
                $pokokLoanFmt = number_format($loanDetails['pokok'], 0, ',', '.');
                $reply = "{$greeting} Berikut rincian pinjaman aktif Anda (**{$loanDetails['nomor']}**):\n"
                    . "- **Tujuan Usaha:** {$loanDetails['tujuan']}\n"
                    . "- **Pokok Pinjaman:** Rp {$pokokLoanFmt} ({$loanDetails['tenor']} bulan, skema {$loanDetails['skema']})\n"
                    . "- **Sisa Pokok Pinjaman:** **Rp {$sisaFmt}**\n"
                    . "- **Progres Pembayaran:** {$loanDetails['paid_count']} dari {$loanDetails['total_installments']} angsuran lunas\n";

                if ($loanDetails['overdue_count'] > 0 && $loanDetails['next_due']) {
                    $nd = $loanDetails['next_due'];
                    $reply .= "- **Perhatian Tunggakan:** Terdapat **{$loanDetails['overdue_count']} angsuran terlambat** dengan total **Rp "
                        . number_format($loanDetails['overdue_total'], 0, ',', '.') . "**. "
                        . "Angsuran prioritas adalah bulan ke-{$nd['nomor']} sebesar **Rp " . number_format($nd['nominal'], 0, ',', '.')
                        . "** (jatuh tempo {$nd['due_date']}). Silakan selesaikan lewat menu **Pinjaman > Bayar Angsuran**.";
                } elseif ($loanDetails['next_due']) {
                    $nd = $loanDetails['next_due'];
                    $reply .= "- **Tagihan Berikutnya:** Bulan ke-{$nd['nomor']} sebesar **Rp "
                        . number_format($nd['nominal'], 0, ',', '.') . "** jatuh tempo pada **{$nd['due_date']}**.";
                } else {
                    $reply .= "Seluruh jadwal angsuran Anda sudah terpenuhi. Terima kasih atas ketepatan pembayarannya!";
                }

                return $reply;
            }

            return "{$greeting} Berdasarkan data koperasi, saat ini Anda tidak memiliki catatan pinjaman aktif. Jika membutuhkan modal usaha produktif, Anda dapat mengajukan lewat menu **Pinjaman > Ajukan Pinjaman**.";
        }

        // 3. Saldo Simpanan & Setor Sukarela
        if (str_contains($lower, 'simpanan') || str_contains($lower, 'saldo') || str_contains($lower, 'sukarela') || str_contains($lower, 'nabung') || str_contains($lower, 'tabungan') || str_contains($lower, 'setor')) {
            $pendingLine = $savings['pending'] > 0
                ? "\n- **Menunggu Verifikasi:** Rp " . number_format($savings['pending'], 0, ',', '.')
                : '';

            $extra = str_contains($lower, 'setor') || str_contains($lower, 'sukarela')
                ? "\n\nUntuk menambah **Simpanan Sukarela** (minimal Rp 5.000), buka menu **Simpanan > Setor Simpanan** lalu pilih metode **Transfer Bank**, **QRIS DOKU**, **Agen BRILink**, atau setoran tunai di kantor koperasi."
                : "\n\nAnda berstatus **Level Akses {$member['access_level']}** dan dapat melakukan setoran atau penarikan Simpanan Sukarela kapan saja lewat menu **Simpanan**.";

            return "{$greeting} Berikut rincian saldo simpanan terverifikasi Anda di koperasi:\n"
                . "- **Simpanan Pokok:** Rp {$pokokFmt}\n"
                . "- **Simpanan Wajib:** Rp {$wajibFmt}\n"
                . "- **Simpanan Sukarela:** Rp {$sukarelaFmt}{$pendingLine}\n"
                . "- **Total Simpanan:** **Rp {$totalSavingsFmt}**{$extra}";
        }

        // 4. Aturan, Syarat & Pengajuan Pinjaman
        if (str_contains($lower, 'aturan') || str_contains($lower, 'syarat') || str_contains($lower, 'bunga') || str_contains($lower, 'jasa') || str_contains($lower, 'ajukan') || str_contains($lower, 'pinjam')) {
            $productLines = [];
            foreach ($coopRules['loans'] as $lp) {
                $productLines[] = "- **{$lp['nama']}:** plafon Rp " . number_format($lp['min'], 0, ',', '.')
                    . " - Rp " . number_format($lp['max'], 0, ',', '.')
                    . ", jasa **{$lp['jasa']}%/bulan**, admin Rp " . number_format($lp['admin'], 0, ',', '.')
                    . "/{$lp['periode_bulan']} bln (tenor {$lp['min_tenor']}-{$lp['max_tenor']} bln).";
            }
            $productsText = $productLines !== []
                ? implode("\n", $productLines)
                : "- **Pinjaman Reguler:** Rp 500.000 - Rp 10.000.000, jasa 1%/bulan, admin Rp 30.000/3 bulan (tenor 1-12 bulan).";

            $eligibilityNote = '';
            if ($loanDetails && $loanDetails['overdue_count'] > 0) {
                $eligibilityNote = "\n\nCatatan akun Anda: Status keanggotaan sudah **Level {$member['access_level']}** (Simpanan Pokok Rp {$pokokFmt}), namun saat ini masih terdapat **{$loanDetails['overdue_count']} angsuran terlambat** pada **{$loanDetails['nomor']}**. Sebaiknya selesaikan angsuran tertunggak terlebih dahulu agar pengajuan baru disetujui pengurus.";
            } elseif ($member['access_level'] >= 2) {
                $eligibilityNote = "\n\nStatus akun Anda saat ini **Level {$member['access_level']}** (Simpanan Pokok Rp {$pokokFmt}), sehingga sudah memenuhi syarat membuka dan mengajukan pinjaman modal usaha di menu **Pinjaman**.";
            } else {
                $eligibilityNote = "\n\nStatus akun Anda saat ini **Level {$member['access_level']}**. Tingkatkan Simpanan Pokok minimal Rp 500.000 (Level 2) untuk membuka fasilitas pinjaman usaha.";
            }

            return "{$greeting} Berikut ketentuan dan produk pembiayaan resmi Koperasi Jasa Buruh Migran Indramayu:\n"
                . "- **Syarat Utama:** Anggota aktif dengan Simpanan Pokok minimal Rp 500.000 (Level 2) s.d. Rp 1.000.000 (Level 3 akses penuh), Simpanan Wajib rutin Rp 5.000/bulan, serta KTP terverifikasi.\n"
                . "{$productsText}{$eligibilityNote}";
        }

        // 5. Hitung Modal Usaha (Warung Sembako, Bibit Ternak / Bebek, UMKM Desa)
        if (str_contains($lower, 'hitung') || str_contains($lower, 'modal') || str_contains($lower, 'warung') || str_contains($lower, 'sembako') || str_contains($lower, 'ternak') || str_contains($lower, 'bebek') || str_contains($lower, 'bibit') || str_contains($lower, 'usaha')) {
            $asksWarung = str_contains($lower, 'warung') || str_contains($lower, 'sembako');
            $asksTernak = str_contains($lower, 'ternak') || str_contains($lower, 'bebek') || str_contains($lower, 'bibit');

            $sections = [];
            $totalEstimated = 0;

            if ($asksWarung || !$asksTernak) {
                $sections[] = "1. **Modal Warung Sembako Pemula (Skala Desa):**\n"
                    . "- Stok awal barang pokok (beras, minyak, gula, telur, mie, kopi): Rp 3.500.000\n"
                    . "- Rak & peralatan sederhana (timbangan, plastik kemasan): Rp 1.000.000\n"
                    . "- Kas kembalian & cadangan kulak minggu ke-2: Rp 500.000\n"
                    . "- **Subtotal Warung:** Rp 5.000.000";
                $totalEstimated += 5000000;
            }

            if ($asksTernak) {
                $sections[] = ($asksWarung ? '2' : '1') . ". **Modal Bibit Ternak / Bebek Petelur Indramayu (100 ekor):**\n"
                    . "- Bibit DOD/unggas atau bibit ternak siap pelihara: Rp 1.500.000\n"
                    . "- Kandang bambu sederhana, tempat pakan & minum: Rp 1.250.000\n"
                    . "- Pakan konsentrat/dedak awal & vitamin 1 bulan pertama: Rp 1.250.000\n"
                    . "- **Subtotal Bibit Ternak:** Rp 4.000.000";
                $totalEstimated += 4000000;
            }

            $body = implode("\n\n", $sections);
            $loanAdvice = ($loanDetails && $loanDetails['overdue_count'] > 0)
                ? "Mengingat pada **{$loanDetails['nomor']}** masih ada **{$loanDetails['overdue_count']} angsuran terlambat**, disarankan memulai dari skala bertahap menggunakan perputaran laba warung sembako dulu sambil melunasi cicilan yang tertunggak."
                : "Total estimasi awal sekitar **Rp " . number_format($totalEstimated, 0, ',', '.')
                    . "**, yang dapat didukung melalui **Pinjaman Reguler** (hingga Rp 10.000.000, jasa 1%/bulan) atau **Pinjaman Modal Usaha Mikro** jika ingin ekspansi lebih besar.";

            return "{$greeting} Berikut estimasi rincian modal usaha yang realistis untuk wilayah pedesaan Indramayu:\n\n{$body}\n\n"
                . "**Total Estimasi Modal Awal:** **Rp " . number_format($totalEstimated, 0, ',', '.') . "**\n"
                . "{$loanAdvice}";
        }

        // 6. Default Smart Overview
        $loanLine = $loanDetails
            ? "Pinjaman aktif **{$loanDetails['nomor']}** memiliki sisa pokok **Rp " . number_format($loanDetails['sisa_pinjaman'], 0, ',', '.') . "**"
                . ($loanDetails['overdue_count'] > 0 ? " ({$loanDetails['overdue_count']} angsuran terlambat perlu diselesaikan)." : ".")
            : "Saat ini belum ada pinjaman aktif.";

        return "{$greeting} Saya **Sahabat AI** Koperasi Jasa Buruh Migran Indramayu. Ringkasan akun Anda saat ini: **Level {$member['access_level']}**, total simpanan **Rp {$totalSavingsFmt}**, dan {$loanLine}\n\n"
            . "Silakan ketuk aksi cepat atau ketik pertanyaan untuk:\n"
            . "- **Hitung estimasi modal** (warung sembako, ternak bebek, atau usaha desa)\n"
            . "- **Cek sisa pinjaman & jadwal angsuran**\n"
            . "- **Catat omset & pengeluaran kas warung harian**\n"
            . "- **Info saldo simpanan & syarat pengajuan pinjaman**";
    }

    private function extractAmountNearKeyword(string $text, array $keywords): int
    {
        $patternKeywords = implode('|', array_map('preg_quote', $keywords));
        $regex = '/(?:' . $patternKeywords . ')[^0-9]{0,28}(?:rp\.?\s*)?([0-9][0-9.,]*)(?:\s*(rb|ribu|jt|juta))?/i';
        if (preg_match($regex, $text, $match)) {
            return $this->parseRupiahNumber($match[1], $match[2] ?? '');
        }
        return 0;
    }

    private function parseRupiahNumber(string $numberStr, string $unit = ''): int
    {
        $unitLower = strtolower(trim($unit));
        $clean = str_replace(' ', '', trim($numberStr));
        if ($clean === '') {
            return 0;
        }

        if ($unitLower === 'jt' || $unitLower === 'juta') {
            $normalized = preg_match('/^\d+[.,]\d{1,2}$/', $clean)
                ? (float) str_replace(',', '.', $clean)
                : (float) preg_replace('/[^\d]/', '', $clean);
            return (int) round($normalized * 1000000);
        }

        if ($unitLower === 'rb' || $unitLower === 'ribu') {
            $normalized = preg_match('/^\d+[.,]\d{1,2}$/', $clean)
                ? (float) str_replace(',', '.', $clean)
                : (float) preg_replace('/[^\d]/', '', $clean);
            return (int) round($normalized * 1000);
        }

        $withoutCents = preg_replace('/,\d{1,2}$/', '', $clean) ?? $clean;
        $digitsOnly = preg_replace('/[^\d]/', '', $withoutCents);
        return (int) $digitsOnly;
    }

    private function sanitizeAiOutput(string $text): string
    {
        $text = str_replace(["\r\n", "\r"], "\n", $text);
        $text = str_replace('***', '**', $text);

        $lines = explode("\n", $text);
        $cleanedLines = [];

        foreach ($lines as $line) {
            $trimmed = rtrim($line);

            // Hapus garis pemisah Markdown "---" atau "***"
            if (preg_match('/^\s*([-*_]){3,}\s*$/', $trimmed)) {
                continue;
            }

            // Konversi heading Markdown "# Judul" / "### 1. Judul" menjadi teks tebal rapi
            if (preg_match('/^\s*#{1,6}\s+(.+)$/', $trimmed, $m)) {
                $headingText = trim(str_replace('**', '', $m[1]));
                $trimmed = "**{$headingText}**";
            }

            // Konversi bullet "*   item" atau "+ item" menjadi "- item" yang konsisten
            $trimmed = preg_replace('/^\s*[\*\+]\s+/', '- ', $trimmed) ?? $trimmed;
            $trimmed = str_replace('`', '', $trimmed);

            $cleanedLines[] = $trimmed;
        }

        $joined = implode("\n", $cleanedLines);
        $joined = preg_replace("/\n{3,}/", "\n\n", $joined) ?? $joined;
        $joined = preg_replace('/\s+([,\.!\?:])/', '$1', $joined) ?? $joined;

        if (substr_count($joined, '**') % 2 !== 0) {
            $lastPos = strrpos($joined, '**');
            if ($lastPos !== false) {
                $joined = substr_replace($joined, '', $lastPos, 2);
            }
        }

        return trim($joined);
    }
}
