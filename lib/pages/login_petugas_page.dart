import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'petugas_dashboard_page.dart';

class LoginPetugasPage extends StatefulWidget {
  const LoginPetugasPage({super.key});

  @override
  State<LoginPetugasPage> createState() => _LoginPetugasPageState();
}

class _LoginPetugasPageState extends State<LoginPetugasPage> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authService = AuthService();

  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _obscurePassword = true;

  // Palet warna sesuai desain
  static const Color _navyDark = Color(0xFF072546);
  static const Color _accentYellow = Color(0xFFF3C614);
  static const Color _bgSurface = Color(0xFFF7F9FC);
  static const Color _borderColor = Color(0xFFDDE3EC);
  static const Color _textMuted = Color(0xFF6B7280);

  bool get _isBusy => _isLoading || _isGoogleLoading;

  Future<void> _submit() async {
    setState(() => _isLoading = true);

    final res = await _authService.loginPetugas(
      identifier: _identifierController.text.trim(),
      password: _passwordController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);
    _handleLoginResult(res);
  }

  Future<void> _submitGoogle() async {
    setState(() => _isGoogleLoading = true);

    final res = await _authService.loginWithGoogle();

    if (!mounted) return;
    setState(() => _isGoogleLoading = false);
    _handleLoginResult(res);
  }

  void _handleLoginResult(Map<String, dynamic> res) {
    if (res['success'] == true) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const PetugasDashboardPage()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message']?.toString() ?? 'Login gagal'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgSurface,
      body: Column(
        children: [
          // Aksen garis atas biru tua & kuning
          Row(
            children: [
              Expanded(
                flex: 7,
                child: Container(height: 5, color: _navyDark),
              ),
              Expanded(
                flex: 3,
                child: Container(height: 5, color: _accentYellow),
              ),
            ],
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Logo badge kotak biru tua
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: _navyDark,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: [
                              BoxShadow(
                                color: _navyDark.withOpacity(0.14),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.route_outlined,
                            color: _accentYellow,
                            size: 30,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Instansi & Judul Sistem
                        const Text(
                          'KEMENTERIAN PUPR',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: _navyDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Sistem Deteksi Jalan Rusak',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: _navyDark,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Akses Petugas Survei & Deteksi Lapangan',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: _textMuted,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Card Form Login
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _borderColor),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Header card
                              const Row(
                                children: [
                                  Icon(
                                    Icons.badge_outlined,
                                    size: 18,
                                    color: Color(0xFFB48A00),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Identitas Petugas Lapangan',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: _navyDark,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const Divider(
                                  height: 1, color: Color(0xFFEDF0F5)),
                              const SizedBox(height: 16),

                              // Label & Field Email or Username
                              const Text(
                                'Email atau Username',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1F2937),
                                ),
                              ),
                              const SizedBox(height: 7),
                              TextField(
                                controller: _identifierController,
                                enabled: !_isBusy,
                                keyboardType: TextInputType.emailAddress,
                                autocorrect: false,
                                textInputAction: TextInputAction.next,
                                decoration: InputDecoration(
                                  hintText: 'Masukkan email atau username',
                                  hintStyle: const TextStyle(
                                    fontSize: 13.5,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.badge_outlined,
                                    size: 20,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 13,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        const BorderSide(color: _borderColor),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: _navyDark,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),

                              // Label & Field Password
                              const Text(
                                'Password',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF1F2937),
                                ),
                              ),
                              const SizedBox(height: 7),
                              TextField(
                                controller: _passwordController,
                                enabled: !_isBusy,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) {
                                  if (!_isBusy) _submit();
                                },
                                decoration: InputDecoration(
                                  hintText: 'Masukkan kata sandi',
                                  hintStyle: const TextStyle(
                                    fontSize: 13.5,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                  prefixIcon: const Icon(
                                    Icons.lock_outline,
                                    size: 20,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_outlined
                                          : Icons.visibility_off_outlined,
                                      size: 20,
                                      color: const Color(0xFF9CA3AF),
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 13,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide:
                                        const BorderSide(color: _borderColor),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: const BorderSide(
                                      color: _navyDark,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Tombol Masuk Petugas
                              SizedBox(
                                height: 48,
                                child: ElevatedButton(
                                  onPressed: _isBusy ? null : _submit,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _navyDark,
                                    disabledBackgroundColor:
                                        _navyDark.withOpacity(0.7),
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'Masuk Petugas',
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            SizedBox(width: 8),
                                            Icon(Icons.login, size: 18),
                                          ],
                                        ),
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Pemisah SSO
                              const Row(
                                children: [
                                  Expanded(
                                    child: Divider(
                                        height: 1, color: Color(0xFFEDF0F5)),
                                  ),
                                  Padding(
                                    padding:
                                        EdgeInsets.symmetric(horizontal: 12),
                                    child: Text(
                                      'atau',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: _textMuted,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Divider(
                                        height: 1, color: Color(0xFFEDF0F5)),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 16),

                              // Tombol Login SSO Google
                              SizedBox(
                                height: 48,
                                child: OutlinedButton(
                                  onPressed: _isBusy ? null : _submitGoogle,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: _navyDark,
                                    side: const BorderSide(color: _borderColor),
                                    backgroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: _isGoogleLoading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            color: _navyDark,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.g_mobiledata,
                                              size: 26,
                                              color: Color(0xFFDB4437),
                                            ),
                                            SizedBox(width: 6),
                                            Text(
                                              'Masuk dengan Google (SSO)',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Keterangan enkripsi di bawah card
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.verified_user_outlined,
                              size: 14,
                              color: Color(0xFF9CA3AF),
                            ),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Koneksi Terenkripsi Balai Pelaksanaan Jalan',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF9CA3AF),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Footer versi aplikasi
          const Padding(
            padding: EdgeInsets.only(bottom: 14, left: 16, right: 16),
            child: Text(
              'Versi Aplikasi Lapangan 2.4 • Kementerian PUPR',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFF9CA3AF),
              ),
            ),
          ),
        ],
      ),
    );
  }
}