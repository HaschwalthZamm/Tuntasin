// Layar bottom sheet untuk menambah atau mengedit tugas.
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../models/task.dart';
import '../providers/auth_provider.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/duo_widgets.dart';

// Widget modal form untuk membuat tugas baru atau mengubah tugas yang ada.
class AddTaskScreen extends StatefulWidget {
  final Task? task;
  final DateTime? initialDate;

  const AddTaskScreen({super.key, this.task, this.initialDate});

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

// State form tambah/edit tugas.
class _AddTaskScreenState extends State<AddTaskScreen> {
  // Kunci validasi form tugas.
  final _formKey = GlobalKey<FormState>();
  // Kontroler input judul tugas.
  late final TextEditingController _titleCtrl;
  // Kontroler input catatan/deskripsi tugas.
  late final TextEditingController _descCtrl;

  // Tingkat prioritas tugas yang dipilih (0-3).
  late int _priority;
  // Pola pengulangan tugas ('none', 'daily', 'weekly', 'monthly').
  late String _recurrence;
  // Tanggal tenggat tugas yang dipilih.
  DateTime? _selectedDate;
  // Jam tenggat tugas yang dipilih.
  TimeOfDay? _selectedTime;
  // Status loading saat menyimpan tugas.
  bool _isSaving = false;

  // Penanda apakah layar sedang dalam mode edit tugas.
  bool get _isEditing => widget.task != null;

  // Inisialisasi controller dan nilai awal dari tugas atau tanggal bawaan.
  @override
  void initState() {
    super.initState();
    final t = widget.task;
    _titleCtrl = TextEditingController(text: t?.title ?? '');
    _descCtrl = TextEditingController(text: t?.description ?? '');
    _priority = t?.priority ?? 0;
    _recurrence = t?.recurrence ?? 'none';
    _selectedDate = t?.dueDate ?? widget.initialDate;
    if (t?.dueTimeMinutes != null) {
      _selectedTime = TimeOfDay(
        hour: t!.dueTimeMinutes! ~/ 60,
        minute: t.dueTimeMinutes! % 60,
      );
    }
  }

  // Membersihkan controller input saat widget dihapus.
  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  // Membuka dialog pemilih tanggal tenggat tugas.
  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
                primary: AppTheme.mintSageDark,
              ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  // Membuka dialog pemilih jam tenggat tugas.
  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: Theme.of(ctx).colorScheme.copyWith(
                primary: AppTheme.mintSageDark,
              ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
        _selectedDate ??= DateTime.now();
      });
    }
  }

  // Menampilkan dialog konfirmasi lalu menghapus tugas.
  Future<void> _deleteTask() async {
    final task = widget.task;
    if (task == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(ctx),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: AppTheme.borderColor(ctx), width: 2),
        ),
        title: Text(
          'Hapus Tugas?',
          textAlign: TextAlign.center,
          style: AppTheme.headingStyle(ctx, fontSize: 20),
        ),
        content: Text(
          'Tugas "${task.title}" akan dihapus secara permanen.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.subtextColor(ctx), fontSize: 13.5),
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
                child: DuoButton(
                  label: 'Hapus',
                  isDestructive: true,
                  borderRadius: 14,
                  onPressed: () => Navigator.of(ctx).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final taskProvider = context.read<TaskProvider>();
      final ok = await taskProvider.deleteTask(task.id);
      if (!mounted) return;
      if (ok) {
        Navigator.of(context).pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(taskProvider.error ?? 'Gagal menghapus tugas.'),
            backgroundColor: AppTheme.priorityRed,
          ),
        );
      }
    }
  }

  // Memvalidasi form lalu menyimpan tugas baru atau pembaruan tugas.
  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    final taskProvider = context.read<TaskProvider>();
    final authProvider = context.read<AuthProvider>();

    DateTime? finalDueDate;
    int? finalDueMinutes;

    if (_selectedDate != null) {
      if (_selectedTime != null) {
        finalDueDate = DateTime(
          _selectedDate!.year,
          _selectedDate!.month,
          _selectedDate!.day,
          _selectedTime!.hour,
          _selectedTime!.minute,
        );
        finalDueMinutes = _selectedTime!.hour * 60 + _selectedTime!.minute;
      } else {
        finalDueDate = DateTime(
          _selectedDate!.year,
          _selectedDate!.month,
          _selectedDate!.day,
          23,
          59,
        );
      }
    }

    final desc = _descCtrl.text.trim();

    bool ok;
    if (_isEditing) {
      final updated = widget.task!.copyWith(
        title: _titleCtrl.text.trim(),
        description: desc.isEmpty ? null : desc,
        priority: _priority,
        dueDate: finalDueDate,
        dueTimeMinutes: finalDueMinutes,
        recurrence: _recurrence,
        clearDueDate: finalDueDate == null,
        clearDueTime: finalDueMinutes == null,
      );
      ok = await taskProvider.updateTask(updated);
    } else {
      final uid = authProvider.firebaseUser?.uid ?? '';
      final now = DateTime.now();
      final newTask = Task(
        id: const Uuid().v4(),
        userId: uid,
        title: _titleCtrl.text.trim(),
        description: desc.isEmpty ? null : desc,
        priority: _priority,
        dueDate: finalDueDate,
        dueTimeMinutes: finalDueMinutes,
        recurrence: _recurrence,
        createdAt: now,
        updatedAt: now,
      );
      ok = await taskProvider.addTask(newTask);
    }

    if (!mounted) return;
    setState(() => _isSaving = false);
    if (ok) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(taskProvider.error ?? 'Gagal menyimpan tugas.'),
          backgroundColor: AppTheme.priorityRed,
        ),
      );
    }
  }

  // Membangun tampilan modal form tambah/edit tugas.
  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Container(
          decoration: BoxDecoration(
            color: AppTheme.cardColor(context),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            border: Border(
              top: BorderSide(color: AppTheme.borderColor(context), width: 4),
            ),
          ),
          padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + bottomInset),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Indikator garis seret (drag handle) di bagian atas sheet.
                  Center(
                    child: Container(
                      width: 44,
                      height: 6,
                      decoration: BoxDecoration(
                        color: AppTheme.borderColor(context),
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const Gap(14),
                  // Header judul form beserta tombol hapus dan tutup.
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isEditing ? 'Edit Tugas' : 'Tugas Baru',
                          style: AppTheme.headingStyle(context, fontSize: 24),
                        ),
                      ),
                      if (_isEditing)
                        IconButton(
                          tooltip: 'Hapus tugas',
                          onPressed: _isSaving ? null : _deleteTask,
                          style: IconButton.styleFrom(
                            minimumSize: const Size(40, 40),
                            foregroundColor: AppTheme.priorityTextColor(context, 3),
                          ),
                          icon: const Icon(Icons.delete_outline_rounded),
                        ),
                      IconButton(
                        tooltip: 'Tutup Form Tugas',
                        onPressed: () => Navigator.of(context).pop(),
                        style: IconButton.styleFrom(
                          minimumSize: const Size(40, 40),
                          foregroundColor: AppTheme.subtextColor(context),
                        ),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const Gap(14),
                  // Input judul tugas yang wajib diisi.
                  TextFormField(
                    controller: _titleCtrl,
                    autofocus: !_isEditing,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Judul Tugas *',
                      hintText: 'Apa yang perlu diselesaikan?',
                      prefixIcon: Icon(Icons.check_circle_outline_rounded),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Judul tugas wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const Gap(14),
                  // Input catatan atau deskripsi opsional tugas.
                  TextFormField(
                    controller: _descCtrl,
                    maxLines: 3,
                    minLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      hintText: 'Tambahkan detail atau catatan...',
                      alignLabelWithHint: true,
                      prefixIcon: Padding(
                        padding: EdgeInsets.only(bottom: 24),
                        child: Icon(Icons.notes_rounded),
                      ),
                    ),
                  ),
                  const Gap(18),
                  // Pemilih tingkat prioritas tugas (4 pilihan).
                  Text(
                    'Prioritas',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textColor(context),
                    ),
                  ),
                  const Gap(8),
                  Row(
                    children: List.generate(4, (i) {
                      final selected = _priority == i;
                      final indicatorColor = AppTheme.priorityColor(i);
                      final labelColor = AppTheme.priorityTextColor(context, i);
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: i < 3 ? 8 : 0),
                          child: InkWell(
                            onTap: () => setState(() => _priority = i),
                            borderRadius: BorderRadius.circular(16),
                            child: DuoCard(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              borderRadius: 16,
                              backgroundColor: selected
                                  ? AppTheme.priorityCardBg(context, i)
                                  : AppTheme.inputColor(context),
                              borderColor: selected
                                  ? indicatorColor
                                  : AppTheme.borderColor(context),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    AppTheme.priorityIcon(i),
                                    size: 18,
                                    color: selected
                                        ? labelColor
                                        : AppTheme.subtextColor(context),
                                  ),
                                  const Gap(4),
                                  Text(
                                    AppTheme.priorityLabel(i),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: selected
                                          ? labelColor
                                          : AppTheme.subtextColor(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                  const Gap(18),
                  // Pemilih pola pengulangan jadwal tugas.
                  Text(
                    'Ulangi',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textColor(context),
                    ),
                  ),
                  const Gap(8),
                  SegmentedButton<String>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: 'none', label: Text('Tidak')),
                      ButtonSegment(value: 'daily', label: Text('Harian')),
                      ButtonSegment(value: 'weekly', label: Text('Mingguan')),
                      ButtonSegment(value: 'monthly', label: Text('Bulanan')),
                    ],
                    selected: {_recurrence},
                    onSelectionChanged: (s) =>
                        setState(() => _recurrence = s.first),
                  ),
                  const Gap(18),
                  // Pemilih tanggal dan jam tenggat tugas.
                  Text(
                    'Jadwal & Tenggat',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textColor(context),
                    ),
                  ),
                  const Gap(8),
                  Row(
                    children: [
                      Expanded(
                        child: _PickerTile(
                          icon: Icons.calendar_today_rounded,
                          label: _selectedDate == null
                              ? 'Pilih Tanggal'
                              : DateFormat('d MMM yyyy', 'id')
                                  .format(_selectedDate!),
                          isSet: _selectedDate != null,
                          onTap: _pickDate,
                          onClear: _selectedDate == null
                              ? null
                              : () => setState(() {
                                    _selectedDate = null;
                                    _selectedTime = null;
                                  }),
                        ),
                      ),
                      const Gap(10),
                      Expanded(
                        child: _PickerTile(
                          icon: Icons.access_time_rounded,
                          label: _selectedTime == null
                              ? 'Pilih Jam'
                              : '${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}',
                          isSet: _selectedTime != null,
                          onTap: _pickTime,
                          onClear: _selectedTime == null
                              ? null
                              : () => setState(() => _selectedTime = null),
                        ),
                      ),
                    ],
                  ),
                  const Gap(22),
                  // Tombol utama untuk menyimpan tugas.
                  DuoButton(
                    label: _isEditing ? 'Simpan Perubahan' : 'Simpan Tugas',
                    borderRadius: 16,
                    isLoading: _isSaving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Kartu tombol pemilih tanggal atau jam dengan tombol reset opsional.
class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSet;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _PickerTile({
    required this.icon,
    required this.label,
    required this.isSet,
    required this.onTap,
    this.onClear,
  });

  // Membangun tampilan kartu pemilih tanggal/jam.
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.inputColor(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSet
                ? AppTheme.accentTextColor(context)
                : AppTheme.borderColor(context),
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 16,
              color: isSet
                  ? AppTheme.accentTextColor(context)
                  : AppTheme.subtextColor(context),
            ),
            const Gap(8),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSet
                      ? AppTheme.textColor(context)
                      : AppTheme.subtextColor(context),
                ),
              ),
            ),
            if (onClear != null)
              GestureDetector(
                onTap: onClear,
                child: Icon(
                  Icons.close_rounded,
                  size: 16,
                  color: AppTheme.subtextColor(context),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
