// Layar navigasi utama dengan bilah bawah 4 tab serta sinkronisasi lifecycle aplikasi.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/pomodoro_provider.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import 'calendar_screen.dart';
import 'focus_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

// Widget kerangka navigasi utama aplikasi setelah pengguna login.
class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  /// Notifier global untuk pindah tab dari widget anak (mis. tombol Fokus di TaskCard).
  /// Urutan tab: 0 = Tasks, 1 = Kalender, 2 = Fokus, 3 = Profil.
  static final ValueNotifier<int> tabNotifier = ValueNotifier<int>(0);

  // Berpindah langsung ke tab Fokus (indeks 2) dari layar atau widget lain.
  static void openFocusTab() {
    tabNotifier.value = 2;
  }

  // Membuat state untuk MainNavScreen.
  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

// State pengelola tab aktif, perpindahan tab eksternal, dan observer lifecycle aplikasi.
class _MainNavScreenState extends State<MainNavScreen>
    with WidgetsBindingObserver {
  // Indeks tab navigasi yang sedang aktif.
  int _currentIndex = 0;

  // Daftar halaman utama sesuai urutan tab pada bilah navigasi bawah.
  static const _screens = [
    HomeScreen(),
    CalendarScreen(),
    FocusScreen(),
    ProfileScreen(),
  ];

  // Mendaftarkan observer lifecycle aplikasi dan listener perubahan tab eksternal.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    MainNavScreen.tabNotifier.value = 0;
    MainNavScreen.tabNotifier.addListener(_onExternalTabChange);
  }

  // Menghapus listener tab eksternal dan observer lifecycle saat widget dibuang.
  @override
  void dispose() {
    MainNavScreen.tabNotifier.removeListener(_onExternalTabChange);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Menyelaraskan tab aktif saat tabNotifier diubah dari widget anak.
  void _onExternalTabChange() {
    final target = MainNavScreen.tabNotifier.value;
    if (target != _currentIndex) {
      _selectTab(target);
    }
  }

  // Menyimpan tugas selesai saat aplikasi ke latar belakang dan menyinkronkan timer saat aktif kembali.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      context.read<TaskProvider>().commitCompletedTasks();
    } else if (state == AppLifecycleState.resumed) {
      context.read<PomodoroProvider>().tick();
    }
  }

  // Mengubah tab aktif dan menyimpan tugas selesai tertunda saat meninggalkan tab Tasks.
  void _selectTab(int index) {
    if (_currentIndex == 0 && index != 0) {
      context.read<TaskProvider>().commitCompletedTasks();
    }
    if (MainNavScreen.tabNotifier.value != index) {
      MainNavScreen.tabNotifier.value = index;
    }
    setState(() => _currentIndex = index);
  }

  // Membangun Scaffold dengan IndexedStack halaman dan bilah navigasi bawah.
  @override
  Widget build(BuildContext context) {
    final hasOverdue = context.select<TaskProvider, bool>(
      (p) => p.hasOverdueTasks(),
    );
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      // Area konten tab yang mempertahankan state masing-masing halaman
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      // Bilah navigasi bawah dengan badge indikator tugas terlambat dan timer aktif
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardColor(context),
          border: Border(
            top: BorderSide(
              color: AppTheme.borderColor(context),
              width: 2,
            ),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: _selectTab,
          backgroundColor: AppTheme.cardColor(context),
          indicatorColor:
              isDark ? AppTheme.sectionColor(context) : AppTheme.mintSagePale,
          destinations: [
            // Tab daftar tugas harian
            const NavigationDestination(
              icon: Icon(Icons.assignment_turned_in_outlined),
              selectedIcon: Icon(Icons.assignment_turned_in_rounded),
              label: 'Tasks',
            ),
            // Tab kalender dengan badge merah jika ada tugas terlambat
            NavigationDestination(
              icon: Badge(
                isLabelVisible: hasOverdue,
                backgroundColor: AppTheme.priorityRed,
                smallSize: 8,
                child: const Icon(Icons.calendar_month_outlined),
              ),
              selectedIcon: Badge(
                isLabelVisible: hasOverdue,
                backgroundColor: AppTheme.priorityRed,
                smallSize: 8,
                child: const Icon(Icons.calendar_month_rounded),
              ),
              label: 'Kalender',
            ),
            // Tab timer Pomodoro dengan badge hijau saat timer berjalan
            NavigationDestination(
              icon: Consumer<PomodoroProvider>(
                builder: (_, pomodoro, child) => Badge(
                  isLabelVisible: pomodoro.isRunning,
                  backgroundColor: AppTheme.mintSage,
                  smallSize: 8,
                  child: child,
                ),
                child: const Icon(Icons.timer_outlined),
              ),
              selectedIcon: Consumer<PomodoroProvider>(
                builder: (_, pomodoro, child) => Badge(
                  isLabelVisible: pomodoro.isRunning,
                  backgroundColor: AppTheme.mintSage,
                  smallSize: 8,
                  child: child,
                ),
                child: const Icon(Icons.self_improvement_rounded),
              ),
              label: 'Fokus',
            ),
            // Tab profil dan pengaturan akun
            const NavigationDestination(
              icon: Icon(Icons.person_outline_rounded),
              selectedIcon: Icon(Icons.person_rounded),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}
