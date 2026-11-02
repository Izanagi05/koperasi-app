import 'package:flutter/material.dart';
import '../../providers/app_state.dart';
import '../../theme/app_theme.dart';

class PinLockScreen extends StatefulWidget {
  final AppState appState;

  const PinLockScreen({
    super.key,
    required this.appState,
  });

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  String _enteredPin = '';
  String? _errorMsg;

  void _onDigitTap(String digit) {
    if (_enteredPin.length >= 6) return;
    setState(() {
      _errorMsg = null;
      _enteredPin += digit;
    });

    if (_enteredPin.length == 6) {
      Future.delayed(const Duration(milliseconds: 120), () {
        if (!mounted) return;
        final ok = widget.appState.verifyAndUnlockPin(_enteredPin);
        if (!ok) {
          setState(() {
            _enteredPin = '';
            _errorMsg = 'PIN yang Anda masukkan salah. Silakan coba lagi.';
          });
        }
      });
    }
  }

  void _onBackspace() {
    if (_enteredPin.isEmpty) return;
    setState(() {
      _errorMsg = null;
      _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.appState.member;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0B2E24), Color(0xFF133F31), Color(0xFF1E5B44)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // 1. Header Profil & Judul PIN
              Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary, width: 2.5),
                    ),
                    child: CircleAvatar(
                      radius: 34,
                      backgroundColor: Colors.white24,
                      child: ClipOval(
                        child: member != null
                            ? Image.network(
                                member.avatarUrl,
                                width: 68,
                                height: 68,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.lock_person_rounded,
                                  size: 34,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.lock_person_rounded,
                                size: 34,
                                color: Colors.white,
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Sampurasun, ${member?.fullName ?? "Anggota"}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Masukkan 6 digit PIN Keamanan untuk membuka aplikasi',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 26),

                  // Indikator 6 Titik PIN
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(6, (idx) {
                      final isFilled = idx < _enteredPin.length;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        margin: const EdgeInsets.symmetric(horizontal: 8),
                        width: isFilled ? 16 : 14,
                        height: isFilled ? 16 : 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isFilled
                              ? AppColors.primary
                              : Colors.white.withValues(alpha: 0.22),
                          border: Border.all(
                            color: isFilled ? Colors.white : Colors.white54,
                            width: 1.5,
                          ),
                        ),
                      );
                    }),
                  ),

                  if (_errorMsg != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFBE123C),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        _errorMsg!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              // 2. Keypad Numerik 0-9
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: Column(
                  children: [
                    _buildKeyRow(['1', '2', '3']),
                    const SizedBox(height: 16),
                    _buildKeyRow(['4', '5', '6']),
                    const SizedBox(height: 16),
                    _buildKeyRow(['7', '8', '9']),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Tombol Kosong / Info Biometrik
                        SizedBox(
                          width: 68,
                          height: 68,
                          child: IconButton(
                            tooltip: 'Bantuan PIN',
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Masukkan 6 digit PIN yang telah Anda atur di menu Profil.'),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.shield_outlined,
                              color: Colors.white70,
                              size: 26,
                            ),
                          ),
                        ),
                        _buildNumberButton('0'),
                        SizedBox(
                          width: 68,
                          height: 68,
                          child: InkWell(
                            onTap: _onBackspace,
                            borderRadius: BorderRadius.circular(34),
                            child: const Center(
                              child: Icon(
                                Icons.backspace_outlined,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 3. Tombol Lupa PIN / Ganti Akun
              TextButton.icon(
                onPressed: () {
                  widget.appState.logout();
                },
                icon: const Icon(Icons.logout_rounded, size: 16, color: Colors.white70),
                label: const Text(
                  'Lupa PIN? Masuk ulang dengan Password',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Colors.white70,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white54,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildKeyRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits.map((d) => _buildNumberButton(d)).toList(),
    );
  }

  Widget _buildNumberButton(String digit) {
    return Material(
      color: Colors.white.withValues(alpha: 0.14),
      shape: const CircleBorder(),
      child: InkWell(
        onTap: () => _onDigitTap(digit),
        customBorder: const CircleBorder(),
        child: Container(
          width: 68,
          height: 68,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.25),
              width: 1.2,
            ),
          ),
          child: Text(
            digit,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

