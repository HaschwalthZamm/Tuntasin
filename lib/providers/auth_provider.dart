// Provider autentikasi pengguna, profil Firestore, streak harian, dan peringkat.
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

// Status autentikasi pengguna saat ini.
enum AuthStatus { loading, authenticated, unauthenticated }

// Mengelola sesi login Firebase Auth dan data profil pengguna di Firestore.
class AuthProvider extends ChangeNotifier {
  // Instance layanan Firebase Auth dan Firestore serta state profil lokal.
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  AuthStatus _status = AuthStatus.loading;
  User? _firebaseUser;
  String? _error;

  int _totalCompleted = 0;
  int _avatarColorIndex = 0;
  int _currentStreak = 0;
  int _longestStreak = 0;
  String _lastCompletedDate = '';
  Map<String, int> _weeklyCompletion = {};
  String _userName = '';
  String _userEmail = '';

  // Getter untuk status autentikasi, data profil, streak, dan ringkasan mingguan.
  AuthStatus get status => _status;
  User? get firebaseUser => _firebaseUser;
  String? get error => _error;
  bool get isLoggedIn => _status == AuthStatus.authenticated;

  int get totalCompleted => _totalCompleted;
  int get avatarColorIndex => _avatarColorIndex;
  int get currentStreak => _currentStreak;
  int get longestStreak => _longestStreak;
  String get lastCompletedDate => _lastCompletedDate;
  Map<String, int> get weeklyCompletion => Map.unmodifiable(_weeklyCompletion);
  int get weeklyTotal =>
      _weeklyCompletion.values.fold(0, (total, value) => total + value);
  String get userName => _userName;
  String get userEmail => _userEmail;

  // Referensi koleksi 'profiles' pada Firestore.
  CollectionReference<Map<String, dynamic>> get _profiles =>
      _db.collection('profiles');

  // Memeriksa sesi pengguna aktif saat startup dan memuat profil dari Firestore.
  Future<void> init() async {
    try {
      final user = _auth.currentUser;
      if (user != null) {
        _firebaseUser = user;
        await _fetchUserProfile();
        _status = AuthStatus.authenticated;
      } else {
        _status = AuthStatus.unauthenticated;
      }
    } catch (e) {
      _status = AuthStatus.unauthenticated;
      if (kDebugMode) print('Auth init error: $e');
    }
    notifyListeners();
  }

  // Mengambil data profil pengguna dari Firestore atau membuat profil awal jika belum ada.
  Future<void> _fetchUserProfile() async {
    if (_firebaseUser == null) return;
    _userEmail = _firebaseUser!.email ?? '';

    try {
      final doc = await _profiles
          .doc(_firebaseUser!.uid)
          .get()
          .timeout(const Duration(seconds: 6));
      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        _userName =
            data['name'] ?? _firebaseUser!.email?.split('@').first ?? 'User';
        _totalCompleted = (data['total_completed'] as num?)?.toInt() ?? 0;
        _avatarColorIndex = (data['avatar_color_index'] as num?)?.toInt() ?? 0;
        _currentStreak = (data['current_streak'] as num?)?.toInt() ?? 0;
        _longestStreak = (data['longest_streak'] as num?)?.toInt() ?? 0;
        _lastCompletedDate = (data['last_completed_date'] as String?) ?? '';
        _weeklyCompletion = _parseWeeklyCompletion(data['weekly_completion']);
      } else {
        _userName = _firebaseUser!.displayName ??
            _firebaseUser!.email?.split('@').first ??
            'User';
        _totalCompleted = 0;
        _avatarColorIndex = 0;
        _currentStreak = 0;
        _longestStreak = 0;
        _lastCompletedDate = '';
        _weeklyCompletion = {};

        await _profiles.doc(_firebaseUser!.uid).set({
          'name': _userName,
          'email': _userEmail,
          'total_completed': 0,
          'avatar_color_index': 0,
          'current_streak': 0,
          'longest_streak': 0,
          'last_completed_date': '',
          'weekly_completion': <String, int>{},
          'created_at': FieldValue.serverTimestamp(),
        }).timeout(const Duration(seconds: 6));
      }
    } catch (e) {
      _userName = _firebaseUser!.displayName ??
          _firebaseUser!.email?.split('@').first ??
          'User';
      if (kDebugMode) print('Fetch profile error: $e');
    }
  }

  // Mendaftarkan akun baru menggunakan email/password dan menyimpan profil awal.
  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _error = null;
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final user = cred.user;
      if (user != null) {
        await user.updateDisplayName(name.trim());
        _firebaseUser = user;
        _userName = name.trim();
        _userEmail = user.email ?? '';
        _totalCompleted = 0;
        _avatarColorIndex = 0;

        await _profiles.doc(user.uid).set({
          'name': _userName,
          'email': _userEmail,
          'total_completed': 0,
          'avatar_color_index': 0,
          'created_at': FieldValue.serverTimestamp(),
        });

        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      }
      _error = 'Registrasi gagal';
      return false;
    } on FirebaseAuthException catch (e) {
      _error = _mapAuthError(e.code);
      return false;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  // Melakukan login pengguna dengan email/password dan memuat data profil.
  Future<bool> login({
    required String email,
    required String password,
  }) async {
    _error = null;
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      if (cred.user != null) {
        _firebaseUser = cred.user;
        await _fetchUserProfile();
        _status = AuthStatus.authenticated;
        notifyListeners();
        return true;
      }
      _error = 'Login gagal';
      return false;
    } on FirebaseAuthException catch (e) {
      _error = _mapAuthError(e.code);
      return false;
    } catch (e) {
      _error = e.toString();
      return false;
    }
  }

  // Mengeluarkan sesi pengguna dari Firebase Auth dan mereset state lokal.
  Future<void> logout() async {
    await _auth.signOut();
    _resetLocalState();
    notifyListeners();
  }

  // Mengembalikan seluruh state autentikasi dan statistik lokal ke nilai awal.
  void _resetLocalState() {
    _firebaseUser = null;
    _totalCompleted = 0;
    _avatarColorIndex = 0;
    _currentStreak = 0;
    _longestStreak = 0;
    _lastCompletedDate = '';
    _weeklyCompletion = {};
    _userName = '';
    _userEmail = '';
    _status = AuthStatus.unauthenticated;
  }

  // Mem-parsing peta penyelesaian tugas mingguan dari dokumen Firestore.
  Map<String, int> _parseWeeklyCompletion(dynamic raw) {
    if (raw is! Map) return {};
    final parsed = <String, int>{};
    raw.forEach((key, value) {
      if (key is String && value is num) {
        parsed[key] = value.toInt();
      }
    });
    return _trimToLast7Entries(parsed);
  }

  // Memangkas riwayat penyelesaian tugas agar hanya menyimpan 7 hari terakhir.
  Map<String, int> _trimToLast7Entries(
    Map<String, int> map, {
    DateTime? pruneBefore,
  }) {
    final entries = map.entries.where((e) {
      if (pruneBefore == null) return true;
      final dt = DateTime.tryParse(e.key);
      return dt != null && !dt.isBefore(pruneBefore);
    }).toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final start = entries.length > 7 ? entries.length - 7 : 0;
    return Map<String, int>.fromEntries(entries.sublist(start));
  }

  // Memformat objek DateTime menjadi kunci tanggal 'yyyy-MM-dd'.
  String _dateKey(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

  // Menambah jumlah tugas selesai sekaligus memperbarui streak dan grafik mingguan.
  Future<void> incrementCompleted() async {
    final now = DateTime.now();
    final today = _dateKey(now);
    final yesterday = _dateKey(now.subtract(const Duration(days: 1)));
    final sevenDaysAgo = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 6));

    final prevTotal = _totalCompleted;
    final prevStreak = _currentStreak;
    final prevLongest = _longestStreak;
    final prevLastDate = _lastCompletedDate;
    final prevWeekly = Map<String, int>.from(_weeklyCompletion);

    _totalCompleted++;
    final nextWeekly = Map<String, int>.from(_weeklyCompletion);
    // Logika pembaruan streak harian berdasarkan tanggal penyelesaian terakhir.
    if (_lastCompletedDate == today) {
      nextWeekly[today] = (nextWeekly[today] ?? 0) + 1;
    } else if (_lastCompletedDate == yesterday) {
      _currentStreak += 1;
      _lastCompletedDate = today;
      nextWeekly[today] = (nextWeekly[today] ?? 0) + 1;
    } else {
      _currentStreak = 1;
      _lastCompletedDate = today;
      nextWeekly[today] = (nextWeekly[today] ?? 0) + 1;
    }

    _longestStreak = math.max(_longestStreak, _currentStreak);
    _weeklyCompletion = _trimToLast7Entries(
      nextWeekly,
      pruneBefore: _lastCompletedDate == today && prevLastDate != today && prevLastDate != yesterday
          ? sevenDaysAgo
          : null,
    );
    notifyListeners();

    if (_firebaseUser == null) return;
    try {
      await _profiles.doc(_firebaseUser!.uid).set({
        'total_completed': FieldValue.increment(1),
        'current_streak': _currentStreak,
        'longest_streak': _longestStreak,
        'last_completed_date': _lastCompletedDate,
        'weekly_completion': _weeklyCompletion,
      }, SetOptions(merge: true));
    } catch (e) {
      _totalCompleted = prevTotal;
      _currentStreak = prevStreak;
      _longestStreak = prevLongest;
      _lastCompletedDate = prevLastDate;
      _weeklyCompletion = prevWeekly;
      notifyListeners();
      if (kDebugMode) print('Increment completed error: $e');
    }
  }

  // Mengurangi hitungan tugas selesai dan data harian saat tugas dibatalkan atau dihapus.
  Future<void> decrementCompleted() async {
    final today = _dateKey(DateTime.now());
    final prevTotal = _totalCompleted;
    final prevWeekly = Map<String, int>.from(_weeklyCompletion);

    if (_totalCompleted > 0) _totalCompleted--;
    final todayCount = _weeklyCompletion[today] ?? 0;
    if (todayCount > 0) {
      _weeklyCompletion = Map<String, int>.from(_weeklyCompletion)
        ..[today] = todayCount - 1;
    }
    notifyListeners();

    if (_firebaseUser == null) return;
    try {
      final updates = <String, dynamic>{
        'weekly_completion': _weeklyCompletion,
      };
      if (prevTotal > 0) {
        updates['total_completed'] = FieldValue.increment(-1);
      }
      await _profiles
          .doc(_firebaseUser!.uid)
          .set(updates, SetOptions(merge: true));
    } catch (e) {
      _totalCompleted = prevTotal;
      _weeklyCompletion = prevWeekly;
      notifyListeners();
      if (kDebugMode) print('Decrement completed error: $e');
    }
  }

  // Mengirim email tautan reset kata sandi melalui Firebase Auth.
  Future<bool> sendPasswordReset(String email) async {
    _error = null;
    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _mapAuthError(e.code);
      return false;
    } catch (_) {
      _error = 'Gagal mengirim link reset password.';
      return false;
    }
  }

  // Menghapus akun pengguna beserta seluruh tugas dan profilnya setelah re-autentikasi.
  Future<bool> deleteAccount(String password) async {
    _error = null;
    final user = _firebaseUser ?? _auth.currentUser;
    if (user == null || user.email == null) {
      _error = 'Sesi pengguna tidak ditemukan.';
      return false;
    }

    try {
      final cred = EmailAuthProvider.credential(
        email: user.email!,
        password: password,
      );
      await user.reauthenticateWithCredential(cred);

      // Hapus seluruh tugas milik pengguna secara bertahap sebelum hapus akun auth.
      while (true) {
        final snap = await _db
            .collection('tasks')
            .where('user_id', isEqualTo: user.uid)
            .limit(400)
            .get();
        if (snap.docs.isEmpty) break;
        final batch = _db.batch();
        for (final doc in snap.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }

      await _profiles.doc(user.uid).delete();
      await user.delete();
      _resetLocalState();
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _error = _mapAuthError(e.code);
      return false;
    } catch (e) {
      if (kDebugMode) print('Delete account error: $e');
      _error = 'Gagal menghapus akun. Coba lagi.';
      return false;
    }
  }

  // Memperbarui pilihan indeks warna avatar pengguna ke Firestore.
  Future<void> updateAvatarColor(int index) async {
    final prev = _avatarColorIndex;
    _avatarColorIndex = index;
    notifyListeners();
    if (_firebaseUser == null) return;
    try {
      await _profiles.doc(_firebaseUser!.uid).set(
        {'avatar_color_index': index},
        SetOptions(merge: true),
      );
    } catch (e) {
      _avatarColorIndex = prev;
      notifyListeners();
      if (kDebugMode) print('Update avatar error: $e');
    }
  }

  // Memperbarui nama tampilan pengguna di Firebase Auth dan profil Firestore.
  Future<bool> updateUserName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return false;
    _error = null;
    final prev = _userName;
    _userName = trimmed;
    notifyListeners();
    if (_firebaseUser == null) return true;
    try {
      await _firebaseUser!.updateDisplayName(trimmed);
      await _profiles.doc(_firebaseUser!.uid).set(
        {'name': trimmed},
        SetOptions(merge: true),
      );
      return true;
    } catch (e) {
      _userName = prev;
      _error = 'Gagal memperbarui nama.';
      notifyListeners();
      if (kDebugMode) print('Update userName error: $e');
      return false;
    }
  }

  // Menerjemahkan kode error Firebase Auth menjadi pesan berbahasa Indonesia.
  String _mapAuthError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Email sudah terdaftar. Silakan login.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'weak-password':
        return 'Password terlalu lemah (minimal 6 karakter).';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau password salah.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      default:
        return 'Terjadi kesalahan autentikasi ($code).';
    }
  }

  // Menghitung peringkat (rank) produktivitas pengguna berdasarkan total tugas selesai.
  Map<String, dynamic> get currentRank {
    final c = _totalCompleted;
    if (c < 5) return {'emoji': '🌱', 'name': 'Pemula', 'level': 1, 'min': 0, 'max': 4};
    if (c < 15) return {'emoji': '⚔️', 'name': 'Pejuang', 'level': 2, 'min': 5, 'max': 14};
    if (c < 30) return {'emoji': '🔥', 'name': 'Produktif', 'level': 3, 'min': 15, 'max': 29};
    if (c < 50) return {'emoji': '💎', 'name': 'Ahli', 'level': 4, 'min': 30, 'max': 49};
    if (c < 100) return {'emoji': '🏆', 'name': 'Master', 'level': 5, 'min': 50, 'max': 99};
    return {'emoji': '👑', 'name': 'Legenda', 'level': 6, 'min': 100, 'max': 9999};
  }
}