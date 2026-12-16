// Layar masuk akun pengguna dengan form email, kata sandi, reset password, dan animasi maskot.
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/cat_mascot.dart';
import '../widgets/duo_widgets.dart';
import 'main_nav_screen.dart';
import 'register_screen.dart';
import 'splash_screen.dart';

// Widget halaman login pengguna.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  // Membuat state untuk LoginScreen.
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

// State pengelola validasi form, autentikasi login, dan interaksi maskot.
class _LoginScreenState extends State<LoginScreen> {
  // Kunci validasi form login.
  final _formKey = GlobalKey<FormState>();
  // Controller input alamat email.
  final _emailCtrl = TextEditingController();
  // Controller input kata sandi.
  final _passwordCtrl = TextEditingController();
  // FocusNode untuk mendeteksi fokus pada kolom kata sandi.
  final _passwordFocus = FocusNode();

  // Status visibilitas teks kata sandi (tersembunyi atau terlihat).
  bool _obscurePassword = true;
  // Status loading saat proses login berjalan.
  bool _isLoading = false;

  // Mendaftarkan listener fokus kata sandi saat layar diinisialisasi.
  @override
  void initState() {
    super.initState();
    _passwordFocus.addListener(_onFocusChange);
  }

  // Memperbarui UI ketika fokus input kata sandi berubah agar maskot bereaksi.
  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  // Membersihkan listener, FocusNode, dan TextEditingController saat layar ditutup.
  @override
  void dispose() {
    _passwordFocus.removeListener(_onFocusChange);
    _passwordFocus.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // Menentukan apakah maskot perlu menutup mata saat kata sandi diketik tersembunyi.
  bool get _shouldCoverEyes => _passwordFocus.hasFocus && _obscurePassword;

  // Menampilkan pesan notifikasi SnackBar untuk info sukses atau error.
  void _showToast(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? const Color(0xFFB82828) : AppTheme.mintSageDark,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  // Memvalidasi form lalu memproses login pengguna ke AuthProvider dan masuk ke beranda.
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final auth = context.read<AuthProvider>();
    final ok = await auth.login(
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (ok && auth.firebaseUser != null) {
      context.read<TaskProvider>().setOwner(auth.firebaseUser!.uid);
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainNavScreen()),
        (_) => false,
      );
    } else {
      _showToast(auth.error ?? 'Gagal masuk. Coba lagi.', isError: true);
    }
  }

  // Mengirim tautan reset kata sandi ke email yang diinput pengguna.
  Future<void> _handleForgotPassword() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showToast('Masukkan email yang valid dulu untuk reset password.');
      return;
    }
    final auth = context.read<AuthProvider>();
    final ok = await auth.sendPasswordReset(email);
    if (!mounted) return;
    if (ok) {
      _showToast('Link reset password dikirim ke $email');
    } else {
      _showToast(
        auth.error ?? 'Gagal mengirim link reset password.',
        isError: true,
      );
    }
  }

  // Membangun tampilan halaman login beserta form, maskot interaktif, dan tautan bantuan.
  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      backgroundColor: isDark ? AppTheme.bgColor(context) : Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              // Grup autofill dan formulir input kredensial login
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top Bar: Back + Member Area + Theme Toggle
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          DuoIconButton(
                            tooltip: 'Kembali',
                            onTap: () {
                              if (Navigator.of(context).canPop()) {
                                Navigator.of(context).pop();
                              } else {
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => const SplashScreen(),
                                  ),
                                );
                              }
                            },
                            icon: Icon(
                              Icons.chevron_left_rounded,
                              size: 24,
                              color: AppTheme.subtextColor(context),
                            ),
                          ),
                          Text(
                            'MEMBER AREA',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                              color: AppTheme.subtextColor(context),
                            ),
                          ),
                          const DuoThemeToggle(),
                        ],
                      ),
                      const Gap(12),

                      // Wordmark & Subjudul
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: TextStyle(
                            fontFamily: AppTheme.displayFontFamily,
                            fontSize: 36,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.accentTextColor(context),
                            letterSpacing: -0.5,
                          ),
                          children: [
                            const TextSpan(text: 'Tuntasin'),
                            TextSpan(
                              text: '.',
                              style: TextStyle(color: AppTheme.textColor(context)),
                            ),
                          ],
                        ),
                      ),
                      const Gap(4),
                      Text(
                        'Log in to Tuntasin :)',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textColor(context),
                        ),
                      ),
                      const Gap(10),

                      // Maskot Kucing Interaktif
                      Center(
                        child: CatMascot(
                          size: 175,
                          coverEyes: _shouldCoverEyes,
                        ),
                      ),
                      const Gap(14),

                      // Email Capsule
                      DuoCapsuleField(
                        controller: _emailCtrl,
                        icon: Icons.email_rounded,
                        hintText: 'email@contoh.com',
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.email],
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Email wajib diisi';
                          }
                          if (!v.contains('@') || !v.contains('.')) {
                            return 'Format email tidak valid';
                          }
                          return null;
                        },
                      ),
                      const Gap(14),

                      // Password Capsule
                      DuoCapsuleField(
                        controller: _passwordCtrl,
                        focusNode: _passwordFocus,
                        icon: Icons.vpn_key_rounded,
                        hintText: '••••••••',
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.password],
                        onSubmitted: (_) => _isLoading ? null : _submit(),
                        trailing: TextButton(
                          onPressed: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 44),
                            foregroundColor: AppTheme.subtextColor(context),
                          ),
                          child: Text(
                            _obscurePassword ? 'LIHAT' : 'TUTUP',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Password wajib diisi';
                          }
                          if (v.length < 6) {
                            return 'Password minimal 6 karakter';
                          }
                          return null;
                        },
                      ),
                      const Gap(16),

                      // Tombol Utama: LOGIN WITH EMAIL
                      DuoButton(
                        label: 'LOGIN WITH EMAIL',
                        isLoading: _isLoading,
                        onPressed: _submit,
                      ),
                      const Gap(14),

                      // Link Bantuan
                      Column(
                        // Tautan lupa kata sandi
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Forgot Password?',
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  color: AppTheme.subtextColor(context),
                                ),
                              ),
                              TextButton(
                                onPressed: _handleForgotPassword,
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(44, 36),
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  foregroundColor: AppTheme.textColor(context),
                                ),
                                child: Text(
                                  'Click Here',
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          // Tautan navigasi ke halaman registrasi akun baru
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Belum punya akun?',
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  color: AppTheme.subtextColor(context),
                                ),
                              ),
                              TextButton(
                                onPressed: _isLoading
                                    ? null
                                    : () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const RegisterScreen(),
                                          ),
                                        );
                                      },
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(44, 36),
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 6),
                                  foregroundColor:
                                      AppTheme.accentTextColor(context),
                                ),
                                child: Text(
                                  'Daftar Sekarang',
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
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
      ),
    );
  }
}
