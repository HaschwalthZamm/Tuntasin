// Model data tugas (Task) beserta serialisasi Firestore dan helper properti.
import 'package:cloud_firestore/cloud_firestore.dart';

// Representasi entitas tugas pengguna lengkap dengan prioritas, jadwal, dan pengulangan.
class Task {
  // Properti utama identitas, isi, status, dan jadwal tugas.
  final String id;
  final String userId;
  final String title;
  final String? description;
  final bool isCompleted;

  /// Priority: 0=Rendah, 1=Mendesak, 2=Penting, 3=Kritis
  final int priority;
  final DateTime? dueDate;

  /// Menit sejak tengah malam (contoh: 09:30 -> 570)
  final int? dueTimeMinutes;

  /// Pengulangan: 'none' | 'daily' | 'weekly' | 'monthly'
  final String recurrence;
  final DateTime createdAt;
  final DateTime updatedAt;

  // Konstruktor untuk membuat instance Task baru.
  Task({
    required this.id,
    required this.userId,
    required this.title,
    this.description,
    this.isCompleted = false,
    this.priority = 0,
    this.dueDate,
    this.dueTimeMinutes,
    this.recurrence = 'none',
    required this.createdAt,
    required this.updatedAt,
  });

  // Membuat objek Task dari dokumen snapshot Firestore.
  factory Task.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final rawRecurrence = data['recurrence'] as String?;
    return Task(
      id: doc.id,
      userId: (data['user_id'] as String?) ?? '',
      title: (data['title'] as String?) ?? '',
      description: data['description'] as String?,
      isCompleted: (data['is_completed'] as bool?) ?? false,
      priority: (data['priority'] as num?)?.toInt() ?? 0,
      dueDate: _parseDate(data['due_date']),
      dueTimeMinutes: (data['due_time_minutes'] as num?)?.toInt(),
      recurrence: (rawRecurrence != null && rawRecurrence.isNotEmpty)
          ? rawRecurrence
          : 'none',
      createdAt: _parseDate(data['created_at']) ?? DateTime.now(),
      updatedAt: _parseDate(data['updated_at']) ?? DateTime.now(),
    );
  }

  // Mengonversi nilai tanggal dinamis (Timestamp, DateTime, atau String) ke DateTime.
  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  // Mengubah objek Task menjadi Map untuk disimpan ke Firestore.
  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'title': title,
      'description': description,
      'is_completed': isCompleted,
      'priority': priority,
      'due_date': dueDate != null ? Timestamp.fromDate(dueDate!) : null,
      'due_time_minutes': dueTimeMinutes,
      'recurrence': recurrence,
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': Timestamp.fromDate(updatedAt),
    };
  }

  // Membuat salinan Task dengan sebagian properti yang diperbarui.
  Task copyWith({
    String? title,
    String? description,
    bool? isCompleted,
    int? priority,
    DateTime? dueDate,
    int? dueTimeMinutes,
    String? recurrence,
    bool clearDueDate = false,
    bool clearDueTime = false,
  }) {
    return Task(
      id: id,
      userId: userId,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      priority: priority ?? this.priority,
      dueDate: clearDueDate ? null : (dueDate ?? this.dueDate),
      dueTimeMinutes:
          clearDueTime ? null : (dueTimeMinutes ?? this.dueTimeMinutes),
      recurrence: recurrence ?? this.recurrence,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }

  // Memformat waktu jatuh tempo menjadi string jam:menit (HH:mm).
  String? get dueTimeString {
    if (dueTimeMinutes == null) return null;
    final h = (dueTimeMinutes! ~/ 60).toString().padLeft(2, '0');
    final m = (dueTimeMinutes! % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }
}