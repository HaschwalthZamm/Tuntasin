import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:provider/provider.dart';

import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import 'calendar_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';

class MainNavScreen extends StatefulWidget {
  const MainNavScreen({super.key});

  @override
  State<MainNavScreen> createState() => _MainNavScreenState();
}

class _MainNavScreenState extends State<MainNavScreen> {
  int _currentIndex = 0;

  static const _screens = [
    HomeScreen(),
    CalendarScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final hasOverdue = context.select<TaskProvider, bool>(
      (p) => p.hasOverdueTasks(),
    );

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardColor(context),
          border: Border(
            top: BorderSide(
              color: AppTheme.borderColor(context),
              width: 2,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: _NavTabButton(
                        label: 'Task',
                        icon: Icons.assignment_turned_in_outlined,
                        activeIcon: Icons.assignment_turned_in_rounded,
                        selected: _currentIndex == 0,
                        onTap: () => setState(() => _currentIndex = 0),
                      ),
                    ),
                    const Gap(8),
                    Expanded(
                      child: _NavTabButton(
                        label: 'Kalender',
                        icon: Icons.calendar_month_outlined,
                        activeIcon: Icons.calendar_month_rounded,
                        selected: _currentIndex == 1,
                        showBadge: hasOverdue,
                        onTap: () => setState(() => _currentIndex = 1),
                      ),
                    ),
                    const Gap(8),
                    Expanded(
                      child: _NavTabButton(
                        label: 'Profil',
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        selected: _currentIndex == 2,
                        onTap: () => setState(() => _currentIndex = 2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTabButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final bool showBadge;
  final VoidCallback onTap;

  const _NavTabButton({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    this.showBadge = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final activeBg =
        isDark ? AppTheme.sectionColor(context) : AppTheme.mintSagePale;
    final fg = selected
        ? AppTheme.accentTextColor(context)
        : AppTheme.subtextColor(context);

    return Material(
      color: selected ? activeBg : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(selected ? activeIcon : icon, size: 22, color: fg),
                  if (showBadge)
                    Positioned(
                      right: -3,
                      top: -2,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: AppTheme.priorityRed,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppTheme.cardColor(context),
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const Gap(3),
              Text(
                label,
                style: TextStyle(
                  fontFamily: AppTheme.displayFontFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
