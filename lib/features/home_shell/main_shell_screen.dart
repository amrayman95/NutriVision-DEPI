import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_colors.dart';
import '../ai_scanner/presentation/screens/ai_scanner_screen.dart';
import '../daily_diary/presentation/cubit/daily_diary_cubit.dart';
import '../daily_diary/presentation/screens/daily_diary_screen.dart';
import '../dashboard_analytics/presentation/screens/home_dashboard_screen.dart';
import '../food_database/presentation/screens/food_search_screen.dart';
import '../smart_alternatives/presentation/screens/smart_alternatives_screen.dart';

/// Unified Bottom Navigation Shell connecting all 6 team modules.
class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _selectedIndex = 0;
  final Set<int> _visitedTabs = {0};

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
      _visitedTabs.add(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeDashboardScreen(onNavigateToTab: _selectTab),
      _visitedTabs.contains(1)
          ? const DailyDiaryScreen()
          : const SizedBox.shrink(),
      _visitedTabs.contains(2)
          ? AiScannerScreen(
              isActive: _selectedIndex == 2,
              onMealConfirmed: (meal) async {
                await context.read<DailyDiaryCubit>().addAnalyzedMeal(meal);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'تمت إضافة "${meal.mealNameAr}" (${meal.totalCalories.round()} سعرة) إلى يومياتك!',
                    ),
                  ),
                );
                _selectTab(1);
              },
            )
          : const SizedBox.shrink(),
      _visitedTabs.contains(3)
          ? const FoodSearchScreen()
          : const SizedBox.shrink(),
      _visitedTabs.contains(4)
          ? const SmartAlternativesScreen()
          : const SizedBox.shrink(),
    ];

    return Scaffold(
      backgroundColor: context.bgColor,
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'الرئيسية',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today_rounded),
            label: 'اليوميات',
          ),
          NavigationDestination(
            icon: Icon(Icons.qr_code_scanner_rounded),
            selectedIcon: Icon(Icons.auto_awesome_rounded),
            label: 'الماسح',
          ),
          NavigationDestination(
            icon: Icon(Icons.search_rounded),
            selectedIcon: Icon(Icons.restaurant_menu_rounded),
            label: 'الأطعمة',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_horiz_rounded),
            selectedIcon: Icon(Icons.tips_and_updates_rounded),
            label: 'البدائل',
          ),
        ],
      ),
    );
  }
}
