import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../auth_tdee/presentation/cubit/auth_cubit.dart';
import '../../../auth_tdee/presentation/screens/user_profile_screen.dart';
import '../../../daily_diary/presentation/cubit/daily_diary_cubit.dart';
import '../../../food_database/presentation/cubit/food_search_cubit.dart';
import '../../../smart_alternatives/presentation/cubit/smart_alternative_cubit.dart';
import '../cubit/analytics_cubit.dart';
import '../cubit/dashboard_cubit.dart';
import 'analytics_progress_screen.dart';

class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({
    super.key,
    required this.onNavigateToTab,
  });

  /// 0: Home, 1: Diary, 2: AI Scanner, 3: Food Search, 4: Smart Alternatives
  final ValueChanged<int> onNavigateToTab;

  T? _readOrNull<T>(BuildContext context) {
    try {
      return context.read<T>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _refreshAll(BuildContext context) async {
    final auth = _readOrNull<AuthCubit>(context);
    final diary = _readOrNull<DailyDiaryCubit>(context);
    final analytics = _readOrNull<AnalyticsCubit>(context);
    final smartAlt = _readOrNull<SmartAlternativeCubit>(context);
    final foodSearch = _readOrNull<FoodSearchCubit>(context);

    await Future.wait([
      if (auth != null) auth.refreshRemoteProfile(),
      if (diary != null) diary.loadInitial(forceRemoteSync: true),
      if (analytics != null) analytics.loadWeightHistory(),
      if (smartAlt != null) smartAlt.loadFavorites(),
      if (foodSearch != null) foodSearch.reloadForCurrentUser(),
    ]);
  }

  String _streakLabel(int days) {
    if (days <= 0) return 'ابدأ التزامك اليوم';
    if (days == 1) return 'يوم واحد التزام';
    if (days == 2) return 'يومان التزام';
    if (days <= 10) return '$days أيام التزام';
    return '$days يوم التزام';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        title: const Text('NutriVision'),
        actions: [
          IconButton(
            tooltip: 'الإحصائيات والتقارير',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AnalyticsProgressScreen(),
                ),
              );
            },
            icon: const Icon(Icons.bar_chart_rounded, color: AppColors.primary),
          ),
          IconButton(
            tooltip: 'الملف الشخصي',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const UserProfileScreen(),
                ),
              );
            },
            icon: const Icon(Icons.person_outline_rounded),
          ),
        ],
      ),
      body: BlocBuilder<DashboardCubit, DashboardState>(
        builder: (context, state) {
          final profile = state.profile;
          final log = state.todayLog;

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => _refreshAll(context),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppDimensions.screenPadding),
              children: [
              // Header with Name + Streak Badge
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'أهلاً، ${profile.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          profile.goal.labelAr,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: context.textSecondaryColor,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryGlow,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.buttonBorderRadius,
                      ),
                      border: Border.all(color: AppColors.primary),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.local_fire_department_rounded,
                          color: AppColors.primary,
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _streakLabel(state.streakDays),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Main Circular Progress Ring + Macro Bars Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.cardBorderRadius),
                  border: Border.all(
                    color: context.borderColor,
                    width: AppDimensions.cardBorderWidth,
                  ),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: 170,
                      height: 170,
                      child: CustomPaint(
                        painter: _CalorieRingPainter(
                          progress: state.calorieProgress,
                          ringColor: AppColors.primary,
                          trackColor: context.bgColor,
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${state.remainingCalories.round()}',
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: state.remainingCalories >= 0
                                          ? AppColors.primary
                                          : AppColors.fats,
                                    ),
                              ),
                              Text(
                                'سعرة متبقية',
                                style: TextStyle(
                                  color: context.textSecondaryColor,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${state.consumedCalories.round()} / ${profile.targetCalories.round()}',
                                style: TextStyle(
                                  color: context.textPrimaryColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    _MacroProgressBar(
                      label: 'بروتين',
                      current: log.totalProteinGrams,
                      target: profile.targetProteinGrams,
                      color: AppColors.protein,
                    ),
                    const SizedBox(height: 10),
                    _MacroProgressBar(
                      label: 'كاربوهيدرات',
                      current: log.totalCarbsGrams,
                      target: profile.targetCarbsGrams,
                      color: AppColors.carbs,
                    ),
                    const SizedBox(height: 10),
                    _MacroProgressBar(
                      label: 'دهون صحية',
                      current: log.totalFatsGrams,
                      target: profile.targetFatsGrams,
                      color: AppColors.fats,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Quick Actions Grid
              Text(
                'إجراءات سريعة',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 10),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.55,
                children: [
                  _QuickActionCard(
                    icon: Icons.camera_alt_rounded,
                    title: 'تصوير وجبة AI',
                    subtitle: 'تحليل المكونات تلقائياً',
                    color: AppColors.primary,
                    onTap: () => onNavigateToTab(2),
                  ),
                  _QuickActionCard(
                    icon: Icons.search_rounded,
                    title: 'بحث الأطعمة العالمية',
                    subtitle: 'أكثر من 3000 وجبة وفواكه وخضراوات',
                    color: AppColors.carbs,
                    onTap: () => onNavigateToTab(3),
                  ),
                  _QuickActionCard(
                    icon: Icons.auto_awesome_rounded,
                    title: 'آكل إيه دلوقتي؟',
                    subtitle: 'اقتراحات تقفل التارجت',
                    color: AppColors.protein,
                    onTap: () => onNavigateToTab(4),
                  ),
                  _QuickActionCard(
                    icon: Icons.bar_chart_rounded,
                    title: 'الإحصائيات و PDF',
                    subtitle: 'رسوم بيانية وتقرير أسبوعي',
                    color: AppColors.fats,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AnalyticsProgressScreen(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
            ),
          );
        },
      ),
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  const _CalorieRingPainter({
    required this.progress,
    required this.ringColor,
    required this.trackColor,
  });

  final double progress;
  final Color ringColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 14.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - stroke) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.trackColor != trackColor;
}

class _MacroProgressBar extends StatelessWidget {
  const _MacroProgressBar({
    required this.label,
    required this.current,
    required this.target,
    required this.color,
  });

  final String label;
  final double current;
  final double target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ratio = target <= 0 ? 0.0 : (current / target).clamp(0.0, 1.0);
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            Text(
              '${current.round()} / ${target.round()} جم',
              style: TextStyle(
                color: context.textPrimaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: context.bgColor,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
          border: Border.all(
            color: context.borderColor,
            width: AppDimensions.cardBorderWidth,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: context.textPrimaryColor,
              ),
            ),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: context.textSecondaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
