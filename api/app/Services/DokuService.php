<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;
use RuntimeException;

class DokuService
{
    public static function clientId(): string
    {
        return (string) (config('services.doku.client_id') ?: env('DOKU_CLIENT_ID', ''));
    }

    public static function secretKey(): string
    {
        return (string) (config('services.doku.secret_key') ?: env('DOKU_SECRET_KEY', ''));
    }

    public static function baseUrl(): string
    {
        return rtrim((string) (config('services.doku.base_url') ?: env('DOKU_BASE_URL', 'https://api-sandbox.doku.com')), '/');
    }

    public static function generateDigest(string $rawBody): string
    {
        return base64_encode(hash('sha256', $rawBody, true));
    }

    public static function generateSignature(
        string $clientId,
        string $requestId,
        string $requestTimestamp,
        string $requestTarget,
        ?string $digest,
        string $secretKey
    ): string {
        $components = [
            "Client-Id:{$clientId}",
            "Request-Id:{$requestId}",
            "Request-Timestamp:{$requestTimestamp}",
            "Request-Target:{$requestTarget}",
        ];
        if (!empty($digest)) {
            $components[] = "Digest:{$digest}";
        }
        $raw = implode("\n", $components);
        return 'HMACSHA256=' . base64_encode(hash_hmac('sha256', $raw, $secretKey, true));
    }

    /**
     * Membuat sesi halaman DOKU Checkout (/checkout/v1/payment).
     */
    public static function createCheckout(
        string $invoiceNumber,
        int $amount,
        array $customer = [],
        int $dueMinutes = 60
    ): array {
        $clientId = self::clientId();
        $secretKey = self::secretKey();
        if ($clientId === '' || $secretKey === '') {
            throw new RuntimeException('Kredensial DOKU_CLIENT_ID atau DOKU_SECRET_KEY belum dikonfigurasi.');
        }

        $target = '/checkout/v1/payment';
        $requestId = (string) Str::uuid();
        $timestamp = gmdate('Y-m-d\TH:i:s\Z');

        $payload = [
            'order' => [
                'amount' => $amount,
                'invoice_number' => $invoiceNumber,
                'currency' => 'IDR',
            ],
            'payment' => [
                'payment_due_date' => $dueMinutes,
            ],
            'customer' => [
                'id' => (string) ($customer['id'] ?? 'AGT-KOP'),
                'name' => (string) ($customer['name'] ?? 'Anggota Koperasi'),
                'email' => (string) ($customer['email'] ?? 'anggota@koperasi.id'),
                'phone' => (string) ($customer['phone'] ?? '081234567890'),
            ],
        ];

        $rawBody = json_encode($payload, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
        $digest = self::generateDigest($rawBody);
        $signature = self::generateSignature($clientId, $requestId, $timestamp, $target, $digest, $secretKey);

        $response = Http::withHeaders([
            'Client-Id' => $clientId,
            'Request-Id' => $requestId,
            'Request-Timestamp' => $timestamp,
            'Request-Target' => $target,
            'Digest' => $digest,
            'Signature' => $signature,
            'Content-Type' => 'application/json',
        ])
            ->withBody($rawBody, 'application/json')
            ->timeout(15)
            ->post(self::baseUrl() . $target);

        $json = $response->json() ?? [];
        if (!$response->successful() || empty($json['response']['payment']['url'])) {
            $errMsg = $json['error']['message'] ?? $json['message'][0] ?? $response->body();
            throw new RuntimeException('Gagal membuat pembayaran DOKU: ' . (is_string($errMsg) ? $errMsg : json_encode($errMsg)));
        }

        return [
            'invoice_number' => $json['response']['order']['invoice_number'] ?? $invoiceNumber,
            'session_id' => $json['response']['order']['session_id'] ?? null,
            'token_id' => $json['response']['payment']['token_id'] ?? null,
            'checkout_url' => $json['response']['payment']['url'],
            'expired_datetime' => $json['response']['payment']['expired_datetime'] ?? null,
            'payment_methods' => $json['response']['payment']['payment_method_types'] ?? [],
        ];
    }

    /**
     * Mengecek status order DOKU secara realtime (/orders/v1/status/{invoice}).
     */
    public static function checkStatus(string $invoiceNumber): array
    {
        $clientId = self::clientId();
        $secretKey = self::secretKey();
        if ($clientId === '' || $secretKey === '') {
            throw new RuntimeException('Kredensial DOKU belum dikonfigurasi.');
        }

        $target = '/orders/v1/status/' . urlencode($invoiceNumber);
        $requestId = (string) Str::uuid();
        $timestamp = gmdate('Y-m-d\TH:i:s\Z');
        $signature = self::generateSignature($clientId, $requestId, $timestamp, $target, null, $secretKey);

        $response = Http::withHeaders([
            'Client-Id' => $clientId,
            'Request-Id' => $requestId,
            'Request-Timestamp' => $timestamp,
            'Request-Target' => $target,
            'Signature' => $signature,
            'Content-Type' => 'application/json',
        ])
            ->timeout(15)
            ->get(self::baseUrl() . $target);

        $json = $response->json() ?? [];
        if (!$response->successful()) {
            $errMsg = $json['error']['message'] ?? $response->body();
            throw new RuntimeException('Gagal mengecek status DOKU: ' . (is_string($errMsg) ? $errMsg : json_encode($errMsg)));
        }

        return $json;
    }

    /**
     * Verifikasi signature webhook HTTP Notifications DOKU.
     */
    public static function verifyWebhookSignature(array $headers, string $rawBody, string $requestTarget = '/api/payment-gateway/doku/webhook'): bool
    {
        $normalized = [];
        foreach ($headers as $k => $v) {
            $normalized[strtolower($k)] = is_array($v) ? ($v[0] ?? '') : (string) $v;
        }

        $clientId = $normalized['client-id'] ?? '';
        $requestId = $normalized['request-id'] ?? '';
        $timestamp = $normalized['request-timestamp'] ?? '';
        $receivedSig = $normalized['signature'] ?? '';

        if ($clientId === '' || $requestId === '' || $timestamp === '' || $receivedSig === '') {
            return false;
        }
        if ($clientId !== self::clientId()) {
            return false;
        }

        $digest = self::generateDigest($rawBody);
        $expected = self::generateSignature(
            $clientId,
            $requestId,
            $timestamp,
            $requestTarget,
            $digest,
            self::secretKey()
        );

        return hash_equals($expected, $receivedSig);
    }
}
