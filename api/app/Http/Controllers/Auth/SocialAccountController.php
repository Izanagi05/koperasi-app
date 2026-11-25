<?php

namespace App\Http\Controllers\Auth;

use App\Http\Controllers\Controller;
use App\Models\User;
use App\Models\UserSocialAccount;
use App\Services\AuditLogService;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;
use Illuminate\Validation\ValidationException;
use Throwable;

class SocialAccountController extends Controller
{
    private const ALLOWED_PROVIDERS = ['google', 'apple', 'facebook'];

    /**
     * Daftar akun sosial milik pengguna yang sedang login.
     */
    public function index(): JsonResponse
    {
        try {
            $user = auth('api')->user();
            if (!$user instanceof User) {
                return $this->failure('Pengguna belum terautentikasi.', null, 401);
            }

            $accounts = $user->socialAccounts()
                ->orderBy('provider')
                ->get()
                ->values();

            return $this->success('Daftar akun sosial berhasil diambil.', $accounts);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal mengambil daftar akun sosial.', $e);
        }
    }

    /**
     * Menautkan akun Google / Apple ID / Facebook ke akun yang sedang terautentikasi.
     */
    public function link(Request $request): JsonResponse
    {
        try {
            $user = auth('api')->user();
            if (!$user instanceof User) {
                return $this->failure('Pengguna belum terautentikasi.', null, 401);
            }

            $validated = $request->validate([
                'provider' => ['required', 'string', Rule::in(self::ALLOWED_PROVIDERS)],
                'provider_email' => ['required', 'email', 'max:255'],
                'provider_name' => ['nullable', 'string', 'max:255'],
                'provider_id' => ['nullable', 'string', 'max:255'],
                'avatar_url' => ['nullable', 'string', 'max:2048'],
            ]);

            $provider = strtolower(trim($validated['provider']));
            $email = strtolower(trim($validated['provider_email']));

            $conflict = UserSocialAccount::query()
                ->where('provider', $provider)
                ->whereRaw('LOWER(provider_email) = ?', [$email])
                ->where('user_id', '!=', $user->getKey())
                ->first();

            if ($conflict) {
                return $this->failure(
                    'Email sosial tersebut sudah ditautkan ke akun pengguna lain.',
                    ['provider_email' => ['Sudah digunakan oleh akun lain.']],
                    422
                );
            }

            $account = DB::transaction(function () use ($user, $provider, $email, $validated, $request) {
                $existing = UserSocialAccount::query()
                    ->where('user_id', $user->getKey())
                    ->where('provider', $provider)
                    ->lockForUpdate()
                    ->first();

                if ($existing) {
                    $existing->fill([
                        'provider_email' => $email,
                        'provider_name' => $validated['provider_name'] ?? $user->name,
                        'provider_id' => $validated['provider_id'] ?? $existing->provider_id,
                        'avatar_url' => $validated['avatar_url'] ?? $existing->avatar_url,
                    ]);
                    $existing->save();
                    $saved = $existing;
                } else {
                    $saved = UserSocialAccount::query()->create([
                        'user_id' => $user->getKey(),
                        'provider' => $provider,
                        'provider_email' => $email,
                        'provider_name' => $validated['provider_name'] ?? $user->name,
                        'provider_id' => $validated['provider_id'] ?? null,
                        'avatar_url' => $validated['avatar_url'] ?? null,
                    ]);
                }

                AuditLogService::record(
                    'LINK_SOCIAL',
                    'autentikasi',
                    'user_social_accounts',
                    $saved->id,
                    "Menautkan akun {$provider} ({$email}) ke pengguna {$user->name}.",
                    [],
                    ['provider' => $provider, 'provider_email' => $email],
                    $user,
                    $request
                );

                return $saved;
            });

            $accounts = $user->socialAccounts()->orderBy('provider')->get()->values();

            return $this->success('Akun sosial berhasil ditautkan.', [
                'social_account' => $account,
                'social_accounts' => $accounts,
            ]);
        } catch (ValidationException $e) {
            return $this->failure('Validasi penautan akun sosial gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal menautkan akun sosial.', $e);
        }
    }

    /**
     * Memutuskan tautan akun sosial tertentu milik pengguna yang sedang login.
     */
    public function unlink(Request $request, string $provider): JsonResponse
    {
        try {
            $user = auth('api')->user();
            if (!$user instanceof User) {
                return $this->failure('Pengguna belum terautentikasi.', null, 401);
            }

            $cleanProvider = strtolower(trim($provider));
            if (!in_array($cleanProvider, self::ALLOWED_PROVIDERS, true)) {
                return $this->failure('Penyedia login sosial tidak dikenali.', null, 422);
            }

            DB::transaction(function () use ($user, $cleanProvider, $request) {
                $existing = UserSocialAccount::query()
                    ->where('user_id', $user->getKey())
                    ->where('provider', $cleanProvider)
                    ->first();

                if ($existing) {
                    $oldEmail = $existing->provider_email;
                    $existing->delete();

                    AuditLogService::record(
                        'UNLINK_SOCIAL',
                        'autentikasi',
                        'user_social_accounts',
                        $existing->id,
                        "Memutuskan tautan {$cleanProvider} ({$oldEmail}) dari pengguna {$user->name}.",
                        ['provider' => $cleanProvider, 'provider_email' => $oldEmail],
                        [],
                        $user,
                        $request
                    );
                }
            });

            $accounts = $user->socialAccounts()->orderBy('provider')->get()->values();

            return $this->success('Tautan akun sosial berhasil diputuskan.', [
                'social_accounts' => $accounts,
            ]);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal memutuskan tautan akun sosial.', $e);
        }
    }

    /**
     * Daftar akun sosial tertaut (ringkasan untuk pemilih akun di halaman login mobile).
     */
    public function publicList(Request $request): JsonResponse
    {
        try {
            $query = UserSocialAccount::query()
                ->with(['user:id,id_peran,name,status', 'user.peran:id_peran,nama'])
                ->whereHas('user', fn ($q) => $q->where('status', 'aktif'))
                ->orderByDesc('updated_at');

            if ($request->filled('provider')) {
                $provider = strtolower(trim((string) $request->query('provider')));
                $query->where('provider', $provider);
            }

            $items = $query->limit(50)->get()->map(fn (UserSocialAccount $item) => [
                'provider' => $item->provider,
                'email' => $item->provider_email,
                'displayName' => $item->provider_name ?: ($item->user?->name ?? 'Pengguna Koperasi'),
                'memberFullName' => $item->user?->name ?? 'Pengguna Koperasi',
                'role' => $item->user?->peran?->nama ?? 'anggota',
                'avatarUrl' => $item->avatar_url,
            ])->values();

            return $this->success('Daftar akun sosial tertaut berhasil diambil.', $items);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal mengambil daftar akun sosial tertaut.', $e);
        }
    }

    /**
     * Autentikasi SSO menggunakan provider & email sosial yang telah ditautkan.
     */
    public function socialLogin(Request $request): JsonResponse
    {
        try {
            $validated = $request->validate([
                'provider' => ['required', 'string', Rule::in(self::ALLOWED_PROVIDERS)],
                'provider_email' => ['required', 'email', 'max:255'],
                'provider_id' => ['nullable', 'string', 'max:255'],
            ]);

            $provider = strtolower(trim($validated['provider']));
            $email = strtolower(trim($validated['provider_email']));

            $link = UserSocialAccount::query()
                ->with(['user.peran', 'user.anggota.setoranAwalSp.simpanan.jenisSimpanan'])
                ->where('provider', $provider)
                ->whereRaw('LOWER(provider_email) = ?', [$email])
                ->first();

            if (!$link || !$link->user) {
                return $this->failure(
                    'Akun sosial tersebut belum ditautkan ke akun koperasi mana pun.',
                    null,
                    404
                );
            }

            $user = $link->user;
            if (strtolower(trim((string) $user->status)) !== 'aktif') {
                return $this->failure('Akun pengguna tidak aktif.', null, 403);
            }

            $anggota = $user->anggota;
            if (
                $anggota &&
                in_array(strtolower(trim((string) $anggota->status_keanggotaan)), ['nonaktif', 'non-aktif', 'keluar'], true)
            ) {
                return $this->failure('Status keanggotaan Anda tidak mengizinkan login.', null, 403);
            }

            $token = auth('api')->login($user);
            if (!$token) {
                return $this->failure('Token autentikasi gagal dibuat.', null, 500);
            }

            AuditLogService::record(
                'SOCIAL_LOGIN',
                'autentikasi',
                'user_social_accounts',
                $link->id,
                "Login SSO ({$provider}) untuk {$user->name}.",
                [],
                ['provider' => $provider, 'provider_email' => $email],
                $user,
                $request
            );

            $roleName = strtolower(trim((string) ($user->peran?->nama ?? 'anggota')));
            $socialAccounts = $user->socialAccounts()->orderBy('provider')->get()->values();

            $payloadUser = [
                'id' => $user->getKey(),
                'name' => $user->name,
                'email' => $user->email,
                'role' => $roleName,
                'social_accounts' => $socialAccounts,
                'anggota' => $anggota ? [
                    'id_anggota' => $anggota->id_anggota,
                    'nomor_anggota' => $anggota->nomor_anggota,
                    'nomor_register' => $anggota->nomor_register,
                    'nama_lengkap' => $anggota->nama_lengkap,
                    'status_keanggotaan' => $anggota->status_keanggotaan,
                    'nomor_telepon' => $anggota->nomor_telepon,
                    'email' => $anggota->email,
                    'alamat' => $anggota->alamat,
                    'total_simpanan_pokok' => $anggota->total_simpanan_pokok,
                    'level_akses' => $anggota->level_akses,
                    'setoran_awal_sp' => $anggota->setoranAwalSp ? [
                        'id_transaksi_simpanan' => $anggota->setoranAwalSp->id_transaksi_simpanan,
                        'id_simpanan' => $anggota->setoranAwalSp->id_simpanan,
                        'nominal' => $anggota->setoranAwalSp->nominal,
                        'tanggal_pembayaran' => $anggota->setoranAwalSp->tanggal_pembayaran,
                        'metode_pembayaran' => $anggota->setoranAwalSp->metode_pembayaran,
                        'bukti_pembayaran' => $anggota->setoranAwalSp->bukti_pembayaran,
                        'jenis_transaksi' => $anggota->setoranAwalSp->jenis_transaksi,
                        'status' => $anggota->setoranAwalSp->status,
                        'catatan' => $anggota->setoranAwalSp->catatan,
                    ] : null,
                ] : null,
            ];

            return $this->success('Login SSO berhasil.', [
                'token' => $token,
                'token_type' => 'Bearer',
                'expires_in' => auth('api')->factory()->getTTL() * 60,
                'user' => $payloadUser,
            ]);
        } catch (ValidationException $e) {
            return $this->failure('Validasi login SSO gagal.', $e->errors(), 422);
        } catch (Throwable $e) {
            return $this->exceptionResponse('Gagal melakukan login SSO.', $e);
        }
    }
}
