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

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _passwordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _passwordFocus.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _passwordFocus.removeListener(_onFocusChange);
    _passwordFocus.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  bool get _shouldCoverEyes => _passwordFocus.hasFocus && _obscurePassword;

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
