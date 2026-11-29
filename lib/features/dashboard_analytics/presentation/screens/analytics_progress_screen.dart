import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/custom_primary_button.dart';
import '../../../auth_tdee/presentation/cubit/tdee_calculator_cubit.dart';
import '../cubit/analytics_cubit.dart';

class AnalyticsProgressScreen extends StatelessWidget {
  const AnalyticsProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<TdeeCalculatorCubit>().state.profile;

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(title: const Text('الإحصائيات وتطور الوزن')),
      body: BlocBuilder<AnalyticsCubit, AnalyticsState>(
        builder: (context, state) {
          final maxCal = math.max(
            profile.targetCalories * 1.25,
            state.weeklyLogs.fold<double>(
              1000,
              (m, l) => math.max(m, l.totalCalories * 1.15),
            ),
          );

          final hasWeeklyCalories =
              state.weeklyLogs.any((l) => l.totalCalories > 0);

          return ListView(
            padding: const EdgeInsets.all(AppDimensions.screenPadding),
            children: [
              // 1. Weekly Calories BarChart
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.cardBorderRadius),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'السعرات اليومية آخر 7 أيام',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'الهدف اليومي: ${profile.targetCalories.round()} سعرة',
                      style: TextStyle(
                        color: context.textSecondaryColor,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (!hasWeeklyCalories)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            'لم تسجل وجبات خلال آخر 7 أيام بعد — أضف وجباتك من اليوميات أو الماسح الذكي لتظهر هنا',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: context.textSecondaryColor),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 200,
                        child: BarChart(
                        BarChartData(
                          maxY: maxCal,
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: context.borderColor,
                              strokeWidth: 0.7,
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 42,
                                getTitlesWidget: (val, _) => Text(
                                  val.round().toString(),
                                  style: TextStyle(
                                    color: context.textSecondaryColor,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                getTitlesWidget: (val, _) {
                                  final idx = val.toInt();
                                  if (idx < 0 ||
                                      idx >= state.weeklyLogs.length) {
                                    return const SizedBox.shrink();
                                  }
                                  final dayLabel = state
                                      .weeklyLogs[idx].dateKey
                                      .split('-')
                                      .last;
                                  return Text(
                                    dayLabel,
                                    style: TextStyle(
                                      color: context.textSecondaryColor,
                                      fontSize: 10,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: [
                            for (var i = 0; i < state.weeklyLogs.length; i++)
                              BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: state.weeklyLogs[i].totalCalories,
                                    width: 16,
                                    borderRadius: BorderRadius.circular(6),
                                    color: state.weeklyLogs[i].totalCalories >=
                                            profile.targetCalories * 0.85
                                        ? AppColors.primary
                                        : AppColors.carbs,
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. Body Weight LineChart
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.cardBorderRadius),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'تطور وزن الجسم (كجم)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _showLogWeightDialog(context),
                          icon: const Icon(
                            Icons.add_rounded,
                            color: AppColors.primary,
                            size: 18,
                          ),
                          label: const Text(
                            'تسجيل وزن',
                            style: TextStyle(color: AppColors.primary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (state.weightHistory.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            'لم يتم تسجيل قياسات وزن بعد — اضغط «تسجيل وزن» لتتبع تطور وزنك الحقيقي',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: context.textSecondaryColor),
                          ),
                        ),
                      )
                    else ...[
                      Text(
                        'آخر وزن مسجل: ${state.weightHistory.last.weightKg.toStringAsFixed(1)} كجم',
                        style: TextStyle(
                          color: context.textSecondaryColor,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 190,
                        child: Builder(
                          builder: (context) {
                            final weights = state.weightHistory
                                .map((w) => w.weightKg)
                                .toList(growable: false);
                            final minW = weights.reduce(math.min);
                            final maxW = weights.reduce(math.max);
                            return LineChart(
                              LineChartData(
                                minX: 0,
                                maxX: math.max(
                                  1.0,
                                  (state.weightHistory.length - 1).toDouble(),
                                ),
                                minY: (minW - 2).clamp(20.0, 250.0),
                                maxY: (maxW + 2).clamp(25.0, 260.0),
                                gridData: FlGridData(
                                  show: true,
                                  drawVerticalLine: false,
                                  getDrawingHorizontalLine: (_) => FlLine(
                                    color: context.borderColor,
                                    strokeWidth: 0.7,
                                  ),
                                ),
                                borderData: FlBorderData(show: false),
                                titlesData: const FlTitlesData(
                                  topTitles: AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  rightTitles: AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                ),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: [
                                      for (var i = 0;
                                          i < state.weightHistory.length;
                                          i++)
                                        FlSpot(
                                          i.toDouble(),
                                          state.weightHistory[i].weightKg,
                                        ),
                                    ],
                                    isCurved: state.weightHistory.length > 2,
                                    color: AppColors.protein,
                                    barWidth: 3,
                                    dotData: const FlDotData(show: true),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color: AppColors.protein
                                          .withValues(alpha: 0.16),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 3. Export PDF Report Button
              CustomPrimaryButton(
                key: const Key('export_pdf_button'),
                label: 'تصدير تقرير أسبوعي PDF',
                icon: Icons.picture_as_pdf_rounded,
                isLoading: state.isExportingPdf,
                onPressed: () async {
                  final path = await context
                      .read<AnalyticsCubit>()
                      .exportWeeklyPdf(profile);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('تم حفظ التقرير بنجاح: $path'),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showLogWeightDialog(BuildContext context) async {
    final controller = TextEditingController();
    final weight = await showDialog<double>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: dialogCtx.surfaceColor,
        title: const Text('تسجيل الوزن الجديد'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            hintText: 'مثال: 75.5',
            suffixText: 'كجم',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx)
                .pop(double.tryParse(controller.text)),
            style: ElevatedButton.styleFrom(minimumSize: const Size(96, 44)),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (weight != null && context.mounted) {
      await context.read<AnalyticsCubit>().logWeight(weight);
    }
  }
}
