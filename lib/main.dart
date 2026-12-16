// Titik masuk aplikasi Tuntasin: inisialisasi layanan, provider, dan tema root.
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/pomodoro_provider.dart';
import 'providers/task_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';

// Inisialisasi binding, Firebase, notifikasi, serta seluruh provider aplikasi.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: Colors.transparent),
  );

  await initializeDateFormatting('id', null);

  // Inisialisasi Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await NotificationService.instance.init();

  // Menyiapkan instance provider dan menghubungkan AuthProvider ke TaskProvider.
  final authProvider = AuthProvider();
  final pomodoroProvider = PomodoroProvider();
  final taskProvider = TaskProvider();
  final themeProvider = ThemeProvider();

  await themeProvider.init();
  taskProvider.setAuthProvider(authProvider);

  // Mendaftarkan seluruh provider ke widget tree melalui MultiProvider.
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: authProvider),
        ChangeNotifierProvider.value(value: pomodoroProvider),
        ChangeNotifierProvider.value(value: taskProvider),
        ChangeNotifierProvider.value(value: themeProvider),
      ],
      child: const MyApp(),
    ),
  );
}

// Root widget aplikasi yang mengatur MaterialApp dan tema aktif.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // Membangun MaterialApp sesuai mode tema dari ThemeProvider.
  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    return MaterialApp(
      title: 'Tuntasin',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: theme.themeMode,
      home: const SplashScreen(),
    );
  }
}