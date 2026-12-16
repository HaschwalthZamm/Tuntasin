// Provider pengatur timer Pomodoro (fokus, istirahat singkat, dan istirahat panjang).
import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/task.dart';

// Fase siklus timer Pomodoro.
enum PomodoroPhase { idle, focus, shortBreak, longBreak }

// Mengelola timer hitung mundur Pomodoro, sesi selesai, dan tugas aktif.
class PomodoroProvider extends ChangeNotifier {
  // Konstanta durasi fase fokus dan istirahat dalam satuan detik.
  static const int focusDurationSeconds = 25 * 60;
  static const int shortBreakDurationSeconds = 5 * 60;
  static const int longBreakDurationSeconds = 15 * 60;
  static const int sessionsPerLongBreak = 4;

  // State internal timer, tugas aktif, dan pelacak penyelesaian sesi fokus.
  PomodoroPhase _phase = PomodoroPhase.idle;
  int _remainingSeconds = 0;
  int _totalSeconds = 0;
  Task? _activeTask;
  int _completedSessions = 0;
  bool _isRunning = false;
  DateTime? _lastTickAt;
  Timer? _timer;

  int _focusCompletionSeq = 0;
  Task? _pendingCompletedFocusTask;

  // Getter status timer, tugas terpasang, dan pelacakan sesi fokus.
  PomodoroPhase get phase => _phase;
  int get remainingSeconds => _remainingSeconds;
  int get totalSeconds => _totalSeconds;
  Task? get activeTask => _activeTask;
  int get completedSessions => _completedSessions;
  bool get isRunning => _isRunning;
  DateTime? get lastTickAt => _lastTickAt;
  int get focusCompletionSeq => _focusCompletionSeq;

  bool get isFocus => _phase == PomodoroPhase.focus;
  bool get hasActiveSession => _phase != PomodoroPhase.idle;

  // Menghitung sisa sesi fokus menuju jadwal istirahat panjang.
  int get sessionsUntilLongBreak {
    final rem = sessionsPerLongBreak - (_completedSessions % sessionsPerLongBreak);
    return rem == 0 ? sessionsPerLongBreak : rem;
  }

  // Menghitung rasio progres timer berjalan dari 0.0 hingga 1.0.
  double get progress {
    if (_totalSeconds <= 0) return 0.0;
    return (1.0 - (_remainingSeconds / _totalSeconds)).clamp(0.0, 1.0);
  }

  // Memformat sisa waktu timer menjadi string MM:SS.
  String get formattedTime {
    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  // Mengambil dan menghapus tugas fokus yang baru selesai untuk diproses UI.
  Task? consumeFocusCompletion() {
    final task = _pendingCompletedFocusTask;
    _pendingCompletedFocusTask = null;
    return task;
  }

  // Memulai sesi fokus baru, opsional dengan mengaitkan sebuah tugas.
  void start([Task? task]) {
    _timer?.cancel();
    _activeTask = task;
    _setPhase(PomodoroPhase.focus);
    _isRunning = true;
    _lastTickAt = DateTime.now();
    _startTicker();
    notifyListeners();
  }

  // Menjeda timer yang sedang berjalan dan menghentikan ticker.
  void pause() {
    if (!_isRunning) return;
    tick();
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _lastTickAt = null;
    notifyListeners();
  }

  // Melanjutkan kembali timer yang sedang dijeda.
  void resume() {
    if (_isRunning || _phase == PomodoroPhase.idle) {
      return;
    }
    _isRunning = true;
    _lastTickAt = DateTime.now();
    _startTicker();
    notifyListeners();
  }

  // Menghentikan sesi Pomodoro dan mereset seluruh state ke idle.
  void stop() {
    _timer?.cancel();
    _timer = null;
    _phase = PomodoroPhase.idle;
    _remainingSeconds = 0;
    _totalSeconds = 0;
    _activeTask = null;
    _isRunning = false;
    _lastTickAt = null;
    notifyListeners();
  }

  // Melewati fase saat ini dan langsung berpindah ke fase berikutnya.
  void skip() {
    if (_phase == PomodoroPhase.idle) return;
    _advancePhase(completedNaturally: false);
    if (_isRunning) {
      _lastTickAt = DateTime.now();
    }
    notifyListeners();
  }

  // Memperbarui referensi tugas aktif yang sedang dikerjakan pada timer.
  void attachTask(Task? task) {
    if (task == null) {
      if (_activeTask != null) {
        _activeTask = null;
        notifyListeners();
      }
      return;
    }
    if (_activeTask?.id == task.id) {
      _activeTask = task;
    }
  }

  // Memperbarui sisa waktu setiap detik berdasarkan selisih waktu nyata.
  void tick() {
    if (!_isRunning || _phase == PomodoroPhase.idle) return;
    final now = DateTime.now();
    final last = _lastTickAt ?? now;
    final elapsed = now.difference(last).inSeconds;
    if (elapsed <= 0) return;

    _lastTickAt = last.add(Duration(seconds: elapsed));
    _remainingSeconds -= elapsed;

    if (_remainingSeconds <= 0) {
      _advancePhase(completedNaturally: true);
      if (_isRunning) {
        _lastTickAt = now;
      }
    }
    notifyListeners();
  }

  // Menjalankan timer periodik per detik untuk memicu pembaruan waktu.
  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  // Menentukan transisi fase fokus ke istirahat atau sebaliknya.
  void _advancePhase({required bool completedNaturally}) {
    if (_phase == PomodoroPhase.focus) {
      if (completedNaturally) {
        _completedSessions++;
        _pendingCompletedFocusTask = _activeTask;
        _focusCompletionSeq++;
      }
      final isLong = _completedSessions > 0 &&
          _completedSessions % sessionsPerLongBreak == 0 &&
          completedNaturally;
      _setPhase(isLong ? PomodoroPhase.longBreak : PomodoroPhase.shortBreak);
      return;
    }

    if (_phase == PomodoroPhase.shortBreak ||
        _phase == PomodoroPhase.longBreak) {
      _setPhase(PomodoroPhase.focus);
    }
  }

  // Mengatur fase baru beserta durasi awal dan sisa waktu timer.
  void _setPhase(PomodoroPhase next) {
    _phase = next;
    switch (next) {
      case PomodoroPhase.focus:
        _totalSeconds = focusDurationSeconds;
        break;
      case PomodoroPhase.shortBreak:
        _totalSeconds = shortBreakDurationSeconds;
        break;
      case PomodoroPhase.longBreak:
        _totalSeconds = longBreakDurationSeconds;
        break;
      case PomodoroPhase.idle:
        _totalSeconds = 0;
        break;
    }
    _remainingSeconds = _totalSeconds;
  }

  // Membatalkan timer aktif saat provider dibuang.
  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }
}
