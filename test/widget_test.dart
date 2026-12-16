import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:todoist/models/task.dart';
import 'package:todoist/providers/pomodoro_provider.dart';
import 'package:todoist/providers/theme_provider.dart';
import 'package:todoist/theme/app_theme.dart';
import 'package:todoist/widgets/duo_widgets.dart';
import 'package:todoist/widgets/task_card.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id', null);
  });

  test('Task model formats dueTimeString and clears nullable fields', () {
    final now = DateTime(2026, 12, 16, 9, 30);
    final task = Task(
      id: 't1',
      userId: 'u1',
      title: 'Belajar Flutter',
      priority: 2,
      dueDate: now,
      dueTimeMinutes: 9 * 60 + 5,
      createdAt: now,
      updatedAt: now,
    );

    expect(task.dueTimeString, '09:05');
    expect(task.recurrence, 'none');

    final daily = task.copyWith(recurrence: 'daily');
    expect(daily.recurrence, 'daily');
    expect(daily.toMap()['recurrence'], 'daily');

    final cleared = task.copyWith(clearDueDate: true, clearDueTime: true);
    expect(cleared.dueDate, isNull);
    expect(cleared.dueTimeMinutes, isNull);
    expect(cleared.dueTimeString, isNull);
  });

  test('ThemeProvider loads and persists dark mode toggle', () async {
    SharedPreferences.setMockInitialValues({'isDarkMode': false});
    final themeProvider = ThemeProvider();
    await themeProvider.init();
    expect(themeProvider.isDark, isFalse);

    await themeProvider.toggle();
    expect(themeProvider.isDark, isTrue);
    expect(themeProvider.themeMode, ThemeMode.dark);
  });

  testWidgets('TaskCard renders title and priority label', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final themeProvider = ThemeProvider();
    await themeProvider.init();

    final now = DateTime.now();
    final task = Task(
      id: 't2',
      userId: 'u1',
      title: 'Kirim build Play Store',
      priority: 3,
      dueDate: now.add(const Duration(days: 1)),
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: themeProvider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: TaskCard(task: task)),
        ),
      ),
    );

    expect(find.text('Kirim build Play Store'), findsOneWidget);
    expect(find.text('Kritis'), findsOneWidget);
    final initialCard = tester.widget<DuoCard>(find.byType(DuoCard));

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: themeProvider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(body: TaskCard(task: task.copyWith(isCompleted: true))),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 180));
    final midCard = tester.widget<DuoCard>(find.byType(DuoCard));
    expect(midCard.backgroundColor, initialCard.backgroundColor);
    expect(midCard.borderColor, initialCard.borderColor);

    await tester.pumpAndSettle();
    final settledCard = tester.widget<DuoCard>(find.byType(DuoCard));
    expect(settledCard.backgroundColor, initialCard.backgroundColor);
    expect(settledCard.borderColor, initialCard.borderColor);

    expect(find.text('SELESAI'), findsOneWidget);

    await tester.tap(find.byTooltip('Opsi tugas'));
    await tester.pumpAndSettle();
    expect(find.text('Fokus'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Hapus'), findsOneWidget);
  });

  test('PomodoroProvider manages start, pause, resume, skip, and stop', () {
    final pomodoro = PomodoroProvider();
    final now = DateTime.now();
    final task = Task(
      id: 'p1',
      userId: 'u1',
      title: 'Fokus 25 Menit',
      createdAt: now,
      updatedAt: now,
    );

    expect(pomodoro.phase, PomodoroPhase.idle);
    expect(pomodoro.hasActiveSession, isFalse);

    pomodoro.start(task);
    expect(pomodoro.phase, PomodoroPhase.focus);
    expect(pomodoro.isRunning, isTrue);
    expect(pomodoro.formattedTime, '25:00');
    expect(pomodoro.sessionsUntilLongBreak, 4);

    pomodoro.pause();
    expect(pomodoro.isRunning, isFalse);
    pomodoro.resume();
    expect(pomodoro.isRunning, isTrue);

    pomodoro.skip();
    expect(pomodoro.phase, PomodoroPhase.shortBreak);
    expect(pomodoro.completedSessions, 0);
    expect(pomodoro.formattedTime, '05:00');

    pomodoro.attachTask(null);
    expect(pomodoro.phase, PomodoroPhase.shortBreak);
    expect(pomodoro.activeTask, isNull);

    pomodoro.skip();
    expect(pomodoro.phase, PomodoroPhase.focus);
    expect(pomodoro.hasActiveSession, isTrue);

    pomodoro.stop();
    expect(pomodoro.phase, PomodoroPhase.idle);
    expect(pomodoro.hasActiveSession, isFalse);

    pomodoro.start();
    expect(pomodoro.hasActiveSession, isTrue);
    expect(pomodoro.activeTask, isNull);
    expect(pomodoro.phase, PomodoroPhase.focus);
    expect(pomodoro.isRunning, isTrue);
    expect(pomodoro.formattedTime, '25:00');

    pomodoro.pause();
    expect(pomodoro.isRunning, isFalse);
    pomodoro.resume();
    expect(pomodoro.isRunning, isTrue);
    pomodoro.skip();
    expect(pomodoro.phase, PomodoroPhase.shortBreak);
    pomodoro.skip();
    expect(pomodoro.phase, PomodoroPhase.focus);
    pomodoro.stop();
    pomodoro.dispose();
  });

  testWidgets('DuoButton secondary and destructive pair match height in Row',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final themeProvider = ThemeProvider();
    await themeProvider.init();

    var stopped = false;
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: themeProvider,
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: Row(
              children: [
                Expanded(
                  child: DuoButton(
                    label: 'Batal',
                    isPrimary: false,
                    borderRadius: 14,
                    onPressed: () {},
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DuoButton(
                    label: 'Stop',
                    isDestructive: true,
                    borderRadius: 14,
                    onPressed: () => stopped = true,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final batalSize = tester.getSize(find.widgetWithText(DuoButton, 'Batal'));
    final stopSize = tester.getSize(find.widgetWithText(DuoButton, 'Stop'));
    expect(batalSize.height, stopSize.height);

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(stopped, isTrue);
  });
}
