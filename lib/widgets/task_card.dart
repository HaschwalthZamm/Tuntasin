// Modul widget kartu tugas dengan aksi geser (swipe), animasi centang, badge status, dan metadata waktu.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../providers/pomodoro_provider.dart';
import '../providers/task_provider.dart';
import '../screens/add_task_screen.dart';
import '../screens/main_nav_screen.dart';
import '../theme/app_theme.dart';
import 'duo_widgets.dart';

// Kartu tugas interaktif yang menampilkan prioritas, status selesai, jadwal, dan aksi cepat.
class TaskCard extends StatefulWidget {
  final Task task;

  const TaskCard({super.key, required this.task});

  // Membuat state animasi perayaan untuk kartu tugas.
  @override
  State<TaskCard> createState() => _TaskCardState();
}

// Mengelola animasi centang, status terlambat, serta aksi fokus, edit, dan hapus tugas.
class _TaskCardState extends State<TaskCard> with SingleTickerProviderStateMixin {
  // Controller animasi perayaan saat tugas ditandai selesai.
  late final AnimationController _celebrateCtrl;
  // Animasi skala membesar-mengecil untuk lingkaran centang.
  late final Animation<double> _checkScaleAnim;

  // Akses singkat ke data tugas pada widget.
  Task get task => widget.task;

  // Mengatur controller dan kurva animasi skala tombol centang.
  @override
  void initState() {
    super.initState();
    _celebrateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _checkScaleAnim = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.18)
            .chain(CurveTween(curve: Curves.easeOutCubic)),
        weight: 45,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.18, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOutCubic)),
        weight: 55,
      ),
    ]).animate(_celebrateCtrl);
  }

  // Memicu animasi burst saat status tugas berubah menjadi selesai.
  @override
  void didUpdateWidget(covariant TaskCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.task.isCompleted && widget.task.isCompleted) {
      if (!MediaQuery.disableAnimationsOf(context)) {
        _celebrateCtrl.forward(from: 0);
      }
    } else if (oldWidget.task.isCompleted && !widget.task.isCompleted) {
      _celebrateCtrl.reset();
    }
  }

  // Membuang controller animasi saat kartu tidak lagi dipakai.
  @override
  void dispose() {
    _celebrateCtrl.dispose();
    super.dispose();
  }

  // Menentukan apakah tugas belum selesai dan sudah melewati tenggat waktu.
  bool get _isOverdue {
    if (task.isCompleted || task.dueDate == null) return false;
    return task.dueDate!.isBefore(DateTime.now());
  }

  // Menghapus tugas dan menampilkan SnackBar dengan opsi urungkan (undo).
  Future<void> _deleteWithUndo(BuildContext context) async {
    final tp = context.read<TaskProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await tp.deleteTask(task.id);
    if (!ok) {
      if (context.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(tp.error ?? 'Gagal menghapus tugas.'),
            backgroundColor: AppTheme.priorityRed,
          ),
        );
      }
      return;
    }

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Task dihapus'),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          action: SnackBarAction(
            label: 'Urungkan',
            textColor: AppTheme.mintSageLight,
            onPressed: () => tp.addTaskWithId(task),
          ),
        ),
      );
  }

  // Mengonversi kode pengulangan tugas menjadi label bahasa Indonesia.
  String _recurrenceLabel(String recurrence) {
    switch (recurrence) {
      case 'daily':
        return 'Harian';
      case 'weekly':
        return 'Mingguan';
      case 'monthly':
        return 'Bulanan';
      default:
        return '';
    }
  }

  // Memulai sesi timer Pomodoro untuk tugas ini dan membuka tab Fokus.
  void _startFocus(BuildContext context) {
    if (task.isCompleted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text('Task sudah selesai'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
      return;
    }
    context.read<PomodoroProvider>().start(task);
    MainNavScreen.openFocusTab();
  }

  // Membuka bottom sheet untuk menyunting detail tugas.
  void _openEdit(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTaskScreen(task: task),
    );
  }

  // Memformat tanggal tenggat menjadi Hari ini, Besok, atau tanggal kalender.
  String _formatDueDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final target = DateTime(date.year, date.month, date.day);

    if (target == today) return 'Hari ini';
    if (target == tomorrow) return 'Besok';
    return DateFormat('d MMM yyyy', 'id').format(date);
  }

  // Membangun kartu tugas lengkap dengan panel aksi geser, checkbox, badge, dan tombol opsi.
  @override
  Widget build(BuildContext context) {
    final priorityColor = AppTheme.priorityColor(task.priority);
    final priorityText = AppTheme.priorityTextColor(context, task.priority);
    final cardBg = AppTheme.priorityCardBg(context, task.priority);
    final isOverdue = _isOverdue;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Slidable(
        key: ValueKey(task.id),
        // Panel aksi geser ke kiri (Fokus, Edit, Hapus).
        endActionPane: ActionPane(
          motion: const DrawerMotion(),
          extentRatio: 0.72,
          children: [
            _CardActionButton(
              leftGap: 8,
              label: 'Fokus',
              icon: Icons.timer_outlined,
              backgroundColor: AppTheme.mintSageDark,
              borderColor: const Color(0xFF1E5C55),
              foregroundColor: Colors.white,
              onPressed: () => _startFocus(context),
            ),
            _CardActionButton(
              leftGap: 6,
              label: 'Edit',
              icon: Icons.edit_rounded,
              backgroundColor: AppTheme.cardColor(context),
              borderColor: AppTheme.borderColor(context),
              foregroundColor: AppTheme.accentTextColor(context),
              onPressed: () => _openEdit(context),
            ),
            _CardActionButton(
              leftGap: 6,
              label: 'Hapus',
              icon: Icons.delete_outline_rounded,
              backgroundColor: const Color(0xFFC93B3B),
              borderColor: const Color(0xFF922424),
              foregroundColor: Colors.white,
              onPressed: () => _deleteWithUndo(context),
            ),
          ],
        ),
        child: Builder(
          builder: (slidableCtx) {
            // Kontainer kartu tugas yang membuka modal edit saat diketuk.
            return InkWell(
              onTap: () => _openEdit(context),
              borderRadius: BorderRadius.circular(18),
              child: DuoCard(
                backgroundColor: cardBg,
                borderColor: priorityColor,
                borderRadius: 18,
                padding: const EdgeInsets.fromLTRB(6, 10, 8, 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Tombol Lingkaran Kiri 44x44 untuk centang selesai + burst animasi
                    Semantics(
                      button: true,
                      checked: task.isCompleted,
                      label: task.isCompleted
                          ? 'Tandai "${task.title}" belum selesai'
                          : 'Tandai "${task.title}" selesai',
                      child: InkWell(
                        onTap: () async {
                          final tp = context.read<TaskProvider>();
                          final ok = await tp.toggleTask(task.id);
                          if (!ok && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  tp.error ?? 'Gagal mengubah status tugas.',
                                ),
                                backgroundColor: AppTheme.priorityRed,
                              ),
                            );
                          }
                        },
                        borderRadius: BorderRadius.circular(22),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Stack(
                            alignment: Alignment.center,
                            clipBehavior: Clip.none,
                            children: [
                              AnimatedBuilder(
                                animation: _celebrateCtrl,
                                builder: (context, _) {
                                  final v = _celebrateCtrl.value;
                                  if (v == 0 || v == 1) {
                                    return const SizedBox.shrink();
                                  }
                                  return CustomPaint(
                                    size: const Size(44, 44),
                                    painter: _SparkleBurstPainter(
                                      progress:
                                          Curves.easeOutCubic.transform(v),
                                    ),
                                  );
                                },
                              ),
                              ScaleTransition(
                                scale: _checkScaleAnim,
                                child: Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: task.isCompleted
                                        ? AppTheme.priorityGreen
                                        : (AppTheme.isDark(context)
                                            ? AppTheme.cardColor(context)
                                            : Colors.white
                                                .withValues(alpha: 0.9)),
                                    border: Border.all(
                                      color: task.isCompleted
                                          ? const Color(0xFF246B4C)
                                          : AppTheme.borderColor(context),
                                      width: 2,
                                    ),
                                  ),
                                  child: AnimatedSwitcher(
                                    duration:
                                        const Duration(milliseconds: 200),
                                    switchInCurve: Curves.easeOutBack,
                                    switchOutCurve: Curves.easeIn,
                                    transitionBuilder: (child, anim) =>
                                        ScaleTransition(
                                      scale: anim,
                                      child: child,
                                    ),
                                    child: task.isCompleted
                                        ? const Icon(
                                            Icons.check_rounded,
                                            key: ValueKey('checked'),
                                            size: 16,
                                            color: Colors.white,
                                          )
                                        : const SizedBox.shrink(
                                            key: ValueKey('unchecked'),
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Gap(4),
                    // Bagian isi kartu: deretan badge, judul, deskripsi, dan metadata jadwal.
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Deretan badge prioritas, pengulangan, status selesai, dan terlambat.
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.isDark(context)
                                        ? AppTheme.cardColor(context)
                                            .withValues(alpha: 0.9)
                                        : Colors.white.withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: priorityColor,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const Gap(5),
                                      Text(
                                        AppTheme.priorityLabel(task.priority),
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: priorityText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (task.recurrence != 'none')
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.sectionColor(context),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.repeat_rounded,
                                          size: 11,
                                          color: AppTheme.accentTextColor(
                                            context,
                                          ),
                                        ),
                                        const Gap(3),
                                        Text(
                                          _recurrenceLabel(task.recurrence),
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.accentTextColor(
                                              context,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (task.isCompleted)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.priorityGreen,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: const Text(
                                      'SELESAI',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                if (isOverdue)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.priorityRed,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: const Text(
                                      'TERLAMBAT',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const Gap(6),
                            // Judul tugas dengan coretan otomatis jika sudah selesai.
                            Text(
                              task.title,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                height: 1.3,
                                decoration: task.isCompleted
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                                color: task.isCompleted
                                    ? AppTheme.subtextColor(context)
                                    : AppTheme.textColor(context),
                              ),
                            ),
                            // Cuplikan deskripsi tugas maksimal dua baris jika tersedia.
                            if (task.description != null &&
                                task.description!.trim().isNotEmpty) ...[
                              const Gap(3),
                              Text(
                                task.description!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.subtextColor(context),
                                  decoration: task.isCompleted
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                            ],
                            const Gap(8),
                            // Metadata tanggal tenggat dan jam pengingat tugas.
                            Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.calendar_today_rounded,
                                      size: 13,
                                      color: AppTheme.subtextColor(context),
                                    ),
                                    const Gap(4),
                                    Text(
                                      task.dueDate != null
                                          ? _formatDueDate(task.dueDate!)
                                          : 'Tanpa tanggal',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.subtextColor(context),
                                      ),
                                    ),
                                  ],
                                ),
                                if (task.dueTimeString != null)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.access_time_rounded,
                                        size: 13,
                                        color: AppTheme.subtextColor(context),
                                      ),
                                      const Gap(4),
                                      Text(
                                        task.dueTimeString!,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.subtextColor(context),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Tombol menu titik tiga untuk membuka atau menutup panel aksi geser.
                    IconButton(
                      tooltip: 'Opsi tugas',
                      onPressed: () {
                        final controller = Slidable.of(slidableCtx);
                        if (controller != null) {
                          if (controller.actionPaneType.value ==
                              ActionPaneType.end) {
                            controller.close();
                          } else {
                            controller.openEndActionPane();
                          }
                        }
                      },
                      style: IconButton.styleFrom(
                        minimumSize: const Size(36, 36),
                        foregroundColor: AppTheme.subtextColor(context),
                      ),
                      icon: const Icon(Icons.more_vert_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

// Tombol aksi bergaya taktil di dalam panel geser kartu tugas.
class _CardActionButton extends StatelessWidget {
  final double leftGap;
  final String label;
  final IconData icon;
  final Color backgroundColor;
  final Color borderColor;
  final Color foregroundColor;
  final VoidCallback onPressed;

  const _CardActionButton({
    required this.leftGap,
    required this.label,
    required this.icon,
    required this.backgroundColor,
    required this.borderColor,
    required this.foregroundColor,
    required this.onPressed,
  });

  // Membangun tombol aksi dengan ikon, label, dan penutupan otomatis panel geser.
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: EdgeInsets.only(left: leftGap),
        child: Semantics(
          button: true,
          label: label,
          child: Container(
            padding: const EdgeInsets.only(bottom: 3),
            decoration: BoxDecoration(
              color: borderColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Material(
              color: backgroundColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: borderColor, width: 2),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  Slidable.of(context)?.close();
                  onPressed();
                },
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 20, color: foregroundColor),
                        const Gap(4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: foregroundColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Pelukis kanvas efek cincin dan percikan partikel saat tugas selesai dicentang.
class _SparkleBurstPainter extends CustomPainter {
  final double progress;

  const _SparkleBurstPainter({required this.progress});

  // Menggambar lingkaran gelombang dan 6 titik percikan hijau yang memudar.
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    if (opacity <= 0) return;

    final ringPaint = Paint()
      ..color = AppTheme.priorityGreen.withValues(alpha: opacity * 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * (1.0 - progress * 0.5);
    canvas.drawCircle(center, 13 + progress * 11, ringPaint);

    final dotPaint = Paint()
      ..color = AppTheme.priorityGreen.withValues(alpha: opacity);
    for (int i = 0; i < 6; i++) {
      final angle = (i * math.pi / 3) - math.pi / 6;
      final radius = 14 + progress * 12;
      final pos = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      canvas.drawCircle(pos, 2.6 * (1.0 - progress * 0.45), dotPaint);
    }
  }

  // Menggambar ulang efek percikan selama nilai progres animasi berubah.
  @override
  bool shouldRepaint(covariant _SparkleBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
