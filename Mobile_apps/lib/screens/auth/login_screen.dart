import 'package:flutter/material.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/captcha_verification_widget.dart';
import '../../widgets/social_account_sheets.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback onLoginSuccess;
  final Future<bool> Function(String identifier, String password)? onLoginWithCredentials;
  final AppState? appState;

  const LoginScreen({
    super.key,
    required this.onLoginSuccess,
    this.onLoginWithCredentials,
    this.appState,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _nikController = TextEditingController(text: 'anggota@koperasi.id');
  final _pinController = TextEditingController(text: 'password123');
  final CaptchaController _captchaController = CaptchaController();
  bool _isLoading = false;
  String? _errorMessage;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _nikController.dispose();
    _pinController.dispose();
    _captchaController.dispose();
    super.dispose();
  }

  Future<bool> _ensureCaptchaVerifiedForLogin() async {
    if (_captchaController.isVerified) return true;

    // Jika pengguna sudah mengetikkan kode di kotak CAPTCHA halaman login, validasi langsung
    if (_captchaController.inputController.text.trim().isNotEmpty) {
      final ok = _captchaController.verify();
      if (ok) return true;
      setState(() {
        _errorMessage =
            _captchaController.errorMessage ?? 'Verifikasi CAPTCHA gagal. Silakan periksa kembali.';
      });
      return false;
    }

    // Jika belum mengisi CAPTCHA, tampilkan tahap modal verifikasi CAPTCHA sebelum masuk
    final verifiedViaModal = await CaptchaVerificationSheet.show(
      context,
      title: 'Tahap Verifikasi Keamanan Login',
      subtitle:
          'Selesaikan verifikasi CAPTCHA terlebih dahulu sebelum masuk ke portal Koperasi Migrant Care.',
      confirmLabel: 'Verifikasi & Masuk',
    );
    if (!mounted) return false;
    if (verifiedViaModal) {
      _captchaController.markVerifiedExternally();
      return true;
    }
    return false;
  }

  void _handleLogin([String? customUser, String? customPass]) async {
    final user = customUser ?? _nikController.text.trim();
    final pass = customPass ?? _pinController.text.trim();

    if (user.isEmpty || pass.isEmpty) {
      setState(() => _errorMessage = 'Email/NIK dan kata sandi wajib diisi.');
      return;
    }

    final captchaOk = await _ensureCaptchaVerifiedForLogin();
    if (!captchaOk || !mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    if (widget.onLoginWithCredentials != null) {
      final success = await widget.onLoginWithCredentials!(user, pass);
      if (!success) {
        if (mounted) {
          _captchaController.reset();
          setState(() {
            _isLoading = false;
            _errorMessage = 'Email/NIK atau kata sandi tidak cocok dengan data database koperasi.';
          });
        }
        return;
      }
      widget.onLoginSuccess();
    } else {
      await Future.delayed(const Duration(milliseconds: 600));
      widget.onLoginSuccess();
    }
    if (mounted) setState(() => _isLoading = false);
  }

  void _openRegisterScreen() {
    final appState = widget.appState ?? AppState();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RegisterScreen(
          appState: appState,
          onRegisterSuccessWithEmail: (email) {
            setState(() {
              _nikController.text = email;
              _pinController.clear();
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 360;
            final horizontalPadding = isNarrow ? 16.0 : 24.0;

            return SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: isNarrow ? 18.0 : 24.0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: isNarrow ? 8 : 16),

                  // Logo Header (Sesuai Mockup Medisafe Style)
                  Center(
                    child: Container(
                      width: isNarrow ? 72 : 80,
                      height: isNarrow ? 72 : 80,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Icon(
                          Icons.diversity_3_rounded,
                          size: isNarrow ? 36 : 42,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

              // Brand Title & Tagline
              const Text(
                'Migrant Care',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppColors.dark,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Koperasi Konsumen Desa Peduli Buruh Migran Indramayu\nMasuk ke Akun Portal Anggota',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.mutedText,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),

              // Kotak Pesan Error
              if (_errorMessage != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1F2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFFFECDD3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: Color(0xFFE11D48), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFBE123C),
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              // Label & Input 1: Email / NIK
              _buildInputLabel('Email, NIK, atau Nomor Anggota'),
              TextField(
                controller: _nikController,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.badge_outlined, size: 20, color: AppColors.mutedText),
                  hintText: 'contoh: anggota@koperasi.id / NIK',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Label & Input 2: Kata Sandi
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildInputLabel('Kata Sandi Akun'),
                  GestureDetector(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Silakan hubungi Sekretariat Koperasi di kantor desa untuk reset sandi.'),
                          backgroundColor: AppColors.primary,
                        ),
                      );
                    },
                    child: const Text(
                      'Lupa Sandi?',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              TextField(
                controller: _pinController,
                obscureText: _obscurePassword,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: AppColors.mutedText),
                  hintText: 'Masukkan kata sandi akun',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(28),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      size: 20,
                      color: AppColors.lightText,
                    ),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Tahap Verifikasi Keamanan (CAPTCHA)
              CaptchaVerificationCard(
                controller: _captchaController,
                compact: true,
                title: 'Verifikasi Keamanan (CAPTCHA)',
                onVerified: () {
                  if (_errorMessage != null && _errorMessage!.contains('CAPTCHA')) {
                    setState(() => _errorMessage = null);
                  }
                },
              ),
              const SizedBox(height: 20),

              // Tombol Masuk (Solid Green Capsule Pill)
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : () => _handleLogin(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text(
                          'Masuk ke Akun Koperasi',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                ),
              ),
              const SizedBox(height: 18),

              // Link Daftar Anggota Baru (Pill Outlined)
              SizedBox(
                height: 50,
                child: OutlinedButton(
                  onPressed: _isLoading ? null : _openRegisterScreen,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.primary, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.person_add_alt_1_rounded, size: 18),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Daftar Calon Anggota Baru',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Divider "Atau Masuk Dengan Akun Sosial Tertaut"
              Row(
                children: const [
                  Expanded(child: Divider(color: Color(0xFFE5E7EB))),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      'ATAU MASUK DENGAN AKUN TERTAUT',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9.0,
                        fontWeight: FontWeight.w800,
                        color: AppColors.lightText,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                  Expanded(child: Divider(color: Color(0xFFE5E7EB))),
                ],
              ),
              const SizedBox(height: 14),

              // Tombol Login Cepat: Di Android tampil Google & Facebook (Apple ID hanya di iOS/macOS)
              Row(
                children: [
                  Expanded(
                    child: _buildSocialLoginButton(
                      providerId: 'google',
                      label: 'Google',
                    ),
                  ),
                  if (SocialProviderMeta.isApplePlatform) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: _buildSocialLoginButton(
                        providerId: 'apple',
                        label: 'Apple ID',
                      ),
                    ),
                  ],
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildSocialLoginButton(
                      providerId: 'facebook',
                      label: 'Facebook',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // 1-Click Demo Login Terintegrasi Database
              InkWell(
                onTap: _isLoading ? null : () => _handleLogin('anggota@koperasi.id', 'password123'),
                borderRadius: BorderRadius.circular(22),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.primaryBorder, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.verified_user_rounded, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              'DEMO LOGIN ANGGOTA AKTIF',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: AppColors.primary,
                                letterSpacing: 0.5,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Hj. Siti Masitoh (Purna PMI)',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: AppColors.dark,
                              ),
                            ),
                            Text(
                              'NIK: 3212015509880002 • Data Riil PostgreSQL',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.arrow_forward_rounded, color: AppColors.primary, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Info Koperasi Footer
              Center(
                child: Text(
                  'Koperasi Konsumen Berbadan Hukum Kemenkop UKM\nDesa Karanganyar, Pasekan, Indramayu',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.lightText,
                    height: 1.4,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  ),
);
}

  Widget _buildSocialLoginButton({
    required String providerId,
    required String label,
  }) {
    return InkWell(
      onTap: _isLoading || widget.appState == null
          ? null
          : () async {
              final captchaOk = await _ensureCaptchaVerifiedForLogin();
              if (!captchaOk || !mounted) return;
              SocialLoginPickerSheet.show(
                context: context,
                appState: widget.appState!,
                providerId: providerId,
              );
            },
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE2E8F0), width: 1.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SocialBrandBadge(providerId: providerId, size: 26),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6, left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: AppColors.dark,
        ),
      ),
    );
  }
}
