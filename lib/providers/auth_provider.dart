import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

enum AuthStatus { loading, authenticated, unauthenticated }

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  AuthStatus _status = AuthStatus.loading;
  User? _firebaseUser;
  String? _error;

  int _totalCompleted = 0;
  int _avatarColorIndex = 0;
  String _userName = '';
  String _userEmail = '';

  AuthStatus get status => _status;
  User? get firebaseUser => _firebaseUser;
  String? get error => _error;
  bool get isLoggedIn => _status == AuthStatus.authenticated;

  int get totalCompleted => _totalCompleted;
  int get avatarColorIndex => _avatarColorIndex;
  String get userName => _userName;
  String get userEmail => _userEmail;

  CollectionReference<Map<String, dynamic>> get _profiles =>
      _db.collection('profiles');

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
      } else {
        _userName = _firebaseUser!.displayName ??
            _firebaseUser!.email?.split('@').first ??
            'User';
        _totalCompleted = 0;
        _avatarColorIndex = 0;

        await _profiles.doc(_firebaseUser!.uid).set({
          'name': _userName,
          'email': _userEmail,
          'total_completed': 0,
          'avatar_color_index': 0,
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

  Future<void> logout() async {
    await _auth.signOut();
    _resetLocalState();
    notifyListeners();
  }

  void _resetLocalState() {
    _firebaseUser = null;
    _totalCompleted = 0;
    _avatarColorIndex = 0;
    _userName = '';
    _userEmail = '';
    _status = AuthStatus.unauthenticated;
  }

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

  void adjustCompletedLocal(int delta) {
    final next = _totalCompleted + delta;
    _totalCompleted = next < 0 ? 0 : next;
    notifyListeners();
  }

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