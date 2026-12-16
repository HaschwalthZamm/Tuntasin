import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:todoist/models/task.dart';
import 'package:todoist/providers/theme_provider.dart';
import 'package:todoist/theme/app_theme.dart';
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
  });
}
