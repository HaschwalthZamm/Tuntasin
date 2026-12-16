// Provider manajemen tugas CRUD Firestore, filter, kalender, dan pengingat.
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/task.dart';
import '../services/notification_service.dart';
import 'auth_provider.dart';

// Mengelola daftar tugas secara real-time dari Firestore beserta statistik dan notifikasi.
class TaskProvider extends ChangeNotifier {
  // State daftar tugas, filter tampilan, tanggal terpilih, dan langganan stream Firestore.
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<Task> _tasks = [];
  DateTime _selectedDate = DateTime.now();
  String _filter = 'all'; // 'all' | 'active' | 'completed'
  final Set<String> _justCompletedIds = {};
  String _userId = '';
  String? _error;
  AuthProvider? _authProvider;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _tasksSub;

  // Getter daftar tugas, filter aktif, dan status error.
  List<Task> get tasks => _tasks;
  DateTime get selectedDate => _selectedDate;
  String get filter => _filter;
  String? get error => _error;

  // Mengecek apakah tugas baru dicentang dan masih menunggu perpindahan tampilan.
  bool isPendingMove(String id) => _justCompletedIds.contains(id);

  // Getter ringkasan jumlah total, selesai, dan aktif serta referensi koleksi tugas.
  int get totalTasks => _tasks.length;
  int get completedTasks => _tasks.where((t) => t.isCompleted).length;
  int get activeTasks => _tasks.where((t) => !t.isCompleted).length;

  CollectionReference<Map<String, dynamic>> get _tasksRef =>
      _db.collection('tasks');

  // Mengembalikan daftar tugas yang sudah difilter dan diurutkan berdasarkan status, prioritas, dan tenggat.
  List<Task> get filteredTasks {
    List<Task> result;
    switch (_filter) {
      case 'active':
        result = _tasks
            .where((t) => !t.isCompleted || _justCompletedIds.contains(t.id))
            .toList();
        break;
      case 'completed':
        result = _tasks.where((t) => t.isCompleted).toList();
        break;
      default:
        result = List<Task>.from(_tasks);
    }

    result.sort((a, b) {
      final aDone = a.isCompleted && !_justCompletedIds.contains(a.id);
      final bDone = b.isCompleted && !_justCompletedIds.contains(b.id);
      if (aDone != bDone) return aDone ? 1 : -1;
      if (!aDone && !bDone && a.priority != b.priority) {
        return b.priority.compareTo(a.priority);
      }
      if (a.dueDate != null && b.dueDate != null) {
        return a.dueDate!.compareTo(b.dueDate!);
      }
      if (a.dueDate != null) return -1;
      if (b.dueDate != null) return 1;
      return b.createdAt.compareTo(a.createdAt);
    });

    return result;
  }

  // Mengambil daftar tugas yang memiliki tenggat pada tanggal terpilih di kalender.
  List<Task> get tasksForSelectedDate {
    return _tasks.where((t) {
      if (t.dueDate == null) return false;
      return _sameDay(t.dueDate!, _selectedDate);
    }).toList();
  }

  // Mengelompokkan seluruh tugas bertenggat berdasarkan tanggal untuk penanda kalender.
  Map<DateTime, List<Task>> get tasksByDate {
    final map = <DateTime, List<Task>>{};
    for (final t in _tasks) {
      if (t.dueDate != null) {
        final k = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
        map[k] = [...(map[k] ?? []), t];
      }
    }
    return map;
  }

  // Menghubungkan AuthProvider untuk sinkronisasi statistik tugas selesai.
  void setAuthProvider(AuthProvider auth) {
    _authProvider = auth;
  }

  // Menetapkan ID pengguna aktif dan mulai mendengarkan perubahan tugas dari Firestore.
  void setOwner(String userId) {
    if (userId.isEmpty) return;
    _userId = userId;
    _listenTasks();
  }

  // Menghentikan stream tugas, membersihkan state lokal, dan membatalkan semua notifikasi.
  void clearTasks() {
    _tasksSub?.cancel();
    _tasksSub = null;
    _userId = '';
    _tasks = [];
    _justCompletedIds.clear();
    _filter = 'all';
    NotificationService.instance.cancelAll();
    notifyListeners();
  }

  // Menyelesaikan status tunda perpindahan tugas yang baru saja dicentang.
  void commitCompletedTasks() {
    if (_justCompletedIds.isEmpty) return;
    _justCompletedIds.clear();
    notifyListeners();
  }

  // Berlangganan stream real-time koleksi tugas milik pengguna di Firestore.
  void _listenTasks() {
    _tasksSub?.cancel();
    _tasksSub = _tasksRef
        .where('user_id', isEqualTo: _userId)
        .orderBy('created_at', descending: true)
        .snapshots()
        .listen(
      (snapshot) {
        _tasks = snapshot.docs.map((doc) => Task.fromFirestore(doc)).toList();
        notifyListeners();
      },
      onError: (e) {
        if (kDebugMode) print('Firestore tasks stream error: $e');
      },
    );
  }

  // Menyimpan tugas baru ke Firestore dan menjadwalkan notifikasi pengingat jika ada tenggat.
  Future<bool> addTask(Task task) async {
    if (_userId.isEmpty) return false;
    _error = null;
    try {
      await _tasksRef.doc(task.id).set(task.toMap());
      if (task.dueDate != null) {
        await NotificationService.instance.scheduleTaskReminder(task);
      }
      return true;
    } catch (e) {
      _error = 'Gagal menambah tugas.';
      if (kDebugMode) print('Add task error: $e');
      return false;
    }
  }

  // Memulihkan atau menambahkan tugas dengan ID tertentu beserta pembaruan statistik.
  Future<bool> addTaskWithId(Task task) async {
    if (_userId.isEmpty) return false;
    _error = null;
    try {
      await _tasksRef.doc(task.id).set(task.toMap());
      if (task.isCompleted) {
        await _authProvider?.incrementCompleted();
      } else if (task.dueDate != null) {
        await NotificationService.instance.scheduleTaskReminder(task);
      }
      return true;
    } catch (e) {
      _error = 'Gagal memulihkan tugas.';
      if (kDebugMode) print('Restore task error: $e');
      return false;
    }
  }

  // Memperbarui data tugas di Firestore serta menjadwalkan ulang pengingatnya.
  Future<bool> updateTask(Task task) async {
    _error = null;
    try {
      await NotificationService.instance.cancelTaskReminder(task.id);
      await _tasksRef.doc(task.id).update(task.toMap());
      if (task.dueDate != null && !task.isCompleted) {
        await NotificationService.instance.scheduleTaskReminder(task);
      }
      return true;
    } catch (e) {
      _error = 'Gagal memperbarui tugas.';
      if (kDebugMode) print('Update task error: $e');
      return false;
    }
  }

  // Menghapus tugas dari Firestore, membatalkan pengingat, dan menyesuaikan statistik.
  Future<bool> deleteTask(String id) async {
    _error = null;
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx == -1) return false;
    final task = _tasks[idx];
    try {
      await NotificationService.instance.cancelTaskReminder(id);
      await _tasksRef.doc(id).delete();
      _justCompletedIds.remove(id);
      if (task.isCompleted) {
        await _authProvider?.decrementCompleted();
      }
      return true;
    } catch (e) {
      _error = 'Gagal menghapus tugas.';
      if (kDebugMode) print('Delete task error: $e');
      return false;
    }
  }

  // Mengubah status selesai tugas, memperbarui streak, dan membuat tugas berulang jika perlu.
  Future<bool> toggleTask(String id) async {
    _error = null;
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx == -1) return false;
    final task = _tasks[idx];
    final nextCompleted = !task.isCompleted;
    final wasPending = _justCompletedIds.contains(id);
    // Tandai sebelum write Firestore agar snapshot lokal tidak langsung memindah/menghilangkan task.
    if (nextCompleted) {
      _justCompletedIds.add(id);
    } else {
      _justCompletedIds.remove(id);
    }

    try {
      await _tasksRef.doc(id).update({
        'is_completed': nextCompleted,
        'updated_at': Timestamp.fromDate(DateTime.now()),
      });

      if (nextCompleted) {
        await _authProvider?.incrementCompleted();
        await NotificationService.instance.cancelTaskReminder(id);
        if (task.recurrence != 'none') {
          await addTask(_buildNextRecurringTask(task));
        }
      } else {
        await _authProvider?.decrementCompleted();
        await NotificationService.instance.scheduleTaskReminder(
          task.copyWith(isCompleted: false),
        );
      }
      return true;
    } catch (e) {
      if (wasPending) {
        _justCompletedIds.add(id);
      } else {
        _justCompletedIds.remove(id);
      }
      _error = 'Gagal mengubah status tugas.';
      if (kDebugMode) print('Toggle task error: $e');
      return false;
    }
  }

  // Membangun instance tugas berikutnya untuk tugas dengan pengulangan harian, mingguan, atau bulanan.
  Task _buildNextRecurringTask(Task task) {
    final now = DateTime.now();
    final base = task.dueDate ?? now;
    final DateTime nextDue;
    switch (task.recurrence) {
      case 'daily':
        nextDue = DateTime(
          base.year,
          base.month,
          base.day + 1,
          base.hour,
          base.minute,
        );
        break;
      case 'weekly':
        nextDue = DateTime(
          base.year,
          base.month,
          base.day + 7,
          base.hour,
          base.minute,
        );
        break;
      case 'monthly':
        nextDue = DateTime(
          base.year,
          base.month + 1,
          base.day,
          base.hour,
          base.minute,
        );
        break;
      default:
        nextDue = base;
    }

    return Task(
      id: const Uuid().v4(),
      userId: task.userId,
      title: task.title,
      description: task.description,
      isCompleted: false,
      priority: task.priority,
      dueDate: nextDue,
      dueTimeMinutes: task.dueTimeMinutes,
      recurrence: task.recurrence,
      createdAt: now,
      updatedAt: now,
    );
  }

  // Mengubah tanggal kalender yang sedang dipilih.
  void setSelectedDate(DateTime d) {
    _selectedDate = d;
    notifyListeners();
  }

  // Mengubah filter tampilan daftar tugas ('all', 'active', atau 'completed').
  void setFilter(String f) {
    _filter = f;
    notifyListeners();
  }

  // Mengecek apakah terdapat tugas aktif yang sudah melewati batas waktu.
  bool hasOverdueTasks() {
    final now = DateTime.now();
    return _tasks.any(
      (t) => !t.isCompleted && t.dueDate != null && t.dueDate!.isBefore(now),
    );
  }

  // Membandingkan apakah dua DateTime berada pada hari kalender yang sama.
  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // Menutup langganan stream Firestore saat provider dibuang.
  @override
  void dispose() {
    _tasksSub?.cancel();
    super.dispose();
  }
}