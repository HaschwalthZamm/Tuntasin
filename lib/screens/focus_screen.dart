// Layar mode fokus Pomodoro lengkap dengan maskot kucing dan pilihan tugas.
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../providers/pomodoro_provider.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/cat_mascot.dart';
import '../widgets/duo_widgets.dart';

// Widget layar utama timer fokus Pomodoro.
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

// State layar fokus untuk melacak sesi selesai dan dialog konfirmasi.
class _FocusScreenState extends State<FocusScreen> {
  // Nomor urut sesi selesai yang sudah ditangani agar dialog tidak muncul ganda.
  int _handledCompletionSeq = 0;
  // Penanda apakah dialog konfirmasi selesai sedang terbuka.
  bool _dialogOpen = false;

  // Mengembalikan label teks bahasa Indonesia untuk fase Pomodoro saat ini.
  String _phaseLabel(PomodoroPhase phase) {
    switch (phase) {
      case PomodoroPhase.focus:
        return 'Fokus';
      case PomodoroPhase.shortBreak:
        return 'Istirahat Pendek';
      case PomodoroPhase.longBreak:
        return 'Istirahat Panjang';
      case PomodoroPhase.idle:
        return 'Siap Fokus';
    }
  }

  // Menentukan ekspresi maskot kucing sesuai fase Pomodoro.
  CatMascotMood _moodForPhase(PomodoroPhase phase) {
    switch (phase) {
      case PomodoroPhase.focus:
        return CatMascotMood.focus;
      case PomodoroPhase.shortBreak:
      case PomodoroPhase.longBreak:
        return CatMascotMood.relaxed;
      case PomodoroPhase.idle:
        return CatMascotMood.idle;
    }
  }

  // Menampilkan bottom sheet daftar tugas aktif untuk dipilih sebagai target fokus.
  Future<void> _showTaskPicker(BuildContext context) async {
    final taskProvider = context.read<TaskProvider>();
    final pomodoro = context.read<PomodoroProvider>();
    final activeTasks = taskProvider.filteredTasks
        .where((t) => !t.isCompleted)
        .toList();

    final selected = await showModalBottomSheet<Task>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480, maxHeight: 480),
          child: Container(
            decoration: BoxDecoration(
              color: AppTheme.cardColor(ctx),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(
                top: BorderSide(color: AppTheme.borderColor(ctx), width: 3),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 5,
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor(ctx),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const Gap(14),
                Text(
                  'Pilih Task Fokus',
                  style: AppTheme.headingStyle(ctx, fontSize: 20),
                ),
                const Gap(12),
                if (activeTasks.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'Tidak ada task aktif. Tambahkan task terlebih dahulu di tab Tasks.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.subtextColor(ctx),
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: activeTasks.length,
                      separatorBuilder: (_, _) => const Gap(8),
                      itemBuilder: (itemCtx, i) {
                        final t = activeTasks[i];
                        return InkWell(
                          onTap: () => Navigator.of(ctx).pop(t),
                          borderRadius: BorderRadius.circular(16),
                          child: DuoCard(
                            backgroundColor: AppTheme.inputColor(itemCtx),
                            borderColor: AppTheme.priorityColor(t.priority),
                            borderRadius: 16,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  AppTheme.priorityIcon(t.priority),
                                  size: 18,
                                  color: AppTheme.priorityTextColor(
                                    itemCtx,
                                    t.priority,
                                  ),
                                ),
                                const Gap(10),
                                Expanded(
                                  child: Text(
                                    t.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.textColor(itemCtx),
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.play_arrow_rounded,
                                  color: AppTheme.accentTextColor(itemCtx),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    if (selected != null && mounted) {
      pomodoro.start(selected);
    }
  }

  // Menampilkan dialog konfirmasi sebelum mengganti tugas fokus yang sedang berjalan.
  Future<void> _confirmChangeTask(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(ctx),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: AppTheme.borderColor(ctx), width: 2),
        ),
        title: Text(
          'Ganti Task Fokus?',
          textAlign: TextAlign.center,
          style: AppTheme.headingStyle(ctx, fontSize: 20),
        ),
        content: Text(
          'Sesi yang sedang berjalan akan dihentikan dan diganti dengan task baru.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppTheme.subtextColor(ctx)),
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
                  label: 'Ganti',
                  borderRadius: 14,
                  onPressed: () => Navigator.of(ctx).pop(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      await _showTaskPicker(context);
    }
  }

  // Menampilkan dialog konfirmasi untuk menghentikan dan mereset sesi Pomodoro.
  Future<void> _confirmStop(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.cardColor(ctx),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: AppTheme.borderColor(ctx), width: 2),
        ),
        title: Text(
          'Hentikan Sesi?',
          textAlign: TextAlign.center,
          style: AppTheme.headingStyle(ctx, fontSize: 20),
        ),
        content: Text(
          'Timer akan direset dan sesi belum selesai tidak dihitung.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppTheme.subtextColor(ctx)),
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
                  label: 'Stop',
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

    if (ok == true && context.mounted) {
      context.read<PomodoroProvider>().stop();
    }
  }

  // Menampilkan notifikasi dan dialog penanda selesai saat sesi fokus berakhir.
  Future<void> _handleFocusCompleted(Task? finishedTask) async {
    if (!mounted || _dialogOpen) return;
    _dialogOpen = true;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Sesi fokus selesai!'),
          backgroundColor: AppTheme.mintSageDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );

    if (finishedTask != null && !finishedTask.isCompleted) {
      final markDone = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppTheme.cardColor(ctx),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: AppTheme.borderColor(ctx), width: 2),
          ),
          title: Text(
            'Tandai task sebagai selesai?',
            textAlign: TextAlign.center,
            style: AppTheme.headingStyle(ctx, fontSize: 19),
          ),
          content: Text(
            finishedTask.title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppTheme.subtextColor(ctx),
            ),
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: DuoButton(
                    label: 'Nanti',
                    isPrimary: false,
                    borderRadius: 14,
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ),
                const Gap(10),
                Expanded(
                  child: DuoButton(
                    label: 'Ya',
                    borderRadius: 14,
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      );

      if (markDone == true && mounted) {
        final taskProvider = context.read<TaskProvider>();
        final latestIdx =
            taskProvider.tasks.indexWhere((t) => t.id == finishedTask.id);
        if (latestIdx != -1 && !taskProvider.tasks[latestIdx].isCompleted) {
          await taskProvider.toggleTask(finishedTask.id);
        }
      }
    }

    _dialogOpen = false;
  }

  // Membangun tampilan layar Pomodoro dalam mode siap atau aktif.
  @override
  Widget build(BuildContext context) {
    final pomodoro = context.watch<PomodoroProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final isDark = AppTheme.isDark(context);

    // Sinkronkan activeTask dengan daftar tugas terbaru; lepas jika tugas dihapus agar timer tetap berjalan.
    final active = pomodoro.activeTask;
    if (active != null) {
      final matchIdx = taskProvider.tasks.indexWhere((t) => t.id == active.id);
      if (matchIdx == -1) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) pomodoro.attachTask(null);
        });
      } else if (taskProvider.tasks[matchIdx] != active) {
        final updated = taskProvider.tasks[matchIdx];
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) pomodoro.attachTask(updated);
        });
      }
    }

    // Memicu dialog penyelesaian jika ada sesi fokus yang baru saja rampung.
    if (pomodoro.focusCompletionSeq != _handledCompletionSeq) {
      _handledCompletionSeq = pomodoro.focusCompletionSeq;
      final finishedTask = pomodoro.consumeFocusCompletion();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleFocusCompleted(finishedTask);
      });
    }

    return Scaffold(
      backgroundColor: isDark ? AppTheme.bgColor(context) : AppTheme.mintSage,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Mint Sage
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MODE POMODORO',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                          color: isDark
                              ? AppTheme.subtextColor(context)
                              : Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                      Text(
                        'Timer Fokus',
                        style: TextStyle(
                          fontFamily: AppTheme.displayFontFamily,
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppTheme.textColor(context)
                              : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),

                // Rounded Top Sheet
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.cardColor(context),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(32),
                      ),
                      border: Border(
                        top: BorderSide(
                          color: AppTheme.borderColor(context),
                          width: 4,
                        ),
                      ),
                    ),
                    child: !pomodoro.hasActiveSession
                        ? _buildIdleState(
                            context,
                            hasActiveTasks: taskProvider.activeTasks > 0,
                          )
                        : _buildActiveSession(context, pomodoro),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Membangun tampilan awal sebelum sesi Pomodoro dimulai.
  Widget _buildIdleState(
    BuildContext context, {
    required bool hasActiveTasks,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Maskot kucing dalam mode santai beserta tombol mulai fokus.
            const CatMascot(
              size: 165,
              mood: CatMascotMood.idle,
              bobbing: true,
            ),
            const Gap(18),
            Text(
              'Siap mulai sesi fokus',
              textAlign: TextAlign.center,
              style: AppTheme.headingStyle(context, fontSize: 20),
            ),
            const Gap(6),
            Text(
              'Sesi fokus 25 menit dengan jeda istirahat teratur.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.subtextColor(context),
              ),
            ),
            const Gap(20),
            SizedBox(
              width: 210,
              child: DuoButton(
                label: 'Mulai Fokus',
                borderRadius: 16,
                leading: const Icon(
                  Icons.play_arrow_rounded,
                  size: 22,
                  color: Colors.white,
                ),
                onPressed: () => context.read<PomodoroProvider>().start(),
              ),
            ),
            // Tombol opsional untuk memilih tugas yang akan difokuskan.
            if (hasActiveTasks) ...[
              const Gap(10),
              TextButton.icon(
                onPressed: () => _showTaskPicker(context),
                icon: Icon(
                  Icons.task_alt_rounded,
                  size: 18,
                  color: AppTheme.accentTextColor(context),
                ),
                label: Text(
                  'Pilih task (opsional)',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.accentTextColor(context),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Membangun tampilan sesi Pomodoro yang sedang berjalan atau dijeda.
  Widget _buildActiveSession(BuildContext context, PomodoroProvider pomodoro) {
    final activeTask = pomodoro.activeTask;
    final isFocus = pomodoro.isFocus;
    final ringColor =
        isFocus ? AppTheme.mintSageDark : AppTheme.priorityYellow;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (activeTask != null) ...[
            // Task aktif (tap untuk ganti)
            InkWell(
              onTap: () => _confirmChangeTask(context),
              borderRadius: BorderRadius.circular(18),
              child: DuoCard(
                backgroundColor: AppTheme.inputColor(context),
                borderColor: AppTheme.priorityColor(activeTask.priority),
                borderRadius: 18,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.task_alt_rounded,
                      size: 20,
                      color: AppTheme.accentTextColor(context),
                    ),
                    const Gap(10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            activeTask.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textColor(context),
                            ),
                          ),
                          const Gap(2),
                          Text(
                            'Ketuk untuk ganti task',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.subtextColor(context),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.swap_horiz_rounded,
                      color: AppTheme.subtextColor(context),
                    ),
                  ],
                ),
              ),
            ),
            const Gap(14),
          ],

          // Maskot state-aware
          Center(
            child: CatMascot(
              size: 138,
              mood: _moodForPhase(pomodoro.phase),
            ),
          ),
          const Gap(10),

          // Ring progress + waktu mm:ss
          Center(
            child: SizedBox(
              width: 196,
              height: 196,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CustomPaint(
                    size: const Size(196, 196),
                    painter: _PomodoroRingPainter(
                      progress: pomodoro.progress,
                      trackColor: AppTheme.sectionColor(context),
                      progressColor: ringColor,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: ringColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          _phaseLabel(pomodoro.phase),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: isFocus
                                ? AppTheme.accentTextColor(context)
                                : AppTheme.priorityTextColor(context, 1),
                          ),
                        ),
                      ),
                      const Gap(6),
                      Text(
                        pomodoro.formattedTime,
                        style: TextStyle(
                          fontFamily: AppTheme.displayFontFamily,
                          fontSize: 40,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textColor(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Gap(18),

          // Kontrol tombol
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DuoButton(
                  label: pomodoro.isRunning
                      ? 'Jeda'
                      : (pomodoro.progress > 0 ? 'Lanjut' : 'Mulai'),
                  borderRadius: 16,
                  leading: Icon(
                    pomodoro.isRunning
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed:
                      pomodoro.isRunning ? pomodoro.pause : pomodoro.resume,
                ),
              ),
              const Gap(10),
              Expanded(
                child: DuoButton(
                  label: 'Lewati',
                  isPrimary: false,
                  borderRadius: 16,
                  onPressed: pomodoro.skip,
                ),
              ),
            ],
          ),
          const Gap(10),
          // Tombol untuk menghentikan sesi Pomodoro sepenuhnya.
          Center(
            child: TextButton.icon(
              onPressed: () => _confirmStop(context),
              icon: Icon(
                Icons.stop_circle_outlined,
                size: 18,
                color: AppTheme.priorityTextColor(context, 3),
              ),
              label: Text(
                'Stop Sesi',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.priorityTextColor(context, 3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// CustomPainter untuk menggambar lingkaran progres timer Pomodoro.
class _PomodoroRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  const _PomodoroRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  // Menggambar lingkaran latar dan busur progres sesuai persentase waktu.
  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 14.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;
    final arcPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arcPaint,
    );
  }

  // Menentukan apakah ring perlu digambar ulang saat progres atau warna berubah.
  @override
  bool shouldRepaint(covariant _PomodoroRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}
