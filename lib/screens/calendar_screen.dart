// Layar kalender untuk melihat jadwal dan tenggat tugas per tanggal.
import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/task.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/task_card.dart';
import 'add_task_screen.dart';

// Widget layar tab kalender dan daftar tugas harian.
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

// State kalender untuk melacak bulan yang sedang ditampilkan.
class _CalendarScreenState extends State<CalendarScreen> {
  // Tanggal fokus bulan yang aktif di kalender.
  late DateTime _focusedDay;

  // Mengatur bulan fokus awal sesuai tanggal terpilih di TaskProvider.
  @override
  void initState() {
    super.initState();
    _focusedDay = context.read<TaskProvider>().selectedDate;
  }

  // Membuka form tambah tugas dengan tanggal terpilih sebagai tanggal awal.
  void _openAddForDate(BuildContext context, DateTime date) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTaskScreen(initialDate: date),
    );
  }

  // Menggeser bulan yang ditampilkan maju atau mundur.
  void _changeMonth(int delta) {
    setState(() {
      _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + delta, 1);
    });
  }

  // Membangun tampilan header bulan, kalender interaktif, dan daftar tugas.
  @override
  Widget build(BuildContext context) {
    final taskProvider = context.watch<TaskProvider>();
    final isDark = AppTheme.isDark(context);
    final eventsMap = taskProvider.tasksByDate;
    final selectedTasks = taskProvider.tasksForSelectedDate;

    final monthTitle = DateFormat('MMMM yyyy', 'id').format(_focusedDay);
    final selectedHeader =
        'Jadwal ${DateFormat('d MMMM', 'id').format(taskProvider.selectedDate)}';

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
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'JADWAL & TENGGAT',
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
                              monthTitle[0].toUpperCase() +
                                  monthTitle.substring(1),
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
                      // Tombol navigasi bulan sebelumnya dan berikutnya.
                      Row(
                        children: [
                          _HeaderNavBtn(
                            tooltip: 'Bulan Sebelumnya',
                            icon: Icons.chevron_left_rounded,
                            onTap: () => _changeMonth(-1),
                          ),
                          const Gap(8),
                          _HeaderNavBtn(
                            tooltip: 'Bulan Berikutnya',
                            icon: Icons.chevron_right_rounded,
                            onTap: () => _changeMonth(1),
                          ),
                        ],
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
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Kalender bulanan interaktif dengan penanda titik prioritas tugas.
                        TableCalendar<Task>(
                          locale: 'id',
                          headerVisible: false,
                          firstDay: DateTime.utc(2020, 1, 1),
                          lastDay: DateTime.utc(2035, 12, 31),
                          focusedDay: _focusedDay,
                          calendarFormat: CalendarFormat.month,
                          selectedDayPredicate: (day) =>
                              isSameDay(day, taskProvider.selectedDate),
                          onDaySelected: (selectedDay, focusedDay) {
                            setState(() => _focusedDay = focusedDay);
                            taskProvider.setSelectedDate(selectedDay);
                          },
                          onPageChanged: (focusedDay) {
                            setState(() => _focusedDay = focusedDay);
                          },
                          eventLoader: (day) {
                            final key = DateTime(day.year, day.month, day.day);
                            return eventsMap[key] ?? [];
                          },
                          daysOfWeekStyle: DaysOfWeekStyle(
                            weekdayStyle: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.subtextColor(context),
                            ),
                            weekendStyle: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.subtextColor(context),
                            ),
                          ),
                          calendarStyle: CalendarStyle(
                            outsideDaysVisible: false,
                            defaultTextStyle: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textColor(context),
                            ),
                            weekendTextStyle: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textColor(context),
                            ),
                            todayDecoration: BoxDecoration(
                              color: AppTheme.isDark(context)
                                  ? AppTheme.sectionColor(context)
                                  : AppTheme.mintSagePale,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppTheme.mintSageDark,
                                width: 2,
                              ),
                            ),
                            todayTextStyle: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.accentTextColor(context),
                            ),
                            selectedDecoration: BoxDecoration(
                              color: AppTheme.mintSageDark,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            selectedTextStyle: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                            markersMaxCount: 3,
                          ),
                          calendarBuilders: CalendarBuilders(
                            markerBuilder: (ctx, day, events) {
                              if (events.isEmpty) return null;
                              final isSelected =
                                  isSameDay(day, taskProvider.selectedDate);
                              return Positioned(
                                bottom: 5,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: events.take(3).map((t) {
                                    return Container(
                                      width: 5.5,
                                      height: 5.5,
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? Colors.white
                                            : AppTheme.priorityColor(t.priority),
                                        shape: BoxShape.circle,
                                      ),
                                    );
                                  }).toList(),
                                ),
                              );
                            },
                          ),
                        ),
                        const Gap(8),
                        Divider(
                          height: 2,
                          thickness: 2,
                          color: AppTheme.sectionColor(context),
                        ),
                        const Gap(10),
                        // Header tanggal terpilih beserta tombol pintas tambah tugas.
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                selectedHeader,
                                style: AppTheme.headingStyle(
                                  context,
                                  fontSize: 16.5,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            TextButton(
                              onPressed: () => _openAddForDate(
                                context,
                                taskProvider.selectedDate,
                              ),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(44, 36),
                                backgroundColor: isDark
                                    ? AppTheme.sectionColor(context)
                                    : AppTheme.mintSagePale,
                                foregroundColor:
                                    AppTheme.accentTextColor(context),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                '+ Tambah',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Gap(8),
                        // Daftar tugas pada tanggal terpilih atau tampilan kosong.
                        Expanded(
                          child: selectedTasks.isEmpty
                              ? Center(
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 28,
                                      horizontal: 16,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.inputColor(context),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: AppTheme.borderColor(context),
                                        width: 2,
                                      ),
                                    ),
                                    child: Text(
                                      'Tidak ada tugas terjadwal pada tanggal ini.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.subtextColor(context),
                                      ),
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  padding:
                                      const EdgeInsets.only(top: 2, bottom: 20),
                                  itemCount: selectedTasks.length,
                                  itemBuilder: (_, i) => TaskCard(
                                    key: ValueKey(selectedTasks[i].id),
                                    task: selectedTasks[i],
                                  ),
                                ),
                        ),
                      ],
                    ),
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

// Tombol navigasi bulat bergaya 3D pada header kalender.
class _HeaderNavBtn extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderNavBtn({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  // Membangun tombol ikon navigasi bulan.
  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final borderColor =
        isDark ? AppTheme.borderColor(context) : Colors.white.withValues(alpha: 0.35);

    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.only(bottom: 3),
          decoration: BoxDecoration(
            color: borderColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: isDark
                  ? AppTheme.cardColor(context)
                  : Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor, width: 2),
            ),
            alignment: Alignment.center,
            child: Icon(
              icon,
              color: isDark ? AppTheme.textColor(context) : Colors.white,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}
