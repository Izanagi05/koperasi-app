<?php

namespace App\Services;

use Illuminate\Http\UploadedFile;
use Illuminate\Support\Facades\File;
use Illuminate\Support\Str;

class ImageCompressionService
{
    /**
     * Kompresi dan simpan gambar (mendukung UploadedFile atau data:image/ base64)
     *
     * @param mixed $input UploadedFile|string
     * @param string $folder Subfolder di dalam storage/app/public/
     * @param int $maxWidth Resolusi lebar maksimal (default 1920px untuk web)
     * @param int $maxHeight Resolusi tinggi maksimal (default 1080px)
     * @param int $quality Tingkat kompresi WebP/JPEG (default 80%)
     * @return string|null Path URL publik (/storage/...) atau null jika gagal
     */
    public static function compressAndSave($input, string $folder = 'cms', int $maxWidth = 1920, int $maxHeight = 1080, int $quality = 80, string $disk = 'public'): ?string
    {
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
            $binaryData = file_get_contents($input->getRealPath());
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

        // Pastikan folder tujuan exists (sesuai disk)
        $isLocal = ($disk === 'local');
        $targetDir = $isLocal ? storage_path("app/{$folder}") : storage_path("app/public/{$folder}");
        if (!File::isDirectory($targetDir)) {
            File::makeDirectory($targetDir, 0755, true, true);
        }

        // Cek dukungan ekstensi GD
        if (function_exists('imagecreatefromstring')) {
            try {
                $srcImage = @imagecreatefromstring($binaryData);
                if ($srcImage !== false) {
                    $srcImage = self::fixExifOrientation($srcImage, $binaryData);
                    $origWidth = imagesx($srcImage);
                    $origHeight = imagesy($srcImage);

                    // Hitung rasio resize agar proporsional
                    $scale = 1.0;
                    if ($origWidth > $maxWidth || $origHeight > $maxHeight) {
                        $scale = min($maxWidth / max(1, $origWidth), $maxHeight / max(1, $origHeight));
                    }

                    $newWidth = max(1, (int) round($origWidth * $scale));
                    $newHeight = max(1, (int) round($origHeight * $scale));

                    $newImage = imagecreatetruecolor($newWidth, $newHeight);

                    // Pertahankan transparansi PNG / WebP
                    imagealphablending($newImage, false);
                    imagesavealpha($newImage, true);
                    $transparent = imagecolorallocatealpha($newImage, 255, 255, 255, 127);
                    imagefilledrectangle($newImage, 0, 0, $newWidth, $newHeight, $transparent);

                    // Resize dengan interpolasi halus
                    imagecopyresampled($newImage, $srcImage, 0, 0, 0, 0, $newWidth, $newHeight, $origWidth, $origHeight);

                    // Simpan sebagai WebP teroptimasi jika didukung, jika tidak simpan sebagai JPEG
                    if (function_exists('imagewebp')) {
                        $filename = Str::random(24) . '.webp';
                        $fullPath = $targetDir . DIRECTORY_SEPARATOR . $filename;
                        imagewebp($newImage, $fullPath, $quality);
                    } else {
                        $filename = Str::random(24) . '.jpg';
                        $fullPath = $targetDir . DIRECTORY_SEPARATOR . $filename;
                        imagejpeg($newImage, $fullPath, $quality);
                    }

                    imagedestroy($srcImage);
                    imagedestroy($newImage);

                    return $isLocal ? "{$folder}/{$filename}" : "/storage/{$folder}/{$filename}";
                }
            } catch (\Throwable $e) {
                // Fallback jika pemrosesan GD gagal
            }
        }

        // Fallback jika GD tidak tersedia: simpan binary langsung (hindari svg untuk cegah XSS)
        $fallbackExt = in_array($originalExt, ['jpeg', 'jpg', 'png', 'webp', 'gif']) ? $originalExt : 'jpg';
        $filename = Str::random(24) . '.' . $fallbackExt;
        $fullPath = $targetDir . DIRECTORY_SEPARATOR . $filename;
        file_put_contents($fullPath, $binaryData);

        return $isLocal ? "{$folder}/{$filename}" : "/storage/{$folder}/{$filename}";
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
