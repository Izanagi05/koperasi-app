<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class SecurityHeadersMiddleware
{
    /**
     * Handle an incoming request and attach OWASP Top 10 security headers.
     *
     * @param  \Closure(\Illuminate\Http\Request): (\Symfony\Component\HttpFoundation\Response)  $next
     */
    public function handle(Request $request, Closure $next): Response
    {
        // Hilangkan header fingerprinting server
        if (function_exists('header_remove')) {
            @header_remove('X-Powered-By');
        }

        $response = $next($request);

        // Header Standar Keamanan OWASP
        $response->headers->set('X-Frame-Options', 'SAMEORIGIN'); // Anti-Clickjacking
        $response->headers->set('X-Content-Type-Options', 'nosniff'); // Anti-MIME Sniffing
        $response->headers->set('X-XSS-Protection', '1; mode=block'); // XSS Filter
        $response->headers->set('Referrer-Policy', 'strict-origin-when-cross-origin');
        $response->headers->set('Permissions-Policy', 'camera=(), microphone=(), geolocation=()');

        // Content Security Policy untuk API & Flutter Web
        if ($request->is('app*')) {
            // CSP fleksibel khusus Flutter Web (CanvasKit, WASM, Google Fonts)
            $csp = "default-src 'self' 'unsafe-inline' 'unsafe-eval' data: blob: https:; script-src 'self' 'unsafe-inline' 'unsafe-eval' 'wasm-unsafe-eval' blob: https://www.gstatic.com https://fonts.googleapis.com; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src 'self' data: https://fonts.gstatic.com; img-src 'self' data: https: blob:; connect-src * 'self' data: blob: https:;";
            $response->headers->set('Content-Security-Policy', $csp);
        } else {
            $csp = "default-src 'self' data: https:; script-src 'self' 'unsafe-inline' https://fonts.googleapis.com; style-src 'self' 'unsafe-inline' https://fonts.googleapis.com; font-src 'self' https://fonts.gstatic.com; img-src 'self' data: https: blob:; connect-src * 'self' http://localhost:8443 http://127.0.0.1:8000 http://localhost:8000 ws://localhost:8443;";
            $response->headers->set('Content-Security-Policy', $csp);
        }

        // HSTS jika koneksi aman (HTTPS)
        if ($request->isSecure()) {
            $response->headers->set('Strict-Transport-Security', 'max-age=31536000; includeSubDomains; preload');
        }

        return $response;
    }
}
