// Layar pendaftaran akun baru dengan validasi form, kebijakan privasi, dan maskot menyapa.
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

// Widget halaman registrasi akun baru.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  // Membuat state untuk RegisterScreen.
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

// State pengelola input pendaftaran, validasi kata sandi, dan animasi maskot.
class _RegisterScreenState extends State<RegisterScreen> {
  // Kunci validasi form pendaftaran.
  final _formKey = GlobalKey<FormState>();
  // Controller input nama panggilan pengguna.
  final _nameCtrl = TextEditingController();
  // Controller input alamat email.
  final _emailCtrl = TextEditingController();
  // Controller input kata sandi baru.
  final _passwordCtrl = TextEditingController();
  // Controller input konfirmasi kata sandi.
  final _confirmCtrl = TextEditingController();

  // FocusNode untuk kolom kata sandi.
  final _passwordFocus = FocusNode();
  // FocusNode untuk kolom konfirmasi kata sandi.
  final _confirmFocus = FocusNode();

  // Status visibilitas teks kata sandi dan konfirmasinya.
  bool _obscurePassword = true;
  // Status loading saat proses pembuatan akun berlangsung.
  bool _isLoading = false;

  // Mendaftarkan listener fokus pada kolom kata sandi dan konfirmasi.
  @override
  void initState() {
    super.initState();
    _passwordFocus.addListener(_onFocusChange);
    _confirmFocus.addListener(_onFocusChange);
  }

  // Memicu pembaruan UI saat fokus kolom kata sandi berubah.
  void _onFocusChange() {
    if (mounted) setState(() {});
  }

  // Melepaskan seluruh listener, FocusNode, dan TextEditingController.
  @override
  void dispose() {
    _passwordFocus.removeListener(_onFocusChange);
    _confirmFocus.removeListener(_onFocusChange);
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // Menentukan apakah maskot menutup mata saat mengetik kata sandi tersembunyi.
  bool get _shouldCoverEyes =>
      (_passwordFocus.hasFocus || _confirmFocus.hasFocus) && _obscurePassword;

  // Menghasilkan teks sapaan dinamis pada gelembung ucapan maskot sesuai nama panggilan.
  String get _speechText {
    final name = _nameCtrl.text.trim();
    return name.isEmpty ? 'Halo!' : 'Hai, $name!';
  }

  // Memvalidasi data pendaftaran, membuat akun di AuthProvider, lalu masuk ke beranda.
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      name: _nameCtrl.text,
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.error ?? 'Registrasi gagal. Coba lagi.'),
          backgroundColor: const Color(0xFFB82828),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
    }
  }

  // Membangun tampilan halaman registrasi dengan top bar, maskot, form, dan tautan login.
  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      backgroundColor: isDark ? AppTheme.bgColor(context) : Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              // Grup autofill dan formulir pendaftaran akun
              child: AutofillGroup(
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top Bar: Back + Buat Akun Baru + Theme Toggle
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          DuoIconButton(
                            tooltip: 'Kembali ke Login',
                            onTap: () => Navigator.of(context).pop(),
                            icon: Icon(
                              Icons.chevron_left_rounded,
                              size: 24,
                              color: AppTheme.subtextColor(context),
                            ),
                          ),
                          Text(
                            'BUAT AKUN BARU',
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
                      const Gap(8),

                      // Wordmark & Subjudul
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: TextStyle(
                            fontFamily: AppTheme.displayFontFamily,
                            fontSize: 32,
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
                      const Gap(2),
                      Text(
                        'Create your Tuntasin account :)',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textColor(context),
                        ),
                      ),
                      const Gap(8),

                      // Maskot Kucing dengan Gelembung Ucapan
                      Center(
                        child: CatMascot(
                          size: 158,
                          coverEyes: _shouldCoverEyes,
                          speechText: _speechText,
                        ),
                      ),
                      const Gap(12),

                      // Nama Panggilan
                      DuoCapsuleField(
                        controller: _nameCtrl,
                        icon: Icons.person_rounded,
                        hintText: 'Nama Panggilan',
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.name],
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) {
                            return 'Nama wajib diisi';
                          }
                          if (v.trim().length < 2) {
                            return 'Nama terlalu pendek';
                          }
                          return null;
                        },
                      ),
                      const Gap(12),

                      // Email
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
                      const Gap(12),

                      // Password
                      DuoCapsuleField(
                        controller: _passwordCtrl,
                        focusNode: _passwordFocus,
                        icon: Icons.vpn_key_rounded,
                        hintText: 'Buat Password',
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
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
                      const Gap(12),

                      // Konfirmasi Password
                      DuoCapsuleField(
                        controller: _confirmCtrl,
                        focusNode: _confirmFocus,
                        icon: Icons.verified_user_rounded,
                        hintText: 'Ulangi Password',
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _isLoading ? null : _submit(),
                        validator: (v) {
                          if (v == null || v.isEmpty) {
                            return 'Konfirmasi password wajib diisi';
                          }
                          if (v != _passwordCtrl.text) {
                            return 'Password tidak cocok';
                          }
                          return null;
                        },
                      ),
                      const Gap(16),

                      // Tombol Utama: CREATE ACCOUNT
                      DuoButton(
                        label: 'CREATE ACCOUNT',
                        isLoading: _isLoading,
                        onPressed: _submit,
                      ),
                      const Gap(10),

                      // Link Kebijakan Privasi & Kembali ke Login
                      TextButton(
                        onPressed: () => showPrivacyPolicyDialog(context),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(44, 34),
                          foregroundColor: AppTheme.subtextColor(context),
                        ),
                        child: Text(
                          'Dengan mendaftar, Anda menyetujui Kebijakan Privasi',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                      // Tautan kembali ke halaman login bagi pengguna yang sudah memiliki akun
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Sudah punya akun?',
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              color: AppTheme.subtextColor(context),
                            ),
                          ),
                          TextButton(
                            onPressed: _isLoading
                                ? null
                                : () => Navigator.of(context).pop(),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(44, 36),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 6),
                              foregroundColor: AppTheme.accentTextColor(context),
                            ),
                            child: Text(
                              'Login di sini',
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
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
