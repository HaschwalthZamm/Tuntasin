import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:gap/gap.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/task.dart';
import '../providers/task_provider.dart';
import '../screens/add_task_screen.dart';
import '../theme/app_theme.dart';
import 'duo_widgets.dart';

class TaskCard extends StatelessWidget {
  final Task task;

  const TaskCard({super.key, required this.task});

  bool get _isOverdue {
    if (task.isCompleted || task.dueDate == null) return false;
    return task.dueDate!.isBefore(DateTime.now());
  }

  Future<void> _confirmDelete(BuildContext context) async {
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
          style: TextStyle(
            color: AppTheme.subtextColor(ctx),
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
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
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.priorityRed,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () => Navigator.of(ctx).pop(true),
                  child: Text(
                    'Hapus',
                    style: const TextStyle(
                      fontFamily: AppTheme.displayFontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      final tp = context.read<TaskProvider>();
      final ok = await tp.deleteTask(task.id);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tp.error ?? 'Gagal menghapus tugas.'),
            backgroundColor: AppTheme.priorityRed,
          ),
        );
      }
    }
  }

  void _openEdit(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTaskScreen(task: task),
    );
  }

  String _formatDueDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final target = DateTime(date.year, date.month, date.day);

    if (target == today) return 'Hari ini';
    if (target == tomorrow) return 'Besok';
    return DateFormat('d MMM yyyy', 'id').format(date);
  }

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
        endActionPane: ActionPane(
          motion: const DrawerMotion(),
          extentRatio: 0.42,
          children: [
            SlidableAction(
              onPressed: (_) => _openEdit(context),
              backgroundColor: AppTheme.mintSageDark,
              foregroundColor: Colors.white,
              icon: Icons.edit_rounded,
              label: 'Edit',
              borderRadius: BorderRadius.circular(14),
            ),
            SlidableAction(
              onPressed: (_) => _confirmDelete(context),
              backgroundColor: AppTheme.priorityRed,
              foregroundColor: Colors.white,
              icon: Icons.delete_outline_rounded,
              label: 'Hapus',
              borderRadius: BorderRadius.circular(14),
            ),
          ],
        ),
        child: Builder(
          builder: (slidableCtx) {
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
                    // Tombol Lingkaran Kiri 44x44 untuk centang selesai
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
                          child: Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 160),
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: task.isCompleted
                                    ? AppTheme.priorityGreen
                                    : (AppTheme.isDark(context)
                                        ? AppTheme.cardColor(context)
                                        : Colors.white.withValues(alpha: 0.9)),
                                border: Border.all(
                                  color: task.isCompleted
                                      ? const Color(0xFF246B4C)
                                      : AppTheme.borderColor(context),
                                  width: 2,
                                ),
                              ),
                              child: task.isCompleted
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Gap(4),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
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
                            Text(
                              task.title,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                height: 1.3,
                                decoration: task.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: task.isCompleted
                                    ? AppTheme.subtextColor(context)
                                    : AppTheme.textColor(context),
                              ),
                            ),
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
                                      : null,
                                ),
                              ),
                            ],
                            const Gap(8),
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
