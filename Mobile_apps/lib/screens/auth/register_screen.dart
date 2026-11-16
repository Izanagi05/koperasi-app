import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../providers/app_state.dart';
import '../../services/image_picker_helper.dart';
import '../../theme/app_theme.dart';
import '../../widgets/captcha_verification_widget.dart';

class RegisterScreen extends StatefulWidget {
  final AppState appState;
  final ValueChanged<String>? onRegisterSuccessWithEmail;

  const RegisterScreen({
    super.key,
    required this.appState,
    this.onRegisterSuccessWithEmail,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  int _currentStep = 1; // 1: Akun Digital, 2: Data KTP & Profil, 3: Konfirmasi, 4: Verifikasi CAPTCHA, 5: Selesai
  bool _isLoading = false;
  String? _errorMessage;

  // Step 1 Controllers (Akun Digital - Sesuai Website RegisterPage)
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // Step 2 Controllers (Data KTP & Identitas - Sesuai Website RegisterPage)
  final _fullNameController = TextEditingController();
  final _nikController = TextEditingController();
  final _birthPlaceController = TextEditingController(text: 'Indramayu');
  DateTime? _selectedBirthDate = DateTime(1995, 6, 15);
  String _selectedGender = 'Laki-laki';
  final _phoneController = TextEditingController();
  String _selectedOccupation = 'Purna Pekerja Migran Indonesia (PMI)';
  final _addressController = TextEditingController();
  Uint8List? _ktpImageBytes;
  String? _ktpFileName;
  String? _ktpBase64DataUri;
  bool _isPickingKtp = false;
  bool get _isKtpAttached => _ktpImageBytes != null && _ktpBase64DataUri != null;

  // Step 3 (Persetujuan AD/ART Koperasi & Simpanan Pokok)
  bool _agreeTerms = true;

  // Step 4 (Tahap Verifikasi Keamanan CAPTCHA)
  final CaptchaController _captchaController = CaptchaController();

  // Data hasil pendaftaran
  Map<String, dynamic>? _registrationResult;

  final List<String> _occupations = [
    'Purna Pekerja Migran Indonesia (PMI)',
    'Keluarga Buruh Migran',
    'Wirausaha / UMKM Pedesaan',
    'Petani / Pengolah Hasil Pertanian',
    'Peternak Unggas & Bebek Petelur',
    'Pedagang Pasar / Sembako',
    'Ibu Rumah Tangga Produktif',
    'Karyawan Swasta / Lainnya',
  ];

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _fullNameController.dispose();
    _nikController.dispose();
    _birthPlaceController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _captchaController.dispose();
    super.dispose();
  }

  // --- Validasi Langkah 1 (Akun Digital) ---
  bool _validateStep1() {
    setState(() => _errorMessage = null);
    final email = _emailController.text.trim();
    final pass = _passwordController.text;
    final confirmPass = _confirmPasswordController.text;
    final username = _usernameController.text.trim();

    if (username.isNotEmpty && username.length < 3) {
      setState(() => _errorMessage = 'Username minimal terdiri dari 3 karakter.');
      return false;
    }
    if (email.isEmpty || !RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      setState(() => _errorMessage = 'Harap masukkan alamat email yang valid.');
      return false;
    }
    if (pass.isEmpty || pass.length < 6) {
      setState(() => _errorMessage = 'Kata sandi minimal terdiri dari 6 karakter.');
      return false;
    }
    if (pass != confirmPass) {
      setState(() => _errorMessage = 'Konfirmasi kata sandi tidak cocok.');
      return false;
    }
    return true;
  }

  // --- Validasi Langkah 2 (Data KTP & Kontak) ---
  bool _validateStep2() {
    setState(() => _errorMessage = null);
    final fullName = _fullNameController.text.trim();
    final nik = _nikController.text.trim();
    final phone = _phoneController.text.trim();
    final birthPlace = _birthPlaceController.text.trim();
    final address = _addressController.text.trim();

    if (fullName.isEmpty || fullName.length < 3) {
      setState(() => _errorMessage = 'Nama lengkap sesuai KTP wajib diisi.');
      return false;
    }
    if (nik.isEmpty || nik.length != 16 || !RegExp(r'^[0-9]{16}$').hasMatch(nik)) {
      setState(() => _errorMessage = 'NIK wajib 16 digit angka sesuai KTP.');
      return false;
    }
    if (phone.isEmpty || phone.length < 9) {
      setState(() => _errorMessage = 'Nomor WhatsApp / HP wajib diisi (minimal 9 digit).');
      return false;
    }
    if (birthPlace.isEmpty) {
      setState(() => _errorMessage = 'Tempat lahir wajib diisi.');
      return false;
    }
    if (_selectedBirthDate == null) {
      setState(() => _errorMessage = 'Tanggal lahir wajib dipilih.');
      return false;
    }
    if (address.isEmpty || address.length < 6) {
      setState(() => _errorMessage = 'Alamat domisili lengkap wajib diisi (Desa, Blok, RT/RW).');
      return false;
    }
    return true;
  }

  Future<void> _pickBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate ?? DateTime(1995, 1, 1),
      firstDate: DateTime(1940),
      lastDate: DateTime.now().subtract(const Duration(days: 365 * 17)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.dark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedBirthDate = picked);
    }
  }

  Future<void> _pickKtpImage(ImageSource source) async {
    setState(() => _isPickingKtp = true);
    try {
      final PickedImageResult? result = await ImagePickerHelper.pickImage(
        fromCamera: source == ImageSource.camera,
        maxWidth: 1280,
        maxHeight: 960,
        imageQuality: 82,
      );

      if (result == null) {
        if (mounted) setState(() => _isPickingKtp = false);
        return;
      }

      final bytes = result.bytes;
      if (bytes.lengthInBytes > 5 * 1024 * 1024) {
        if (!mounted) return;
        setState(() => _isPickingKtp = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ukuran file foto KTP maksimal 5MB. Silakan pilih foto lain.'),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }

      if (!mounted) return;
      setState(() {
        _ktpImageBytes = bytes;
        _ktpFileName = result.fileName;
        _ktpBase64DataUri = result.dataUri;
        _isPickingKtp = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('📸 Foto e-KTP berhasil dipilih dan siap diunggah!'),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isPickingKtp = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat gambar KTP: $e'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _showKtpPickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE5E7EB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Unggah Foto e-KTP Asli',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.dark),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pilih sumber gambar e-KTP yang jelas agar mempercepat verifikasi oleh Sekretaris Koperasi.',
                  style: TextStyle(fontSize: 12, color: AppColors.mutedText),
                ),
                const SizedBox(height: 18),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
                  ),
                  title: const Text(
                    'Pilih dari Galeri / File HP',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.dark),
                  ),
                  subtitle: const Text(
                    'Buka galeri foto smartphone atau file manager',
                    style: TextStyle(fontSize: 11, color: AppColors.mutedText),
                  ),
                  onTap: () {
                    // Panggil picker langsung pada gesture tap agar tidak diblokir browser mobile
                    _pickKtpImage(ImageSource.gallery);
                    Navigator.pop(ctx);
                  },
                ),
                const SizedBox(height: 10),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
                  ),
                  title: const Text(
                    'Ambil Foto dengan Kamera',
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.dark),
                  ),
                  subtitle: const Text(
                    'Buka kamera langsung untuk memotret fisik e-KTP',
                    style: TextStyle(fontSize: 11, color: AppColors.mutedText),
                  ),
                  onTap: () {
                    // Panggil picker kamera langsung pada gesture tap
                    _pickKtpImage(ImageSource.camera);
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showKtpPreviewDialog() {
    if (_ktpImageBytes == null) return;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Pratinjau Foto e-KTP',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.dark),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.memory(
                  _ktpImageBytes!,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _ktpFileName ?? 'foto_ktp.jpg',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11.5, color: AppColors.mutedText, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleProceedToCaptcha() {
    if (!_agreeTerms) {
      setState(() => _errorMessage = 'Harap setujui ketentuan keanggotaan koperasi terlebih dahulu.');
      return;
    }
    setState(() {
      _errorMessage = null;
      _currentStep = 4;
    });
  }

  void _handleSubmitRegistration() async {
    if (!_agreeTerms) {
      setState(() => _errorMessage = 'Harap setujui ketentuan keanggotaan koperasi terlebih dahulu.');
      return;
    }

    if (!_captchaController.isVerified && !_captchaController.verify()) {
      setState(() {
        _errorMessage =
            _captchaController.errorMessage ?? 'Selesaikan verifikasi CAPTCHA terlebih dahulu sebelum mengirim berkas.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final birthDateStr = _selectedBirthDate != null
        ? DateFormat('yyyy-MM-dd').format(_selectedBirthDate!)
        : '1995-01-01';

    final res = await widget.appState.registerNewMember(
      fullName: _fullNameController.text.trim(),
      nik: _nikController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      address: _addressController.text.trim(),
      occupation: _selectedOccupation,
      birthDate: birthDateStr,
      birthPlace: _birthPlaceController.text.trim(),
      gender: _selectedGender,
      password: _passwordController.text,
      username: _usernameController.text.trim().isNotEmpty
          ? _usernameController.text.trim()
          : null,
      ktpImage: _ktpBase64DataUri,
    );

    if (!mounted) return;

    if (res['success'] == true) {
      final nikTrimmed = _nikController.text.trim();
      final nikSuffix = nikTrimmed.length >= 16 ? nikTrimmed.substring(12) : nikTrimmed;
      setState(() {
        _isLoading = false;
        _registrationResult = res['data'] is Map<String, dynamic>
            ? res['data']
            : {
                'memberNumber': 'CALON-${DateTime.now().year}-$nikSuffix',
                'fullName': _fullNameController.text.trim(),
                'email': _emailController.text.trim(),
              };
        _currentStep = 5;
      });
      if (widget.onRegisterSuccessWithEmail != null) {
        widget.onRegisterSuccessWithEmail!(_emailController.text.trim());
      }
    } else {
      setState(() {
        _isLoading = false;
        _errorMessage = res['message'] ?? 'Pendaftaran gagal diproses server.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          _currentStep == 5 ? 'Pendaftaran Selesai' : 'Daftar Anggota Baru',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.dark),
        ),
        leading: _currentStep == 5
            ? null
            : IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: AppColors.dark),
                onPressed: () {
                  if (_currentStep > 1) {
                    setState(() {
                      _currentStep--;
                      _errorMessage = null;
                    });
                  } else {
                    Navigator.pop(context);
                  }
                },
              ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Logo Header Kecil (Sesuai Mockup Medisafe Sign-Up)
              if (_currentStep < 5) ...[
                Center(
                  child: Container(
                    width: 54,
                    height: 54,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
                    ),
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.diversity_3_rounded,
                        size: 30,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Migrant Care Indramayu',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.dark),
                ),
                const SizedBox(height: 16),
                _buildProgressIndicator(),
                const SizedBox(height: 22),
              ],

              // Notifikasi Error
              if (_errorMessage != null) ...[
                Container(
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
                const SizedBox(height: 18),
              ],

              // Konten Sesuai Step
              if (_currentStep == 1) _buildStep1Account(),
              if (_currentStep == 2) _buildStep2KtpBiodata(),
              if (_currentStep == 3) _buildStep3Confirmation(),
              if (_currentStep == 4) _buildStep4CaptchaVerification(),
              if (_currentStep == 5) _buildStep5Success(),
            ],
          ),
        ),
      ),
    );
  }

  // --- Step Indicator Bulat Minimalis (Responsive with FittedBox) ---
  Widget _buildProgressIndicator() {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildStepPill(1, 'Akun'),
          _buildDividerLine(_currentStep >= 2),
          _buildStepPill(2, 'KTP & Profil'),
          _buildDividerLine(_currentStep >= 3),
          _buildStepPill(3, 'Konfirmasi'),
          _buildDividerLine(_currentStep >= 4),
          _buildStepPill(4, 'CAPTCHA'),
        ],
      ),
    );
  }

  Widget _buildStepPill(int step, String label) {
    final isDone = _currentStep > step;
    final isCurrent = _currentStep == step;

    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDone || isCurrent ? AppColors.primary : const Color(0xFFE5E7EB),
          ),
          alignment: Alignment.center,
          child: isDone
              ? const Icon(Icons.check, size: 14, color: Colors.white)
              : Text(
                  '$step',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isCurrent ? Colors.white : AppColors.mutedText,
                  ),
                ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w500,
            color: isCurrent ? AppColors.dark : AppColors.mutedText,
          ),
        ),
      ],
    );
  }

  Widget _buildDividerLine(bool active) {
    return Container(
      width: 24,
      height: 2,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: active ? AppColors.primary : const Color(0xFFE5E7EB),
    );
  }

  // --- STEP 1: Akun Digital (Sesuai Website) ---
  Widget _buildStep1Account() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Buat Akun Anggota Koperasi',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.dark),
        ),
        const SizedBox(height: 4),
        const Text(
          'Gunakan email dan kata sandi yang valid untuk masuk ke akun koperasi di smartphone Anda.',
          style: TextStyle(fontSize: 12, color: AppColors.mutedText, height: 1.4),
        ),
        const SizedBox(height: 20),

        // Username (Opsional)
        _buildInputLabel('Username (Opsional)'),
        _buildPillTextField(
          controller: _usernameController,
          hintText: 'contoh: siti_aminah',
          prefixIcon: Icons.alternate_email_rounded,
        ),
        const SizedBox(height: 16),

        // Email Aktif
        _buildInputLabel('Alamat Email Aktif *'),
        _buildPillTextField(
          controller: _emailController,
          hintText: 'contoh: siti.aminah@gmail.com',
          prefixIcon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 16),

        // Kata Sandi
        _buildInputLabel('Kata Sandi (Minimal 6 Karakter) *'),
        _buildPillTextField(
          controller: _passwordController,
          hintText: 'Buat kata sandi aman',
          prefixIcon: Icons.lock_outline_rounded,
          obscureText: _obscurePassword,
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              size: 20,
              color: AppColors.lightText,
            ),
            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
        const SizedBox(height: 16),

        // Konfirmasi Kata Sandi
        _buildInputLabel('Konfirmasi Kata Sandi *'),
        _buildPillTextField(
          controller: _confirmPasswordController,
          hintText: 'Ulangi kata sandi di atas',
          prefixIcon: Icons.lock_reset_rounded,
          obscureText: _obscureConfirmPassword,
          suffixIcon: IconButton(
            icon: Icon(
              _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              size: 20,
              color: AppColors.lightText,
            ),
            onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
          ),
        ),
        const SizedBox(height: 28),

        // Tombol Lanjut (Capsule Pill)
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: () {
              if (_validateStep1()) {
                setState(() => _currentStep = 2);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Flexible(
                  child: Text(
                    'Lanjut ke Data KTP & Profil',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                ),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward_rounded, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- STEP 2: Identitas KTP & Profil (Sesuai Website RegisterPage) ---
  Widget _buildStep2KtpBiodata() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Identitas Resmi Sesuai KTP',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.dark),
        ),
        const SizedBox(height: 4),
        const Text(
          'Lengkapi data identitas fisik untuk pencocokan berkas oleh Sekretariat Koperasi di kantor.',
          style: TextStyle(fontSize: 12, color: AppColors.mutedText, height: 1.4),
        ),
        const SizedBox(height: 20),

        // Nama Lengkap
        _buildInputLabel('Nama Lengkap (Sesuai KTP) *'),
        _buildPillTextField(
          controller: _fullNameController,
          hintText: 'contoh: Siti Aminah',
          prefixIcon: Icons.person_outline_rounded,
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: 16),

        // NIK (16 Digit)
        _buildInputLabel('Nomor Induk Kependudukan (NIK 16 Digit) *'),
        _buildPillTextField(
          controller: _nikController,
          hintText: '16 digit angka NIK di KTP',
          prefixIcon: Icons.badge_outlined,
          keyboardType: TextInputType.number,
          maxLength: 16,
        ),
        const SizedBox(height: 16),

        // No HP / WhatsApp
        _buildInputLabel('Nomor WhatsApp / HP Aktif *'),
        _buildPillTextField(
          controller: _phoneController,
          hintText: 'contoh: 081234567890',
          prefixIcon: Icons.phone_iphone_rounded,
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 16),

        // Tempat Lahir & Tanggal Lahir (Dua Kolom seperti di Mockup Medisafe!)
        Row(
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInputLabel('Tempat Lahir *'),
                  _buildPillTextField(
                    controller: _birthPlaceController,
                    hintText: 'Kab/Kota',
                    prefixIcon: Icons.location_city_rounded,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInputLabel('Tanggal Lahir *'),
                  InkWell(
                    onTap: _pickBirthDate,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _selectedBirthDate != null
                                  ? DateFormat('dd/MM/yyyy').format(_selectedBirthDate!)
                                  : 'Pilih Tanggal',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Jenis Kelamin (Pills Pilihan seperti Mockup Role Medisafe)
        _buildInputLabel('Jenis Kelamin *'),
        Row(
          children: [
            _buildGenderPill('Laki-laki', Icons.male_rounded),
            const SizedBox(width: 12),
            _buildGenderPill('Perempuan', Icons.female_rounded),
          ],
        ),
        const SizedBox(height: 16),

        // Kategori / Pekerjaan
        _buildInputLabel('Kategori Anggota / Pekerjaan *'),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              value: _selectedOccupation,
              items: _occupations.map((item) {
                return DropdownMenuItem<String>(
                  value: item,
                  child: Text(
                    item,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.dark),
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedOccupation = val);
              },
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Alamat Domisili
        _buildInputLabel('Alamat Lengkap Domisili Sesuai KTP *'),
        TextField(
          controller: _addressController,
          maxLines: 2,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            prefixIcon: const Padding(
              padding: EdgeInsets.only(bottom: 24),
              child: Icon(Icons.home_outlined, size: 20, color: AppColors.mutedText),
            ),
            hintText: 'Nama Jalan, Blok, RT/RW, Desa, Kecamatan',
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Upload Foto KTP Asli (dengan Preview Gambar & Pilihan Kamera/Galeri)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: _buildInputLabel('Upload Foto e-KTP (Opsional / Mempercepat Verifikasi)'),
            ),
            if (_isKtpAttached)
              Container(
                margin: const EdgeInsets.only(bottom: 6, left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: const Text(
                  '✓ Terunggah',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary),
                ),
              ),
          ],
        ),
        if (!_isKtpAttached)
          InkWell(
            onTap: _isPickingKtp ? null : _showKtpPickerSheet,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFFD1D5DB),
                  width: 1.5,
                ),
              ),
              child: _isPickingKtp
                  ? Column(
                      children: const [
                        SizedBox(
                          width: 32,
                          height: 32,
                          child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.primary),
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Membuka & membaca file KTP...',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.primaryLight,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.cloud_upload_outlined,
                            color: AppColors.primary,
                            size: 24,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Klik untuk Unggah Foto e-KTP',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.dark,
                          ),
                        ),
                        const SizedBox(height: 3),
                        const Text(
                          'Pilih dari Galeri HP atau Kamera (Format JPG/PNG, maks 5MB)',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 10.5, color: AppColors.mutedText),
                        ),
                      ],
                    ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primary, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _showKtpPreviewDialog,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      _ktpImageBytes!,
                      width: 72,
                      height: 52,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: _showKtpPreviewDialog,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _ktpFileName ?? 'Foto e-KTP Terlampir',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.dark,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${(_ktpImageBytes!.lengthInBytes / 1024).toStringAsFixed(0)} KB • Ketuk untuk perbesar',
                          style: const TextStyle(fontSize: 10.5, color: AppColors.primary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Ganti Foto KTP',
                  icon: const Icon(Icons.sync_rounded, color: AppColors.primary, size: 20),
                  onPressed: _showKtpPickerSheet,
                ),
                IconButton(
                  tooltip: 'Hapus Foto KTP',
                  icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 20),
                  onPressed: () {
                    setState(() {
                      _ktpImageBytes = null;
                      _ktpFileName = null;
                      _ktpBase64DataUri = null;
                    });
                  },
                ),
              ],
            ),
          ),
        const SizedBox(height: 28),

        // Tombol Aksi
        Row(
          children: [
            Expanded(
              flex: 4,
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: () => setState(() => _currentStep = 1),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.dark,
                    side: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  ),
                  child: const Text('Kembali', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 6,
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: () {
                    if (_validateStep2()) {
                      setState(() => _currentStep = 3);
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Flexible(
                        child: Text(
                          'Tinjau Berkas',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                        ),
                      ),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward_rounded, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- STEP 3: Konfirmasi Ringkasan & AD/ART ---
  Widget _buildStep3Confirmation() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Konfirmasi & Ketentuan',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.dark),
        ),
        const SizedBox(height: 4),
        const Text(
          'Periksa kembali data pendaftaran Anda sebelum dikirimkan ke database koperasi.',
          style: TextStyle(fontSize: 12, color: AppColors.mutedText, height: 1.4),
        ),
        const SizedBox(height: 18),

        // Card Ringkasan Data
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'RINGKASAN BERKAS REGISTRASI',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                  letterSpacing: 0.5,
                ),
              ),
              const Divider(height: 20, color: Color(0xFFE5E7EB)),
              _buildSummaryRow('Nama Lengkap', _fullNameController.text.trim()),
              _buildSummaryRow('NIK', _nikController.text.trim()),
              _buildSummaryRow('Email', _emailController.text.trim()),
              _buildSummaryRow('No. HP / WA', _phoneController.text.trim()),
              _buildSummaryRow('Jenis Kelamin', _selectedGender),
              _buildSummaryRow('Kategori', _selectedOccupation),
              _buildSummaryRow(
                'TTL',
                '${_birthPlaceController.text.trim()}, ${_selectedBirthDate != null ? DateFormat('dd MMM yyyy').format(_selectedBirthDate!) : '-'}',
              ),
              _buildSummaryRow('Domisili', _addressController.text.trim()),
              _buildSummaryRow('Foto KTP', _isKtpAttached ? (_ktpFileName ?? 'Terlampir') : 'Bawa Fisik ke Kantor'),
              if (_isKtpAttached && _ktpImageBytes != null) ...[
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: _showKtpPreviewDialog,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      _ktpImageBytes!,
                      height: 110,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Ketentuan Simpanan Pokok (Sesuai Ketentuan Website)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF3C7),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.shield_outlined, color: Color(0xFF92400E), size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ketentuan Setoran Simpanan Pokok Anggota',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Sesuai regulasi AD/ART Koperasi Konsumen Desa Peduli Buruh Migran Indramayu:\n'
                '• Calon anggota menyetorkan Simpanan Pokok sebesar Rp 1.000.000 (disetor 1 kali seumur hidup).\n'
                '• Kemudahan Setoran: Anggota dapat menyetor minimal Rp 500.000 terlebih dahulu di kasir bendahara kantor koperasi saat verifikasi berkas untuk langsung membuka hak fasilitas pinjaman modal dan aktivasi keanggotaan aktif.\n'
                '• Pembayaran dapat dilakukan tunai di kasir Bendahara kantor atau transfer rekening resmi koperasi.',
                style: TextStyle(fontSize: 11, color: Color(0xFF78350F), height: 1.45),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Checkbox Persetujuan
        CheckboxListTile(
          value: _agreeTerms,
          activeColor: AppColors.primary,
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Saya menyatakan bahwa data yang diisi adalah benar dan bersedia mematuhi AD/ART serta ketentuan Koperasi.',
            style: TextStyle(fontSize: 11, color: AppColors.dark, height: 1.3),
          ),
          controlAffinity: ListTileControlAffinity.leading,
          onChanged: (val) => setState(() => _agreeTerms = val ?? false),
        ),
        const SizedBox(height: 22),

        // Tombol Submit
        Row(
          children: [
            Expanded(
              flex: 4,
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: _isLoading ? null : () => setState(() => _currentStep = 2),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.dark,
                    side: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  ),
                  child: const Text('Ubah Data', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 6,
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleProceedToCaptcha,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: const [
                        Flexible(
                          child: Text(
                            'Tahap Verifikasi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                        SizedBox(width: 6),
                        Icon(Icons.shield_outlined, size: 18),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- STEP 4: Tahap Verifikasi Keamanan (CAPTCHA) ---
  Widget _buildStep4CaptchaVerification() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Tahap Verifikasi Keamanan',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.dark),
        ),
        const SizedBox(height: 4),
        const Text(
          'Selesaikan verifikasi CAPTCHA di bawah ini untuk memastikan pendaftaran dilakukan secara sah oleh manusia sebelum dikirim ke koperasi.',
          style: TextStyle(fontSize: 12, color: AppColors.mutedText, height: 1.45),
        ),
        const SizedBox(height: 18),

        // Info Ringkas Status Berkas Siap Kirim
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.primaryBorder),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.assignment_turned_in_rounded, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _fullNameController.text.trim().isEmpty
                          ? 'Calon Anggota Koperasi'
                          : _fullNameController.text.trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.dark),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'NIK: ${_nikController.text.trim()} • Data & Persetujuan Siap',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11, color: AppColors.mutedText, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Widget Utama Verifikasi CAPTCHA
        CaptchaVerificationCard(
          controller: _captchaController,
          title: 'Verifikasi Bukan Robot (CAPTCHA)',
          onVerified: () {
            if (_errorMessage != null && _errorMessage!.contains('CAPTCHA')) {
              setState(() => _errorMessage = null);
            }
          },
        ),
        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: const [
              Icon(Icons.info_outline_rounded, size: 17, color: AppColors.mutedText),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Anda dapat mengganti kode visual ke soal hitungan jika karakter kurang terbaca.',
                  style: TextStyle(fontSize: 11, color: AppColors.mutedText, height: 1.35),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),

        Row(
          children: [
            Expanded(
              flex: 4,
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: _isLoading
                      ? null
                      : () => setState(() {
                            _currentStep = 3;
                            _errorMessage = null;
                          }),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.dark,
                    side: const BorderSide(color: Color(0xFFE5E7EB), width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  ),
                  child: const Text('Kembali', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 6,
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  key: const Key('register_submit_after_captcha_button'),
                  onPressed: _isLoading ? null : _handleSubmitRegistration,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: const [
                              Flexible(
                                child: Text(
                                  'Kirim Berkas',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                                ),
                              ),
                              SizedBox(width: 6),
                              Icon(Icons.check_circle_outline_rounded, size: 18),
                            ],
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // --- STEP 5: Sukses Pendaftaran ---
  Widget _buildStep5Success() {
    final memberNumber = _registrationResult?['memberNumber'] ?? 'CALON-2026-REG';
    final fullName = _registrationResult?['fullName'] ?? _fullNameController.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryBorder, width: 2),
            ),
            child: const Icon(Icons.check_rounded, color: AppColors.primary, size: 44),
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'Pendaftaran Calon Anggota Berhasil!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppColors.dark),
        ),
        const SizedBox(height: 8),
        Text(
          'Selamat bergabung, $fullName. Berkas registrasi Anda telah tersimpan di sistem basis data koperasi.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: AppColors.mutedText, height: 1.4),
        ),
        const SizedBox(height: 24),

        // Kartu Nomor Registrasi
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE5E7EB), width: 1.5),
          ),
          child: Column(
            children: [
              const Text(
                'NOMOR PENDAFTARAN ANGGOTA',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              SelectableText(
                memberNumber,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppColors.dark,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: const Text(
                  'STATUS: MENUNGGU VERIFIKASI BERKAS',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFF92400E)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Panduan Selanjutnya
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Langkah Selanjutnya di Kantor Koperasi:',
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.dark),
              ),
              const SizedBox(height: 10),
              _buildStepGuideItem('1', 'Kunjungi Kantor Sekretariat Koperasi di Desa Karanganyar, Pasekan, Indramayu.'),
              _buildStepGuideItem('2', 'Tunjukkan KTP fisik asli kepada Sekretaris untuk diverifikasi kesesuaiannya.'),
              _buildStepGuideItem('3', 'Setor Simpanan Pokok (Rp 1.000.000 atau minimal Rp 500.000) ke kasir Bendahara untuk aktivasi hak fasilitas pinjaman dan Buku Anggota resmi.'),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // Tombol Kembali ke Halaman Masuk
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
            ),
            child: const Text('Masuk ke Halaman Login', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
          ),
        ),
      ],
    );
  }

  // --- Helper Widgets ---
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

  Widget _buildPillTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData prefixIcon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
    int? maxLength,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      maxLength: maxLength,
      textCapitalization: textCapitalization,
      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        counterText: '',
        prefixIcon: Icon(prefixIcon, size: 20, color: AppColors.mutedText),
        hintText: hintText,
        suffixIcon: suffixIcon,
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
    );
  }

  Widget _buildGenderPill(String gender, IconData icon) {
    final isSelected = _selectedGender == gender;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedGender = gender),
        borderRadius: BorderRadius.circular(24),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primaryLight : const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected ? AppColors.primary : const Color(0xFFE5E7EB),
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: isSelected ? AppColors.primary : AppColors.mutedText),
              const SizedBox(width: 6),
              Text(
                gender,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? AppColors.primary : AppColors.dark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(fontSize: 11, color: AppColors.mutedText, fontWeight: FontWeight.w500)),
          ),
          const Text(': ', style: TextStyle(fontSize: 11, color: AppColors.mutedText)),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.dark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepGuideItem(String num, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 9,
            backgroundColor: AppColors.primaryLight,
            child: Text(
              num,
              style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: AppColors.primary),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 11, color: AppColors.dark, height: 1.35)),
          ),
        ],
      ),
    );
  }
}
