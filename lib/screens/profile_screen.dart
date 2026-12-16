import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../providers/task_provider.dart';
import '../providers/theme_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/cat_avatar.dart';
import '../widgets/duo_widgets.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameCtrl = TextEditingController();
  bool _isSavingName = false;
  String _lastSyncedName = '';

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveName(AuthProvider auth) async {
    final trimmed = _nameCtrl.text.trim();
    if (trimmed.isEmpty || _isSavingName) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSavingName = true);
    final ok = await auth.updateUserName(trimmed);
    if (!mounted) return;
    setState(() => _isSavingName = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Nama panggilan diperbarui!'
              : (auth.error ?? 'Gagal memperbarui nama.'),
        ),
        backgroundColor: ok ? AppTheme.mintSageDark : AppTheme.priorityRed,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(ctx),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: AppTheme.borderColor(ctx), width: 2),
        ),
        title: Text(
          'Keluar Akun?',
          textAlign: TextAlign.center,
          style: AppTheme.headingStyle(ctx, fontSize: 20),
        ),
        content: Text(
          'Kamu perlu masuk kembali untuk mengakses daftar tugasmu.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.subtextColor(ctx), fontSize: 13),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: DuoButton(
                  label: 'Batal',
                  isPrimary: false,
                  borderRadius: 14,
                  onPressed: () => Navigator.of(ctx).pop(false),
                ),
              ),
              const Gap(10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.priorityRed,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: const Text(
                    'Keluar',
                    style: TextStyle(
                      fontFamily: AppTheme.displayFontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      context.read<TaskProvider>().clearTasks();
      await context.read<AuthProvider>().logout();
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
      }
    }
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final passwordCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final password = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(ctx),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: AppTheme.borderColor(ctx), width: 2),
        ),
        title: Text(
          'Hapus Akun Permanen?',
          textAlign: TextAlign.center,
          style: AppTheme.headingStyle(ctx, fontSize: 20),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Seluruh tugas dan profil Anda akan dihapus permanen. Masukkan password untuk konfirmasi.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.subtextColor(ctx),
                  fontSize: 13,
                ),
              ),
              const Gap(12),
              TextFormField(
                controller: passwordCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  hintText: 'Password saat ini',
                ),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
              ),
            ],
          ),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: DuoButton(
                  label: 'Batal',
                  isPrimary: false,
                  borderRadius: 14,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ),
              const Gap(10),
              Expanded(
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.priorityRed,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      Navigator.of(ctx).pop(passwordCtrl.text);
                    }
                  },
                  child: const Text(
                    'Hapus',
                    style: TextStyle(
                      fontFamily: AppTheme.displayFontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    passwordCtrl.dispose();

    if (password == null || !context.mounted) return;

    final auth = context.read<AuthProvider>();
    final taskProvider = context.read<TaskProvider>();
    final ok = await auth.deleteAccount(password);
    if (!context.mounted) return;

    if (ok) {
      taskProvider.clearTasks();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.error ?? 'Gagal menghapus akun.'),
          backgroundColor: AppTheme.priorityRed,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final isDark = AppTheme.isDark(context);

    if (_lastSyncedName != auth.userName) {
      _lastSyncedName = auth.userName;
      _nameCtrl.text = auth.userName;
    }

    final variantIndex =
        auth.avatarColorIndex.clamp(0, kCatAvatarVariants.length - 1);
    final variant = kCatAvatarVariants[variantIndex];

    final rank = auth.currentRank;
    final rankMin = rank['min'] as int;
    final rankMax = rank['max'] as int;
    final totalCompleted = auth.totalCompleted;
    final isMaxRank = (rank['level'] as int) >= 6;
    final progress = isMaxRank
        ? 1.0
        : ((totalCompleted - rankMin) / (rankMax - rankMin + 1)).clamp(0.0, 1.0);
    final remaining = isMaxRank ? 0 : (rankMax + 1 - totalCompleted);

    return Scaffold(
      backgroundColor: isDark ? AppTheme.bgColor(context) : AppTheme.mintSage,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Profil Mint Sage
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
                  child: Row(
                    children: [
                      InkWell(
                        onTap: () => CatAvatarPickerSheet.show(context),
                        borderRadius: BorderRadius.circular(22),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            DuoCard(
                              borderRadius: 22,
                              padding: EdgeInsets.zero,
                              borderColor: isDark
                                  ? AppTheme.accentTextColor(context)
                                  : AppTheme.textColor(context),
                              child: SizedBox(
                                width: 60,
                                height: 60,
                                child: Center(
                                  child: CatAvatar(
                                    variantIndex: variantIndex,
                                    size: 48,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: -3,
                              right: -3,
                              child: Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: AppTheme.mintSageDark,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isDark
                                        ? AppTheme.cardColor(context)
                                        : Colors.white,
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.edit_rounded,
                                  size: 13,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Gap(14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    auth.userName.isNotEmpty
                                        ? auth.userName
                                        : 'Pengguna',
                                    style: TextStyle(
                                      fontFamily: AppTheme.displayFontFamily,
                                      fontSize: 24,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? AppTheme.textColor(context)
                                          : Colors.white,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const Gap(8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppTheme.sectionColor(context)
                                        : Colors.white.withValues(alpha: 0.22),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    variant.label.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.6,
                                      color: isDark
                                          ? AppTheme.accentTextColor(context)
                                          : Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              auth.userEmail,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppTheme.subtextColor(context)
                                    : Colors.white.withValues(alpha: 0.88),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const Gap(4),
                            GestureDetector(
                              onTap: () => CatAvatarPickerSheet.show(context),
                              child: Text(
                                'Ganti Varian Kucing (5 Pilihan)',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  decoration: TextDecoration.underline,
                                  decorationColor: isDark
                                      ? AppTheme.accentTextColor(context)
                                      : Colors.white.withValues(alpha: 0.7),
                                  color: isDark
                                      ? AppTheme.accentTextColor(context)
                                      : Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Rounded Top Sheet Konten Profil
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor(context),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      border: Border(
                        top: BorderSide(
                          color: AppTheme.borderColor(context),
                          width: 4,
                        ),
                      ),
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Kartu Rank & Progres Level
                          DuoCard(
                            backgroundColor: AppTheme.sectionColor(context),
                            borderRadius: 22,
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 48,
                                      height: 48,
                                      decoration: BoxDecoration(
                                        color: AppTheme.cardColor(context),
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: AppTheme.borderColor(context),
                                          width: 2,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        Icons.workspace_premium_rounded,
                                        size: 28,
                                        color: AppTheme.accentTextColor(context),
                                      ),
                                    ),
                                    const Gap(12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'LEVEL ${rank['level']}',
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.8,
                                              color: AppTheme.accentTextColor(
                                                context,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            rank['name'] as String,
                                            style: GoogleFonts.fredoka(
                                              fontSize: 20,
                                              fontWeight: FontWeight.w700,
                                              color:
                                                  AppTheme.textColor(context),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '$totalCompleted',
                                          style: TextStyle(
                                            fontFamily:
                                                AppTheme.displayFontFamily,
                                            fontSize: 22,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.accentTextColor(
                                              context,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          'tugas diselesaikan',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color:
                                                AppTheme.subtextColor(context),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const Gap(12),
                                Container(
                                  height: 12,
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.cardColor(context),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color: AppTheme.borderColor(context),
                                    ),
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(99),
                                    child: LinearProgressIndicator(
                                      value: progress,
                                      backgroundColor: Colors.transparent,
                                      valueColor: AlwaysStoppedAnimation(
                                        AppTheme.primaryFillColor(context),
                                      ),
                                    ),
                                  ),
                                ),
                                const Gap(8),
                                Text(
                                  isMaxRank
                                      ? 'Kamu telah mencapai peringkat tertinggi Legenda!'
                                      : 'Selesaikan $remaining tugas lagi untuk naik level.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.subtextColor(context),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Gap(16),

                          // 2. Statistik Tugas (3 Kartu)
                          Text(
                            'STATISTIK TUGAS',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                              color: AppTheme.subtextColor(context),
                            ),
                          ),
                          const Gap(8),
                          Row(
                            children: [
                              Expanded(
                                child: _StatCard(
                                  label: 'Total',
                                  value: '${taskProvider.totalTasks}',
                                  color: AppTheme.textColor(context),
                                ),
                              ),
                              const Gap(10),
                              Expanded(
                                child: _StatCard(
                                  label: 'Aktif',
                                  value: '${taskProvider.activeTasks}',
                                  color: AppTheme.priorityOrange,
                                ),
                              ),
                              const Gap(10),
                              Expanded(
                                child: _StatCard(
                                  label: 'Selesai',
                                  value: '${taskProvider.completedTasks}',
                                  color: AppTheme.priorityGreen,
                                ),
                              ),
                            ],
                          ),
                          const Gap(16),

                          // 3. Atur Nama Panggilan
                          DuoCard(
                            backgroundColor: AppTheme.inputColor(context),
                            borderRadius: 18,
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ATUR NAMA PANGGILAN',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                    color: AppTheme.subtextColor(context),
                                  ),
                                ),
                                const Gap(8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _nameCtrl,
                                        textCapitalization:
                                            TextCapitalization.words,
                                        decoration: const InputDecoration(
                                          hintText: 'Nama panggilanmu...',
                                        ),
                                      ),
                                    ),
                                    const Gap(8),
                                    DuoButton(
                                      label: 'Simpan',
                                      borderRadius: 14,
                                      isLoading: _isSavingName,
                                      onPressed: () => _saveName(auth),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const Gap(14),

                          // 4. Mode Gelap
                          DuoCard(
                            backgroundColor: AppTheme.inputColor(context),
                            borderRadius: 18,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              value: themeProvider.isDark,
                              onChanged: (_) => themeProvider.toggle(),
                              activeThumbColor: AppTheme.mintSage,
                              secondary: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppTheme.sectionColor(context),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  themeProvider.isDark
                                      ? Icons.dark_mode_rounded
                                      : Icons.light_mode_rounded,
                                  color: AppTheme.accentTextColor(context),
                                ),
                              ),
                              title: Text(
                                'Mode Gelap',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textColor(context),
                                ),
                              ),
                              subtitle: Text(
                                themeProvider.isDark
                                    ? 'Tema gelap aktif'
                                    : 'Tema terang aktif',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.subtextColor(context),
                                ),
                              ),
                            ),
                          ),
                          const Gap(16),

                          // 5. Kebijakan Privasi
                          DuoCard(
                            backgroundColor: AppTheme.inputColor(context),
                            borderRadius: 18,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 4,
                            ),
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              onTap: () => showPrivacyPolicyDialog(context),
                              leading: Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppTheme.sectionColor(context),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.privacy_tip_rounded,
                                  color: AppTheme.accentTextColor(context),
                                ),
                              ),
                              title: Text(
                                'Kebijakan Privasi',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textColor(context),
                                ),
                              ),
                              subtitle: Text(
                                'Lihat pengelolaan data & akun',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.subtextColor(context),
                                ),
                              ),
                              trailing: Icon(
                                Icons.chevron_right_rounded,
                                color: AppTheme.subtextColor(context),
                              ),
                            ),
                          ),
                          const Gap(16),

                          // 6. Keluar Akun
                          DuoButton(
                            label: 'Keluar Akun',
                            isPrimary: false,
                            borderRadius: 16,
                            leading: Icon(
                              Icons.logout_rounded,
                              size: 20,
                              color: AppTheme.priorityTextColor(context, 3),
                            ),
                            onPressed: () => _confirmLogout(context),
                          ),
                          const Gap(10),

                          // 7. Hapus Akun Permanen
                          TextButton.icon(
                            onPressed: () => _confirmDeleteAccount(context),
                            icon: Icon(
                              Icons.delete_forever_rounded,
                              size: 18,
                              color: AppTheme.priorityTextColor(context, 3),
                            ),
                            label: Text(
                              'Hapus Akun & Data Permanen',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.priorityTextColor(context, 3),
                              ),
                            ),
                          ),
                        ],
                      ),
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
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return DuoCard(
      backgroundColor: AppTheme.inputColor(context),
      borderRadius: 16,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontFamily: AppTheme.displayFontFamily,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.subtextColor(context),
            ),
          ),
        ],
      ),
    );
  }
}
