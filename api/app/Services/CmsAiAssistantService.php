<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;
use Throwable;

class CmsAiAssistantService
{
    /**
     * Menghasilkan draf konten CMS terstruktur + opsi foto (Opsi A Hybrid:
     * coba generate gambar AI lewat API key aktif, lalu fallback otomatis ke rekomendasi foto terkurasi).
     */
    public function generateDraft(
        string $prompt,
        string $target = 'news',
        bool $generateImage = true,
        array $history = [],
        string $officerRole = 'pengurus'
    ): array {
        $normalizedTarget = in_array($target, ['notification', 'news', 'hero', 'service', 'faq', 'general'], true)
            ? $target
            : 'news';

        $apiKey = (string) (config('services.gemini.key') ?: env('GEMINI_API_KEY', ''));

        $textResult = $this->generateStructuredText(
            $apiKey,
            $prompt,
            $normalizedTarget,
            $history,
            $officerRole
        );

        $draft = $textResult['draft'];
        $reply = $textResult['reply'];
        $textSource = $textResult['source'];

        $recommendedImages = $this->buildCuratedRecommendations(
            $prompt . ' ' . ($draft['title'] ?? '') . ' ' . ($draft['category'] ?? '')
        );

        $selectedImageUrl = '';
        $imageSource = 'none';

        if ($generateImage) {
            $imagePrompt = trim((string) ($draft['image_prompt'] ?? ''));
            if ($imagePrompt === '') {
                $imagePrompt = $this->buildDefaultImagePrompt($prompt, $draft['title'] ?? '');
            }

            $aiImageUrl = $this->tryGenerateAiImage($apiKey, $imagePrompt);
            if ($aiImageUrl !== null && $aiImageUrl !== '') {
                $selectedImageUrl = $aiImageUrl;
                $imageSource = 'ai_generated';
                array_unshift($recommendedImages, [
                    'label' => 'Hasil Generate AI',
                    'url' => $aiImageUrl,
                    'source' => 'ai_generated',
                ]);
            } elseif (!empty($recommendedImages)) {
                $selectedImageUrl = $recommendedImages[0]['url'];
                $imageSource = 'curated_recommendation';
            }
        }

        return [
            'reply' => $reply,
            'target' => $normalizedTarget,
            'draft' => [
                'title' => (string) ($draft['title'] ?? ''),
                'category' => (string) ($draft['category'] ?? $this->defaultCategoryFor($normalizedTarget)),
                'description' => (string) ($draft['description'] ?? ''),
                'location' => (string) ($draft['location'] ?? 'Desa Juntinyuat, Indramayu'),
                'cta_text' => (string) ($draft['cta_text'] ?? 'Pelajari Selengkapnya'),
                'image_prompt' => (string) ($draft['image_prompt'] ?? ''),
            ],
            'image_url' => $selectedImageUrl,
            'image_source' => $imageSource,
            'recommended_images' => array_slice($recommendedImages, 0, 4),
            'source' => $textSource,
        ];
    }

    private function generateStructuredText(
        string $apiKey,
        string $prompt,
        string $target,
        array $history,
        string $officerRole
    ): array {
        $models = $this->resolveActiveTextModels();
        $startedAt = microtime(true);

        $systemInstruction = $this->buildSystemInstruction($target, $officerRole);

        $contents = [];
        foreach (array_slice($history, -6) as $turn) {
            if (!is_array($turn)) {
                continue;
            }
            $role = strtolower((string) ($turn['role'] ?? 'user'));
            $text = trim((string) ($turn['text'] ?? ''));
            if ($text === '') {
                continue;
            }
            $contents[] = [
                'role' => ($role === 'model' || $role === 'ai') ? 'model' : 'user',
                'parts' => [['text' => $text]],
            ];
        }
        $contents[] = [
            'role' => 'user',
            'parts' => [['text' => $prompt]],
        ];

        if ($apiKey !== '') {
            foreach ($models as $model) {
                if ((microtime(true) - $startedAt) >= 12.0) {
                    Log::info("CMS AI text budget exceeded before {$model}; falling back.");
                    break;
                }

                try {
                    $endpoint = "https://generativelanguage.googleapis.com/v1beta/models/{$model}:generateContent?key={$apiKey}";
                    $response = Http::withOptions(['force_ip_resolve' => 'v4'])
                        ->connectTimeout(3)
                        ->timeout(8)
                        ->post($endpoint, [
                            'systemInstruction' => [
                                'parts' => [['text' => $systemInstruction]],
                            ],
                            'contents' => $contents,
                            'generationConfig' => [
                                'temperature' => 0.45,
                                'topP' => 0.9,
                                'maxOutputTokens' => 900,
                                'responseMimeType' => 'application/json',
                            ],
                        ]);

                    if ($response->successful()) {
                        $rawText = $this->extractGeminiText($response->json() ?? []);
                        $parsed = $this->parseJsonResponse($rawText);
                        if ($parsed !== null) {
                            return [
                                'reply' => (string) ($parsed['reply'] ?? 'Berikut draf konten yang sudah saya siapkan untuk Anda.'),
                                'draft' => $this->normalizeDraft($parsed['draft'] ?? [], $target),
                                'source' => $model,
                            ];
                        }
                    } else {
                        Log::warning("CMS AI text model {$model} returned HTTP {$response->status()}");
                    }
                } catch (Throwable $e) {
                    Log::warning("CMS AI text model {$model} exception: " . $e->getMessage());
                }
            }
        }

        return $this->buildSmartFallback($prompt, $target);
    }

    private function tryGenerateAiImage(string $apiKey, string $imagePrompt): ?string
    {
        if ($apiKey === '' || trim($imagePrompt) === '') {
            return null;
        }

        $startedAt = microtime(true);

        $geminiImageModels = [
            'gemini-2.0-flash-exp-image-generation',
            'gemini-2.5-flash-image-preview',
        ];

        foreach ($geminiImageModels as $model) {
            if ((microtime(true) - $startedAt) >= 9.0) {
                break;
            }
            try {
                $endpoint = "https://generativelanguage.googleapis.com/v1beta/models/{$model}:generateContent?key={$apiKey}";
                $response = Http::withOptions(['force_ip_resolve' => 'v4'])
                    ->connectTimeout(3)
                    ->timeout(8)
                    ->post($endpoint, [
                        'contents' => [
                            [
                                'parts' => [
                                    ['text' => $imagePrompt],
                                ],
                            ],
                        ],
                        'generationConfig' => [
                            'responseModalities' => ['IMAGE', 'TEXT'],
                        ],
                    ]);

                if ($response->successful()) {
                    $json = $response->json();
                    $parts = $json['candidates'][0]['content']['parts'] ?? [];
                    if (is_array($parts)) {
                        foreach ($parts as $part) {
                            $inline = $part['inlineData'] ?? $part['inline_data'] ?? null;
                            if (is_array($inline) && !empty($inline['data'])) {
                                $mime = (string) ($inline['mimeType'] ?? $inline['mime_type'] ?? 'image/png');
                                $savedUrl = ImageCompressionService::compressAndSave(
                                    "data:{$mime};base64,{$inline['data']}",
                                    'gallery',
                                    1280,
                                    960,
                                    82
                                );
                                if ($savedUrl) {
                                    return $savedUrl;
                                }
                            }
                        }
                    }
                } else {
                    Log::info("CMS AI image model {$model} unavailable (HTTP {$response->status()}).");
                }
            } catch (Throwable $e) {
                Log::info("CMS AI image model {$model} error: " . $e->getMessage());
            }
        }

        if ((microtime(true) - $startedAt) < 9.0) {
            try {
                $endpoint = "https://generativelanguage.googleapis.com/v1beta/models/imagen-3.0-generate-002:predict?key={$apiKey}";
                $response = Http::withOptions(['force_ip_resolve' => 'v4'])
                    ->connectTimeout(3)
                    ->timeout(7)
                    ->post($endpoint, [
                        'instances' => [
                            ['prompt' => $imagePrompt],
                        ],
                        'parameters' => [
                            'sampleCount' => 1,
                            'aspectRatio' => '16:9',
                        ],
                    ]);

                if ($response->successful()) {
                    $json = $response->json();
                    $b64 = $json['predictions'][0]['bytesBase64Encoded'] ?? null;
                    if (is_string($b64) && $b64 !== '') {
                        $savedUrl = ImageCompressionService::compressAndSave(
                            "data:image/png;base64,{$b64}",
                            'gallery',
                            1280,
                            960,
                            82
                        );
                        if ($savedUrl) {
                            return $savedUrl;
                        }
                    }
                } else {
                    Log::info("CMS AI imagen-3 returned HTTP {$response->status()}.");
                }
            } catch (Throwable $e) {
                Log::info('CMS AI imagen-3 error: ' . $e->getMessage());
            }
        }

        return null;
    }

    private function buildSystemInstruction(string $target, string $officerRole): string
    {
        $targetGuide = match ($target) {
            'notification' => 'Target adalah Siaran Notifikasi Push HP anggota. Gunakan category HANYA salah satu dari: "INFO & PROMO", "TRANSAKSI", "PINJAMAN", "UMUM". Judul singkat padat (maks 60 karakter), description 2-3 kalimat jelas.',
            'hero' => 'Target adalah Hero Banner Website Koperasi. Judul inspiratif singkat, description 2 kalimat, cta_text 2-3 kata.',
            'service' => 'Target adalah Layanan Koperasi Website. Judul nama layanan, category berupa tag singkat huruf kapital, description jelas tentang manfaat bagi anggota.',
            'faq' => 'Target adalah FAQ Website. Field title diisi pertanyaan (diakhiri tanda tanya), field description diisi jawaban ringkas dan ramah.',
            default => 'Target adalah Kabar & Info Desa / Galeri Koperasi. Judul menarik (maks 80 karakter), category huruf kapital (misal "KABAR KOPERASI", "PELATIHAN UMKM", "KEGIATAN DESA", "RAPAT & RAT"), description 2-4 kalimat informatif, location wilayah Indramayu.',
        };

        return "Anda adalah Asisten Redaksi Konten CMS untuk Pengurus ({$officerRole}) Koperasi Konsumen Desa Peduli Buruh Migran Indramayu (DESBUMI, Akta Pendirian Nomor 29 tanggal 17 Mei 2023, Desa Juntinyuat & Karangampel Indramayu).\n"
            . "Tugas Anda: bantu pengurus membuat draf konten siap tayang berbahasa Indonesia yang ramah, resmi, bebas emoji, dan profesional.\n"
            . "{$targetGuide}\n"
            . "WAJIB balas HANYA dalam format JSON valid tanpa teks luar dengan struktur:\n"
            . '{"reply":"Penjelasan singkat 1-2 kalimat ramah untuk pengurus","draft":{"title":"...","category":"...","description":"...","location":"Desa Juntinyuat, Indramayu","cta_text":"Daftar Calon Anggota","image_prompt":"Warm documentary photograph of Indonesian rural cooperative community activity in Indramayu, natural daylight, realistic, no text"}}';
    }

    private function resolveActiveTextModels(): array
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

    private function parseJsonResponse(?string $raw): ?array
    {
        if ($raw === null || trim($raw) === '') {
            return null;
        }

        $clean = trim($raw);
        if (preg_match('/```(?:json)?\s*(\{[\s\S]*\})\s*```/i', $clean, $m)) {
            $clean = $m[1];
        } elseif (preg_match('/(\{[\s\S]*\})/', $clean, $m)) {
            $clean = $m[1];
        }

        $decoded = json_decode($clean, true);
        if (!is_array($decoded) || !isset($decoded['draft']) || !is_array($decoded['draft'])) {
            return null;
        }

        return $decoded;
    }

    private function normalizeDraft(array $draft, string $target): array
    {
        $category = trim((string) ($draft['category'] ?? ''));
        if ($target === 'notification') {
            $upper = strtoupper($category);
            if (!in_array($upper, ['INFO & PROMO', 'TRANSAKSI', 'PINJAMAN', 'UMUM'], true)) {
                $upper = 'INFO & PROMO';
            }
            $category = $upper;
        } elseif ($category === '') {
            $category = $this->defaultCategoryFor($target);
        }

        return [
            'title' => trim((string) ($draft['title'] ?? '')),
            'category' => $category,
            'description' => trim((string) ($draft['description'] ?? '')),
            'location' => trim((string) ($draft['location'] ?? 'Desa Juntinyuat, Indramayu')),
            'cta_text' => trim((string) ($draft['cta_text'] ?? 'Pelajari Layanan')),
            'image_prompt' => trim((string) ($draft['image_prompt'] ?? '')),
        ];
    }

    private function defaultCategoryFor(string $target): string
    {
        return match ($target) {
            'notification' => 'INFO & PROMO',
            'service' => 'LAYANAN KOPERASI',
            default => 'KABAR KOPERASI',
        };
    }

    private function buildDefaultImagePrompt(string $prompt, string $title): string
    {
        $topic = trim($title !== '' ? $title : $prompt);
        return "Warm realistic documentary photograph depicting Indonesian village cooperative activity in Indramayu related to: {$topic}. Community empowerment, natural daylight, authentic rural Indonesia atmosphere, clean composition, no text or watermark.";
    }

    private function buildSmartFallback(string $prompt, string $target): array
    {
        $lower = strtolower($prompt);

        if (str_contains($lower, 'shu') || str_contains($lower, 'bagi hasil')) {
            $title = $target === 'faq'
                ? 'Kapan pembagian SHU anggota koperasi dilaksanakan?'
                : 'Informasi Pembagian Sisa Hasil Usaha (SHU) Anggota';
            $desc = 'Pembagian Sisa Hasil Usaha (SHU) tahun buku berjalan telah diproses secara transparan berdasarkan keaktifan simpanan dan partisipasi transaksi anggota di Koperasi DESBUMI Indramayu. Anggota dapat memantau rincian estimasi SHU langsung melalui aplikasi MigrantCare.';
            $cat = $target === 'notification' ? 'TRANSAKSI' : 'KABAR KOPERASI';
        } elseif (str_contains($lower, 'rat') || str_contains($lower, 'rapat')) {
            $title = $target === 'faq'
                ? 'Bagaimana agenda Rapat Anggota Tahunan (RAT) Koperasi?'
                : 'Undangan Rapat Anggota Tahunan (RAT) Koperasi DESBUMI';
            $desc = 'Seluruh anggota aktif diundang untuk menghadiri Rapat Anggota Tahunan (RAT) Koperasi Konsumen Desa Peduli Buruh Migran Indramayu guna membahas laporan pertanggungjawaban pengurus, rencana kerja, dan pembagian SHU secara musyawarah.';
            $cat = $target === 'notification' ? 'UMUM' : 'RAPAT & RAT';
        } elseif (str_contains($lower, 'umkm') || str_contains($lower, 'pelatihan') || str_contains($lower, 'usaha')) {
            $title = $target === 'faq'
                ? 'Apakah koperasi menyediakan pendampingan usaha UMKM bagi purna PMI?'
                : 'Pelatihan & Pendampingan UMKM Purna Pekerja Migran Indramayu';
            $desc = 'Koperasi DESBUMI menyelenggarakan kegiatan pelatihan pengemasan produk, pembukuan usaha mikro, dan pemasaran digital bagi anggota purna pekerja migran dan keluarga di Desa Juntinyuat serta Karangampel.';
            $cat = $target === 'notification' ? 'INFO & PROMO' : 'PELATIHAN UMKM';
        } elseif (str_contains($lower, 'pinjam') || str_contains($lower, 'angsuran') || str_contains($lower, 'cicilan')) {
            $title = $target === 'faq'
                ? 'Bagaimana cara mengajukan pinjaman modal usaha di koperasi?'
                : 'Layanan Pembiayaan Modal Usaha Mikro Berbunga Ringan';
            $desc = 'Anggota aktif dapat memanfaatkan fasilitas Pinjaman Reguler dan Pinjaman Modal Usaha Mikro dengan proses transparan, jasa ringan, serta pendampingan pengelolaan kas usaha melalui koperasi.';
            $cat = $target === 'notification' ? 'PINJAMAN' : 'LAYANAN KOPERASI';
        } else {
            $cleanTopic = trim(preg_replace('/^(buatkan|tolong|kasih|ide|bikin)\s+/i', '', $prompt) ?? $prompt);
            $shortTopic = mb_substr($cleanTopic, 0, 65);
            $title = $target === 'faq'
                ? 'Bagaimana informasi terkait ' . $shortTopic . '?'
                : 'Kabar Koperasi: ' . ucfirst($shortTopic);
            $desc = 'Koperasi Konsumen Desa Peduli Buruh Migran Indramayu terus mendorong partisipasi aktif anggota melalui kegiatan pemberdayaan ekonomi dan layanan simpan pinjam yang transparan. Silakan hubungi kantor koperasi di Karangampel atau pantau aplikasi MigrantCare untuk informasi terbaru.';
            $cat = $this->defaultCategoryFor($target);
        }

        return [
            'reply' => 'Draf konten siap pakai sudah saya susun beserta rekomendasi foto yang relevan. Anda bisa langsung klik "Terapkan ke Form" atau minta revisi gaya bahasanya.',
            'draft' => [
                'title' => $title,
                'category' => $cat,
                'description' => $desc,
                'location' => 'Desa Juntinyuat & Karangampel, Indramayu',
                'cta_text' => 'Daftar Calon Anggota',
                'image_prompt' => $this->buildDefaultImagePrompt($prompt, $title),
            ],
            'source' => 'smart-cms-fallback',
        ];
    }

    private function buildCuratedRecommendations(string $contextText): array
    {
        $lower = strtolower($contextText);

        $catalog = [
            'umkm' => [
                'label' => 'Pelatihan & Produk UMKM Desa',
                'url' => 'https://images.unsplash.com/photo-1556740758-90de374c12ad?w=1080&q=80&auto=format&fit=crop',
                'source' => 'curated_recommendation',
            ],
            'rapat' => [
                'label' => 'Musyawarah & Rapat Anggota',
                'url' => 'https://images.unsplash.com/photo-1522071820081-009f0129c71c?w=1080&q=80&auto=format&fit=crop',
                'source' => 'curated_recommendation',
            ],
            'pasar' => [
                'label' => 'Kegiatan Ekonomi & Sembako',
                'url' => 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=1080&q=80&auto=format&fit=crop',
                'source' => 'curated_recommendation',
            ],
            'keuangan' => [
                'label' => 'Layanan Simpan Pinjam & SHU',
                'url' => 'https://images.unsplash.com/photo-1554224155-6726b3ff858f?w=1080&q=80&auto=format&fit=crop',
                'source' => 'curated_recommendation',
            ],
            'komunitas' => [
                'label' => 'Pemberdayaan Komunitas PMI',
                'url' => 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=1080&q=80&auto=format&fit=crop',
                'source' => 'curated_recommendation',
            ],
        ];

        $order = ['rapat', 'umkm', 'pasar', 'keuangan', 'komunitas'];

        if (str_contains($lower, 'umkm') || str_contains($lower, 'usaha') || str_contains($lower, 'warung') || str_contains($lower, 'pelatihan')) {
            $order = ['umkm', 'pasar', 'rapat', 'komunitas'];
        } elseif (str_contains($lower, 'shu') || str_contains($lower, 'simpan') || str_contains($lower, 'pinjam') || str_contains($lower, 'keuangan')) {
            $order = ['keuangan', 'rapat', 'umkm', 'pasar'];
        } elseif (str_contains($lower, 'rat') || str_contains($lower, 'rapat') || str_contains($lower, 'musyawarah')) {
            $order = ['rapat', 'komunitas', 'keuangan', 'umkm'];
        }

        $result = [];
        foreach (array_slice($order, 0, 3) as $key) {
            $result[] = $catalog[$key];
        }
        return $result;
    }
}
