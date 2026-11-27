<?php

namespace App\Http\Controllers;

use Illuminate\Foundation\Auth\Access\AuthorizesRequests;
use Illuminate\Foundation\Bus\DispatchesJobs;
use Illuminate\Foundation\Validation\ValidatesRequests;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Routing\Controller as BaseController;
use Illuminate\Support\Facades\DB;
use Throwable;

/**
 * Base controller bawaan aplikasi Laravel.
 * Helper respons JSON, resolusi identifier anti-tebak (public slug/token),
 * dan sinkronisasi paginasi diletakkan di sini supaya seluruh controller modul
 * dapat langsung memakainya secara konsisten.
 */
class Controller extends BaseController
{
    use AuthorizesRequests, DispatchesJobs, ValidatesRequests;

    private const PUBLIC_ID_XOR_KEY = 384917;
    private const PUBLIC_ID_CHK_MUL = 7919;
    private const PUBLIC_ID_CHK_XOR = 104729;

    protected function success(string $message, mixed $data, int $httpStatus = 200): JsonResponse
    {
        return response()->json([
            'message' => $message,
            'status' => true,
            'data' => $data,
            'error' => null,
        ], $httpStatus);
    }

    protected function failure(string $message, mixed $error = null, int $httpStatus = 400): JsonResponse
    {
        return response()->json([
            'message' => $message,
            'status' => false,
            'data' => null,
            'error' => $error,
        ], $httpStatus);
    }

    protected function exceptionResponse(string $message, Throwable $e): JsonResponse
    {
        $error = config('app.debug')
            ? $e->getMessage()
            : 'Terjadi kesalahan pada server.';

        return $this->failure($message, $error, 500);
    }

    /**
     * Sinkronisasi jumlah baris per halaman (per_page / limit / all) antara FE dan BE.
     * Mendukung pengambilan dari body request (POST) maupun query parameter (GET).
     */
    protected function resolvePerPage(Request $request, int $default = 200, int $max = 1000): int
    {
        if ($request->boolean('all') || strtolower((string) $request->input('per_page')) === 'all') {
            return $max;
        }

        $raw = $request->input('per_page')
            ?? $request->input('limit')
            ?? $request->query('per_page')
            ?? $request->query('limit');

        if ($raw === null || $raw === '') {
            return $default;
        }

        return min(max((int) $raw, 1), $max);
    }

    /**
     * Menghasilkan public slug ber-checksum yang deterministik dan selaras 1:1 dengan Frontend.
     */
    protected function encodePublicId(int|string $id, ?string $code = null): string
    {
        $num = (int) $id;
        if ($num <= 0) {
            return (string) $id;
        }

        $xorVal = $num ^ self::PUBLIC_ID_XOR_KEY;
        $chkVal = (($num * self::PUBLIC_ID_CHK_MUL) ^ self::PUBLIC_ID_CHK_XOR) & 0xFFFF;

        $xor36 = base_convert((string) $xorVal, 10, 36);
        $chk36 = str_pad(base_convert((string) $chkVal, 10, 36), 4, '0', STR_PAD_LEFT);

        $prefix = strtolower(trim((string) ($code ?: 'kpr')));
        $prefix = trim((string) preg_replace('/[^a-z0-9]+/', '-', $prefix), '-');
        if ($prefix === '') {
            $prefix = 'kpr';
        }

        return "{$prefix}-{$xor36}-{$chk36}";
    }

    /**
     * Mendekode public slug ber-checksum kembali menjadi ID numerik.
     */
    protected function decodePublicId(int|string|null $identifier): ?int
    {
        if ($identifier === null || $identifier === '') {
            return null;
        }

        if (is_int($identifier)) {
            return $identifier > 0 ? $identifier : null;
        }

        $str = trim((string) $identifier);
        if ($str === '') {
            return null;
        }

        if (preg_match('/(?:^|-)([a-z0-9]+)-([a-z0-9]{4})$/i', $str, $matches)) {
            $xorVal = (int) base_convert(strtolower($matches[1]), 36, 10);
            $chkVal = (int) base_convert(strtolower($matches[2]), 36, 10);

            $candidate = $xorVal ^ self::PUBLIC_ID_XOR_KEY;
            $expectedChk = (($candidate * self::PUBLIC_ID_CHK_MUL) ^ self::PUBLIC_ID_CHK_XOR) & 0xFFFF;

            if ($candidate > 0 && $expectedChk === $chkVal) {
                return $candidate;
            }
        }

        if (ctype_digit($str)) {
            $num = (int) $str;
            return $num > 0 ? $num : null;
        }

        return null;
    }

    /**
     * Meresolusi identifier (baik public slug ber-checksum, nomor unik/kode bisnis, maupun ID numerik)
     * menjadi primary key integer di database PostgreSQL.
     */
    protected function resolveEntityId(
        int|string|null $identifier,
        ?string $table = null,
        string $pkColumn = 'id',
        array $codeColumns = []
    ): int {
        $decoded = $this->decodePublicId($identifier);
        if ($decoded !== null) {
            return $decoded;
        }

        $str = trim((string) $identifier);
        if ($str !== '' && $table && !empty($codeColumns)) {
            $query = DB::table($table);
            $query->where(function ($q) use ($codeColumns, $str) {
                foreach ($codeColumns as $idx => $col) {
                    if ($idx === 0) {
                        $q->whereRaw("LOWER(CAST({$col} AS TEXT)) = LOWER(?)", [$str]);
                    } else {
                        $q->orWhereRaw("LOWER(CAST({$col} AS TEXT)) = LOWER(?)", [$str]);
                    }
                }
            });
            $foundId = $query->value($pkColumn);
            if ($foundId !== null) {
                return (int) $foundId;
            }
        }

        return (int) $identifier;
    }
}
