<?php

namespace App\Http\Middleware;

use Closure;
use Illuminate\Http\Request;
use Symfony\Component\HttpFoundation\Response;

class RoleMiddleware
{
    /**
     * Handle an incoming request and verify user role against allowed roles.
     *
     * @param  \Closure(\Illuminate\Http\Request): (\Symfony\Component\HttpFoundation\Response)  $next
     * @param  string  ...$roles
     */
    public function handle(Request $request, Closure $next, ...$roles): Response
    {
        $user = $request->user();

        if (!$user) {
            return response()->json([
                'success' => false,
                'message' => 'Otentikasi dibutuhkan.',
            ], 401);
        }

        // Jika user adalah superadmin / ketua, selalu izinkan
        if ($user->role === 'ketua' || $user->role === 'admin') {
            return $next($request);
        }

        // Cek apakah peran user terdaftar di daftar peran yang diizinkan
        if (!in_array($user->role, $roles)) {
            return response()->json([
                'success' => false,
                'message' => 'Akses ditolak. Peran ' . strtoupper($user->role) . ' tidak memiliki otorisasi untuk tindakan ini.',
            ], 403);
        }

        return $next($request);
    }
}
