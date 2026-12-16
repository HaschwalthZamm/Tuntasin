// Provider pengatur mode tema aplikasi (terang/gelap) dengan penyimpanan lokal.
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Mengelola state mode gelap/terang dan menyimpannya ke SharedPreferences.
class ThemeProvider extends ChangeNotifier {
  // Kunci penyimpanan preferensi dan state mode gelap aktif.
  static const String _key = 'isDarkMode';
  bool _isDark = false;

  // Getter status mode gelap dan ThemeMode untuk MaterialApp.
  bool get isDark => _isDark;
  ThemeMode get themeMode => _isDark ? ThemeMode.dark : ThemeMode.light;

  // Memuat preferensi tema tersimpan dari SharedPreferences saat startup.
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _isDark = prefs.getBool(_key) ?? false;
    notifyListeners();
  }

  // Mengubah tema antara terang dan gelap lalu menyimpannya secara lokal.
  Future<void> toggle() async {
    _isDark = !_isDark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, _isDark);
    notifyListeners();
  }
}