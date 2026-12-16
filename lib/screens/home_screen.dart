import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../models/task.dart';
import '../providers/auth_provider.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/cat_avatar.dart';
import '../widgets/duo_widgets.dart';
import '../widgets/task_card.dart';
import 'add_task_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _quickCtrl = TextEditingController();
  bool _isAddingQuick = false;

  @override
  void dispose() {
    _quickCtrl.dispose();
    super.dispose();
  }

  void _openAddTask(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddTaskScreen(),
    );
  }

  Future<void> _submitQuickTask() async {
    final title = _quickCtrl.text.trim();
    if (title.isEmpty || _isAddingQuick) return;

    setState(() => _isAddingQuick = true);
    final uid = context.read<AuthProvider>().firebaseUser?.uid ?? '';
    final now = DateTime.now();

    final newTask = Task(
      id: const Uuid().v4(),
      userId: uid,
      title: title,
      priority: 0,
      dueDate: DateTime(now.year, now.month, now.day, 23, 59),
      createdAt: now,
      updatedAt: now,
    );

    final taskProvider = context.read<TaskProvider>();
    final ok = await taskProvider.addTask(newTask);

    if (!mounted) return;
    setState(() => _isAddingQuick = false);
    if (ok) {
      _quickCtrl.clear();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Tugas cepat ditambahkan!'
              : (taskProvider.error ?? 'Gagal menambah tugas.'),
        ),
        backgroundColor: ok ? AppTheme.mintSageDark : AppTheme.priorityRed,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  List<_TaskListEntry> _buildEntries(List<Task> tasks) {
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final tomorrowStart = todayStart.add(const Duration(days: 1));

    final overdue = <Task>[];
    final today = <Task>[];
    final upcoming = <Task>[];
    final completed = <Task>[];

    for (final t in tasks) {
      if (t.isCompleted) {
        completed.add(t);
      } else if (t.dueDate != null && t.dueDate!.isBefore(now)) {
        overdue.add(t);
      } else if (t.dueDate != null &&
          !t.dueDate!.isBefore(todayStart) &&
          t.dueDate!.isBefore(tomorrowStart)) {
        today.add(t);
      } else {
        upcoming.add(t);
      }
    }

    final entries = <_TaskListEntry>[];

    void addGroup(String title, List<Task> items, _GroupTone tone) {
      if (items.isEmpty) return;
      entries.add(
        _TaskListEntry.header(
          title: title,
          count: items.length,
          tone: tone,
        ),
      );
      for (final item in items) {
        entries.add(_TaskListEntry.task(item));
      }
    }

    addGroup('Terlambat', overdue, _GroupTone.overdue);
    addGroup('Hari Ini', today, _GroupTone.today);
    addGroup('Mendatang & Lainnya', upcoming, _GroupTone.upcoming);
    addGroup('Selesai', completed, _GroupTone.completed);

    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final taskProvider = context.watch<TaskProvider>();
    final isDark = AppTheme.isDark(context);

    final tasks = taskProvider.filteredTasks;
    final entries = _buildEntries(tasks);
    final todayStr = DateFormat('EEEE, d MMMM yyyy', 'id').format(DateTime.now());
    final firstName =
        auth.userName.isNotEmpty ? auth.userName.split(' ').first : 'Teman';

    final total = taskProvider.totalTasks;
    final completed = taskProvider.completedTasks;
    final progress = total == 0 ? 0.0 : (completed / total).clamp(0.0, 1.0);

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
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          InkWell(
                            onTap: () => CatAvatarPickerSheet.show(context),
                            borderRadius: BorderRadius.circular(16),
                            child: DuoCard(
                              borderRadius: 16,
                              padding: EdgeInsets.zero,
                              borderColor: isDark
                                  ? AppTheme.accentTextColor(context)
                                  : AppTheme.textColor(context),
                              child: SizedBox(
                                width: 44,
                                height: 44,
                                child: Center(
                                  child: CatAvatar(
                                    variantIndex: auth.avatarColorIndex,
                                    size: 36,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const Gap(12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  todayStr.toUpperCase(),
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.8,
                                    color: isDark
                                        ? AppTheme.subtextColor(context)
                                        : Colors.white.withValues(alpha: 0.9),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'Halo, $firstName!',
                                  style: TextStyle(
                                    fontFamily: AppTheme.displayFontFamily,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? AppTheme.textColor(context)
                                        : Colors.white,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          const Gap(8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppTheme.cardColor(context)
                                  : AppTheme.mintSageDark.withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isDark
                                    ? AppTheme.borderColor(context)
                                    : Colors.white.withValues(alpha: 0.25),
                                width: 2,
                              ),
                            ),
                            child: Text(
                              'Tuntasin.',
                              style: TextStyle(
                                fontFamily: AppTheme.displayFontFamily,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? AppTheme.accentTextColor(context)
                                    : Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (total > 0) ...[
                        const Gap(14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppTheme.cardColor(context)
                                : AppTheme.mintSageDark.withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark
                                  ? AppTheme.borderColor(context)
                                  : Colors.white.withValues(alpha: 0.25),
                              width: 2,
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'PROGRES HARIAN',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.8,
                                      color: isDark
                                          ? AppTheme.subtextColor(context)
                                          : Colors.white,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? AppTheme.sectionColor(context)
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      '$completed/$total selesai',
                                      style: GoogleFonts.inter(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: isDark
                                            ? AppTheme.accentTextColor(context)
                                            : AppTheme.mintSageDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Gap(8),
                              Container(
                                height: 12,
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppTheme.bgColor(context)
                                      : Colors.black.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(99),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    backgroundColor: Colors.transparent,
                                    valueColor: const AlwaysStoppedAnimation(
                                      Color(0xFFF5CA5C),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Rounded Top Sheet Konten Daftar Tugas
                Expanded(
                  child: Stack(
                    children: [
                      Container(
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
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _quickCtrl,
                                          textInputAction: TextInputAction.done,
                                          textCapitalization:
                                              TextCapitalization.sentences,
                                          onSubmitted: (_) => _submitQuickTask(),
                                          decoration: const InputDecoration(
                                            hintText: 'Tambah tugas cepat...',
                                            prefixIcon: Icon(
                                              Icons.check_circle_outline_rounded,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const Gap(8),
                                      DuoButton(
                                        label: 'Tambah',
                                        borderRadius: 16,
                                        isLoading: _isAddingQuick,
                                        onPressed: _submitQuickTask,
                                      ),
                                    ],
                                  ),
                                  const Gap(12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _FilterChip(
                                          label: 'Semua',
                                          count: total,
                                          selected: taskProvider.filter == 'all',
                                          onTap: () =>
                                              taskProvider.setFilter('all'),
                                        ),
                                      ),
                                      const Gap(8),
                                      Expanded(
                                        child: _FilterChip(
                                          label: 'Aktif',
                                          count: taskProvider.activeTasks,
                                          selected:
                                              taskProvider.filter == 'active',
                                          onTap: () =>
                                              taskProvider.setFilter('active'),
                                        ),
                                      ),
                                      const Gap(8),
                                      Expanded(
                                        child: _FilterChip(
                                          label: 'Selesai',
                                          count: completed,
                                          selected:
                                              taskProvider.filter == 'completed',
                                          onTap: () => taskProvider
                                              .setFilter('completed'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Divider(
                              height: 2,
                              thickness: 2,
                              color: AppTheme.sectionColor(context),
                            ),
                            Expanded(
                              child: tasks.isEmpty
                                  ? _EmptyTasksState(
                                      filter: taskProvider.filter,
                                      avatarIndex: auth.avatarColorIndex,
                                      onAdd: () => _openAddTask(context),
                                      onShowAll: () =>
                                          taskProvider.setFilter('all'),
                                    )
                                  : ListView.builder(
                                      padding: const EdgeInsets.fromLTRB(
                                        20,
                                        12,
                                        20,
                                        96,
                                      ),
                                      itemCount: entries.length,
                                      itemBuilder: (context, index) {
                                        final entry = entries[index];
                                        if (entry.isHeader) {
                                          return _SectionHeader(
                                            title: entry.headerTitle!,
                                            count: entry.headerCount!,
                                            tone: entry.tone!,
                                            isFirst: index == 0,
                                          );
                                        }
                                        return TaskCard(task: entry.task!);
                                      },
                                    ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 20,
                        bottom: 16,
                        child: DuoButton(
                          label: 'Tugas Baru',
                          borderRadius: 16,
                          leading: const Icon(
                            Icons.add_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          onPressed: () => _openAddTask(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _GroupTone { overdue, today, upcoming, completed }

class _TaskListEntry {
  final String? headerTitle;
  final int? headerCount;
  final _GroupTone? tone;
  final Task? task;

  const _TaskListEntry.header({
    required String title,
    required int count,
    required _GroupTone this.tone,
  })  : headerTitle = title,
        headerCount = count,
        task = null;

  const _TaskListEntry.task(Task this.task)
      : headerTitle = null,
        headerCount = null,
        tone = null;

  bool get isHeader => headerTitle != null;
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final _GroupTone tone;
  final bool isFirst;

  const _SectionHeader({
    required this.title,
    required this.count,
    required this.tone,
    required this.isFirst,
  });

  @override
  Widget build(BuildContext context) {
    final Color badgeBg;
    final Color badgeFg;
    switch (tone) {
      case _GroupTone.overdue:
        badgeBg = AppTheme.priorityRed;
        badgeFg = Colors.white;
        break;
      case _GroupTone.today:
        badgeBg = AppTheme.isDark(context)
            ? AppTheme.sectionColor(context)
            : AppTheme.mintSagePale;
        badgeFg = AppTheme.accentTextColor(context);
        break;
      case _GroupTone.completed:
        badgeBg = AppTheme.priorityGreen.withValues(alpha: 0.2);
        badgeFg = AppTheme.priorityTextColor(context, 0);
        break;
      case _GroupTone.upcoming:
        badgeBg = AppTheme.sectionColor(context);
        badgeFg = AppTheme.subtextColor(context);
        break;
    }

    return Padding(
      padding: EdgeInsets.only(top: isFirst ? 2 : 14, bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: AppTheme.displayFontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppTheme.accentTextColor(context),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: badgeFg,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: DuoCard(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        borderRadius: 16,
        backgroundColor:
            selected ? AppTheme.mintSageDark : AppTheme.inputColor(context),
        borderColor:
            selected ? const Color(0xFF1E5C55) : AppTheme.borderColor(context),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: selected ? Colors.white : AppTheme.textColor(context),
                ),
              ),
            ),
            const Gap(5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? Colors.white.withValues(alpha: 0.25)
                    : AppTheme.sectionColor(context),
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? Colors.white
                      : AppTheme.accentTextColor(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyTasksState extends StatelessWidget {
  final String filter;
  final int avatarIndex;
  final VoidCallback onAdd;
  final VoidCallback onShowAll;

  const _EmptyTasksState({
    required this.filter,
    required this.avatarIndex,
    required this.onAdd,
    required this.onShowAll,
  });

  @override
  Widget build(BuildContext context) {
    final isFiltered = filter != 'all';
    final title = filter == 'completed'
        ? 'Belum Ada Tugas Selesai'
        : filter == 'active'
            ? 'Semua Tugas Beres'
            : 'Belum Ada Tugas';
    final subtitle = filter == 'completed'
        ? 'Centang lingkaran di sebelah kiri tugas untuk menyelesaikannya.'
        : filter == 'active'
            ? 'Tidak ada tugas aktif saat ini. Kerja bagus!'
            : 'Mulai rencanakan harimu dengan membuat tugas pertama.';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                color: AppTheme.sectionColor(context),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppTheme.borderColor(context),
                  width: 2,
                ),
              ),
              alignment: Alignment.center,
              child: CatAvatar(variantIndex: avatarIndex, size: 58),
            ),
            const Gap(14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTheme.headingStyle(context, fontSize: 19),
            ),
            const Gap(6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: AppTheme.subtextColor(context),
              ),
            ),
            const Gap(16),
            DuoButton(
              label: isFiltered ? 'Tampilkan Semua' : 'Buat Tugas Pertama',
              borderRadius: 16,
              onPressed: isFiltered ? onShowAll : onAdd,
            ),
          ],
        ),
      ),
    );
  }
}
