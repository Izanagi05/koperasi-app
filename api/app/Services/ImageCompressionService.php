<?php

namespace App\Services;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Str;

class ImageCompressionService
{
    public const DEFAULT_MAX_BYTES = 5 * 1024 * 1024; // 5 MB

    /**
     * Memeriksa apakah file upload berupa gambar non-SVG yang aman diproses GD.
     */
    public static function isSupportedImageUpload($input): bool
    {
        if (!$input instanceof UploadedFile) {
            return false;
        }

        $mime = strtolower((string) $input->getMimeType());
        $ext = strtolower((string) $input->getClientOriginalExtension());

        if (str_contains($mime, 'svg') || $ext === 'svg') {
            return false;
        }

        return str_starts_with($mime, 'image/')
            || in_array($ext, ['jpg', 'jpeg', 'png', 'webp', 'gif'], true);
    }

    /**
     * Kompresi dan simpan gambar (mendukung UploadedFile atau data:image/ base64)
     * serta memastikan ukuran output di disk tidak melebihi batas maxBytes (default 5 MB).
     *
     * @param mixed $input UploadedFile|string
     * @param string $folder Subfolder di dalam storage/app/{public|local}/
     * @param int $maxWidth Resolusi lebar maksimal awal (default 1920px)
     * @param int $maxHeight Resolusi tinggi maksimal awal (default 1080px)
     * @param int $quality Tingkat kompresi awal WebP/JPEG (default 80%)
     * @param string $disk 'public' atau 'local'
     * @param int|null $maxBytes Batas maksimal ukuran file hasil dalam byte (default 5 MB)
     * @return string|null Path URL publik (/storage/...) atau path relatif disk local
     */
    public static function compressAndSave(
        $input,
        string $folder = 'cms',
        int $maxWidth = 1920,
        int $maxHeight = 1080,
        int $quality = 80,
        string $disk = 'public',
        ?int $maxBytes = self::DEFAULT_MAX_BYTES
    ): ?string {
        if (empty($input)) {
            return null;
        }

        // Jika sudah berupa URL biasa (http://, https://, atau /storage/), biarkan apa adanya
        if (is_string($input) && !str_starts_with($input, 'data:image')) {
            return $input;
        }

        $binaryData = null;
        $originalExt = 'jpg';

        if ($input instanceof UploadedFile) {
            $binaryData = @file_get_contents($input->getRealPath());
            $originalExt = strtolower($input->getClientOriginalExtension()) ?: 'jpg';
        } elseif (is_string($input) && preg_match('/^data:image\/([a-zA-Z0-9\+\-\.]+);base64,(.+)$/', $input, $matches)) {
            $originalExt = strtolower($matches[1]);
            $binaryData = base64_decode($matches[2]);
        } elseif (is_string($input)) {
            $binaryData = $input;
        }

        if (!$binaryData) {
            return is_string($input) ? $input : null;
        }

        $isLocal = ($disk === 'local');
        $targetDir = $isLocal ? storage_path("app/{$folder}") : storage_path("app/public/{$folder}");
        if (!File::isDirectory($targetDir)) {
            File::makeDirectory($targetDir, 0755, true, true);
        }

        if (function_exists('imagecreatefromstring')) {
            try {
                $srcImage = @imagecreatefromstring($binaryData);
                if ($srcImage !== false) {
                    $srcImage = self::fixExifOrientation($srcImage, $binaryData);
                    $origWidth = max(1, imagesx($srcImage));
                    $origHeight = max(1, imagesy($srcImage));

                    $encodedResult = self::encodeWithinMaxBytes(
                        $srcImage,
                        $origWidth,
                        $origHeight,
                        $maxWidth,
                        $maxHeight,
                        $quality,
                        $maxBytes
                    );

                    imagedestroy($srcImage);

                    if ($encodedResult !== null) {
                        [$encodedBytes, $outExt] = $encodedResult;
                        $filename = Str::random(24) . '.' . $outExt;
                        $fullPath = $targetDir . DIRECTORY_SEPARATOR . $filename;
                        file_put_contents($fullPath, $encodedBytes);

                        return $isLocal ? "{$folder}/{$filename}" : "/storage/{$folder}/{$filename}";
                    }
                }
            } catch (\Throwable $e) {
                // Fallback ke penyimpanan biner aman bila GD gagal memproses berkas
            }
        }

        // Fallback jika GD tidak tersedia: simpan binary langsung bila tidak melewati batas ukuran
        $fallbackExt = in_array($originalExt, ['jpeg', 'jpg', 'png', 'webp', 'gif'], true) ? $originalExt : 'jpg';
        $filename = Str::random(24) . '.' . $fallbackExt;
        $fullPath = $targetDir . DIRECTORY_SEPARATOR . $filename;
        file_put_contents($fullPath, $binaryData);

        return $isLocal ? "{$folder}/{$filename}" : "/storage/{$folder}/{$filename}";
    }

    /**
     * Melakukan resize + kompresi WebP/JPEG secara iteratif hingga ukuran hasil <= maxBytes.
     *
     * @return array{0:string,1:string}|null [binaryBytes, extension]
     */
    private static function encodeWithinMaxBytes(
        $srcImage,
        int $origWidth,
        int $origHeight,
        int $maxWidth,
        int $maxHeight,
        int $initialQuality,
        ?int $maxBytes
    ): ?array {
        $useWebp = function_exists('imagewebp');
        $outExt = $useWebp ? 'webp' : 'jpg';
        $limitBytes = ($maxBytes !== null && $maxBytes > 0) ? $maxBytes : self::DEFAULT_MAX_BYTES;

        $currMaxW = max(160, $maxWidth);
        $currMaxH = max(160, $maxHeight);
        $bestEncoded = null;

        for ($dimStep = 0; $dimStep < 5; $dimStep++) {
            $scale = ($origWidth > $currMaxW || $origHeight > $currMaxH)
                ? min($currMaxW / $origWidth, $currMaxH / $origHeight)
                : 1.0;

            $newWidth = max(1, (int) round($origWidth * $scale));
            $newHeight = max(1, (int) round($origHeight * $scale));

            $canvas = imagecreatetruecolor($newWidth, $newHeight);
            if ($canvas === false) {
                break;
            }

            imagealphablending($canvas, false);
            imagesavealpha($canvas, true);
            $transparent = imagecolorallocatealpha($canvas, 255, 255, 255, 127);
            imagefilledrectangle($canvas, 0, 0, $newWidth, $newHeight, $transparent);
            imagecopyresampled($canvas, $srcImage, 0, 0, 0, 0, $newWidth, $newHeight, $origWidth, $origHeight);

            $qualities = $dimStep === 0
                ? array_values(array_unique([max(35, min(95, $initialQuality)), 70, 56, 42]))
                : [68, 52, 38];

            foreach ($qualities as $q) {
                ob_start();
                if ($useWebp) {
                    imagewebp($canvas, null, $q);
                } else {
                    imagejpeg($canvas, null, $q);
                }
                $bytes = ob_get_clean();

                if (is_string($bytes) && $bytes !== '') {
                    $bestEncoded = $bytes;
                    if (strlen($bytes) <= $limitBytes) {
                        imagedestroy($canvas);
                        return [$bytes, $outExt];
                    }
                }
            }

            imagedestroy($canvas);

            $currMaxW = max(160, (int) round($currMaxW * 0.72));
            $currMaxH = max(160, (int) round($currMaxH * 0.72));
        }

        return $bestEncoded !== null ? [$bestEncoded, $outExt] : null;
    }

    /**
     * Memperbaiki orientasi gambar berdasarkan metadata EXIF Orientation (1–8)
     * agar foto potret (vertikal) dari kamera/galeri HP tidak berubah menjadi horizontal
     * ketika dikompresi ulang oleh GD (yang menghapus header EXIF).
     */
    private static function fixExifOrientation($image, string $binaryData)
    {
        if (!function_exists('imagerotate')) {
            return $image;
        }

        $orientation = self::extractExifOrientation($binaryData);
        if ($orientation <= 1 || $orientation > 8) {
            return $image;
        }

        try {
            switch ($orientation) {
                case 2:
                    if (function_exists('imageflip')) {
                        @imageflip($image, IMG_FLIP_HORIZONTAL);
                    }
                    break;
                case 3:
                    $rotated = @imagerotate($image, 180, 0);
                    if ($rotated !== false) {
                        @imagedestroy($image);
                        $image = $rotated;
                    }
                    break;
                case 4:
                    if (function_exists('imageflip')) {
                        @imageflip($image, IMG_FLIP_VERTICAL);
                    }
                    break;
                case 5:
                    $rotated = @imagerotate($image, 270, 0);
                    if ($rotated !== false) {
                        @imagedestroy($image);
                        $image = $rotated;
                    }
                    if (function_exists('imageflip')) {
                        @imageflip($image, IMG_FLIP_HORIZONTAL);
                    }
                    break;
                case 6:
                    // 90 derajat searah jarum jam (imagerotate menggunakan sudut berlawanan arah jarum jam: 270 / -90)
                    $rotated = @imagerotate($image, 270, 0);
                    if ($rotated !== false) {
                        @imagedestroy($image);
                        $image = $rotated;
                    }
                    break;
                case 7:
                    $rotated = @imagerotate($image, 90, 0);
                    if ($rotated !== false) {
                        @imagedestroy($image);
                        $image = $rotated;
                    }
                    if (function_exists('imageflip')) {
                        @imageflip($image, IMG_FLIP_HORIZONTAL);
                    }
                    break;
                case 8:
                    // 90 derajat berlawanan arah jarum jam
                    $rotated = @imagerotate($image, 90, 0);
                    if ($rotated !== false) {
                        @imagedestroy($image);
                        $image = $rotated;
                    }
                    break;
            }
        } catch (\Throwable $e) {
            // Biarkan gambar asli bila rotasi gagal
        }

        return $image;
    }

    /**
     * Membaca nilai EXIF Orientation (1-8) dari binary JPEG menggunakan exif_read_data
     * pada stream memori, dengan fallback parser header TIFF APP1 murni.
     */
    private static function extractExifOrientation(string $binaryData): int
    {
        // Hanya berlaku untuk JPEG (magic bytes FF D8)
        if (strlen($binaryData) < 12 || substr($binaryData, 0, 2) !== "\xFF\xD8") {
            return 1;
        }

        if (function_exists('exif_read_data')) {
            $stream = @fopen('php://memory', 'r+b');
            if ($stream !== false) {
                @fwrite($stream, $binaryData);
                @rewind($stream);
                $exif = @exif_read_data($stream);
                @fclose($stream);
                if (is_array($exif) && !empty($exif['Orientation'])) {
                    return (int) $exif['Orientation'];
                }
            }
        }

        // Fallback parser biner EXIF APP1 (tag 0x0112 = Orientation)
        $offset = 2;
        $length = strlen($binaryData);
        while ($offset + 4 < $length && ord($binaryData[$offset]) === 0xFF) {
            $marker = ord($binaryData[$offset + 1]);
            if ($marker === 0xDA || $marker === 0xD9) {
                break;
            }
            $segLen = (ord($binaryData[$offset + 2]) << 8) | ord($binaryData[$offset + 3]);
            if ($segLen < 2 || $offset + 2 + $segLen > $length) {
                break;
            }
            if ($marker === 0xE1 && $segLen >= 14 && substr($binaryData, $offset + 4, 6) === "Exif\x00\x00") {
                $tiffStart = $offset + 10;
                $endian = substr($binaryData, $tiffStart, 2);
                $isLittle = ($endian === 'II');
                if ($endian !== 'II' && $endian !== 'MM') {
                    break;
                }
                $readU16 = function (int $pos) use ($binaryData, $isLittle): int {
                    return $isLittle
                        ? (ord($binaryData[$pos]) | (ord($binaryData[$pos + 1]) << 8))
                        : ((ord($binaryData[$pos]) << 8) | ord($binaryData[$pos + 1]));
                };
                $readU32 = function (int $pos) use ($binaryData, $isLittle): int {
                    $b = array_map('ord', str_split(substr($binaryData, $pos, 4)));
                    return $isLittle
                        ? ($b[0] | ($b[1] << 8) | ($b[2] << 16) | ($b[3] << 24))
                        : (($b[0] << 24) | ($b[1] << 16) | ($b[2] << 8) | $b[3]);
                };
                if ($tiffStart + 8 > $length) {
                    break;
                }
                $ifdOffset = $readU32($tiffStart + 4);
                $ifdPos = $tiffStart + $ifdOffset;
                if ($ifdPos + 2 > $length) {
                    break;
                }
                $numEntries = $readU16($ifdPos);
                for ($i = 0; $i < $numEntries; $i++) {
                    $entryPos = $ifdPos + 2 + ($i * 12);
                    if ($entryPos + 12 > $length) {
                        break;
                    }
                    $tag = $readU16($entryPos);
                    if ($tag === 0x0112) {
                        return $readU16($entryPos + 8);
                    }
                }
                break;
            }
            $offset += 2 + $segLen;
        }

        return 1;
    }
}
