import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/task.dart';
import 'auth_provider.dart';

class TaskProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<Task> _tasks = [];
  DateTime _selectedDate = DateTime.now();
  String _filter = 'all'; // 'all' | 'active' | 'completed'
  String _userId = '';
  String? _error;
  AuthProvider? _authProvider;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _tasksSub;

  List<Task> get tasks => _tasks;
  DateTime get selectedDate => _selectedDate;
  String get filter => _filter;
  String? get error => _error;

  int get totalTasks => _tasks.length;
  int get completedTasks => _tasks.where((t) => t.isCompleted).length;
  int get activeTasks => _tasks.where((t) => !t.isCompleted).length;

  CollectionReference<Map<String, dynamic>> get _tasksRef =>
      _db.collection('tasks');

  List<Task> get filteredTasks {
    List<Task> result;
    switch (_filter) {
      case 'active':
        result = _tasks.where((t) => !t.isCompleted).toList();
        break;
      case 'completed':
        result = _tasks.where((t) => t.isCompleted).toList();
        break;
      default:
        result = List<Task>.from(_tasks);
    }

    result.sort((a, b) {
      if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
      if (!a.isCompleted && !b.isCompleted && a.priority != b.priority) {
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

  List<Task> get tasksForSelectedDate {
    return _tasks.where((t) {
      if (t.dueDate == null) return false;
      return _sameDay(t.dueDate!, _selectedDate);
    }).toList();
  }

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

  void setAuthProvider(AuthProvider auth) {
    _authProvider = auth;
  }

  void setOwner(String userId) {
    if (userId.isEmpty) return;
    _userId = userId;
    _listenTasks();
  }

  void clearTasks() {
    _tasksSub?.cancel();
    _tasksSub = null;
    _userId = '';
    _tasks = [];
    notifyListeners();
  }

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

  Future<bool> addTask(Task task) async {
    if (_userId.isEmpty) return false;
    _error = null;
    try {
      await _tasksRef.doc(task.id).set(task.toMap());
      return true;
    } catch (e) {
      _error = 'Gagal menambah tugas.';
      if (kDebugMode) print('Add task error: $e');
      return false;
    }
  }

  Future<bool> updateTask(Task task) async {
    _error = null;
    try {
      await _tasksRef.doc(task.id).update(task.toMap());
      return true;
    } catch (e) {
      _error = 'Gagal memperbarui tugas.';
      if (kDebugMode) print('Update task error: $e');
      return false;
    }
  }

  Future<bool> deleteTask(String id) async {
    _error = null;
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx == -1) return false;
    final task = _tasks[idx];
    try {
      final batch = _db.batch();
      batch.delete(_tasksRef.doc(id));
      if (task.isCompleted && _userId.isNotEmpty) {
        batch.set(
          _db.collection('profiles').doc(_userId),
          {'total_completed': FieldValue.increment(-1)},
          SetOptions(merge: true),
        );
      }
      await batch.commit();
      if (task.isCompleted) {
        _authProvider?.adjustCompletedLocal(-1);
      }
      return true;
    } catch (e) {
      _error = 'Gagal menghapus tugas.';
      if (kDebugMode) print('Delete task error: $e');
      return false;
    }
  }

  Future<bool> toggleTask(String id) async {
    _error = null;
    final idx = _tasks.indexWhere((t) => t.id == id);
    if (idx == -1) return false;
    final task = _tasks[idx];
    final nextCompleted = !task.isCompleted;
    final delta = nextCompleted ? 1 : -1;

    try {
      final batch = _db.batch();
      batch.update(_tasksRef.doc(id), {
        'is_completed': nextCompleted,
        'updated_at': Timestamp.fromDate(DateTime.now()),
      });
      if (_userId.isNotEmpty) {
        batch.set(
          _db.collection('profiles').doc(_userId),
          {'total_completed': FieldValue.increment(delta)},
          SetOptions(merge: true),
        );
      }
      await batch.commit();
      _authProvider?.adjustCompletedLocal(delta);
      return true;
    } catch (e) {
      _error = 'Gagal mengubah status tugas.';
      if (kDebugMode) print('Toggle task error: $e');
      return false;
    }
  }

  void setSelectedDate(DateTime d) {
    _selectedDate = d;
    notifyListeners();
  }

  void setFilter(String f) {
    _filter = f;
    notifyListeners();
  }

  bool hasOverdueTasks() {
    final now = DateTime.now();
    return _tasks.any(
      (t) => !t.isCompleted && t.dueDate != null && t.dueDate!.isBefore(now),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  void dispose() {
    _tasksSub?.cancel();
    super.dispose();
  }
}