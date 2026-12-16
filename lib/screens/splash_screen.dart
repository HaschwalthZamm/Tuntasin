import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/cat_mascot.dart';
import '../widgets/duo_widgets.dart';
import 'login_screen.dart';
import 'main_nav_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _checkingSession = true;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final auth = context.read<AuthProvider>();
    final taskProvider = context.read<TaskProvider>();

    await auth.init();
    if (!mounted) return;

    if (auth.isLoggedIn && auth.firebaseUser != null) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      taskProvider.setOwner(auth.firebaseUser!.uid);
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainNavScreen()),
      );
      return;
    }

    setState(() => _checkingSession = false);
  }

  void _goToLogin() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final bgColor = isDark ? AppTheme.sectionColor(context) : AppTheme.mintSage;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Stack(
              children: [
                Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Header Brand
                    Padding(
                      padding: const EdgeInsets.fromLTRB(32, 56, 32, 0),
                      child: Column(
                        children: [
                          RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              style: TextStyle(
                                fontFamily: AppTheme.displayFontFamily,
                                fontSize: 48,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? AppTheme.textColor(context)
                                    : Colors.white,
                                letterSpacing: -0.5,
                              ),
                              children: [
                                const TextSpan(text: 'Tuntasin'),
                                TextSpan(
                                  text: '.',
                                  style: TextStyle(
                                    color: isDark
                                        ? AppTheme.accentTextColor(context)
                                        : AppTheme.mintSagePale,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Gap(10),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 250),
                            child: Text(
                              'Bangun kebiasaan baik & selesaikan tugas harianmu dengan seru',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.inter(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                height: 1.5,
                                color: isDark
                                    ? AppTheme.subtextColor(context)
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Maskot Kucing Mengintip + CTA di Bawah
                    Expanded(
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          const Positioned(
                            bottom: 0,
                            child: CatMascot(
                              size: 320,
                              bobbing: true,
                              isSplashStyle: true,
                            ),
                          ),
                          Positioned(
                            left: 28,
                            right: 28,
                            bottom: 28,
                            child: _checkingSession
                                ? const Center(
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                    ),
                                  )
                                : DuoButton(
                                    label: "LET'S GET STARTED",
                                    borderRadius: 16,
                                    onPressed: _goToLogin,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Toggle Light/Dark Mode di kanan atas
                const Positioned(
                  top: 12,
                  right: 16,
                  child: DuoThemeToggle(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
