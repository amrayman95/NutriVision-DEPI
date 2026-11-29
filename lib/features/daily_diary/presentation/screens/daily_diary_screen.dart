import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/macro_badge.dart';
import '../../../auth_tdee/presentation/cubit/tdee_calculator_cubit.dart';
import '../../../food_database/presentation/screens/food_search_screen.dart';
import '../../domain/entities/daily_log_entity.dart';
import '../cubit/daily_diary_cubit.dart';

class DailyDiaryScreen extends StatelessWidget {
  const DailyDiaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final targetProfile = context.watch<TdeeCalculatorCubit>().state.profile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('يوميات التغذية')),
      body: BlocBuilder<DailyDiaryCubit, DailyDiaryState>(
        builder: (context, state) {
          final log = state.currentLog;
          final remainingCalories =
              (targetProfile.targetCalories - log.totalCalories).round();

          return ListView(
            padding: const EdgeInsets.all(AppDimensions.screenPadding),
            children: [
              _HorizontalCalendarStrip(
                selectedDate: state.selectedDate,
                onDateSelected: (d) =>
                    context.read<DailyDiaryCubit>().selectDate(d),
                onDateShifted: (days) =>
                    context.read<DailyDiaryCubit>().shiftSelectedDateBy(days),
              ),
              const SizedBox(height: 14),
              // Summary bar
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(
                    AppDimensions.cardBorderRadius,
                  ),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'المستهلك: ${log.totalCalories.round()} سعرة',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            remainingCalories >= 0
                                ? 'المتبقي: $remainingCalories سعرة'
                                : 'تجاوز: ${remainingCalories.abs()} سعرة',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: remainingCalories >= 0
                                  ? AppColors.primary
                                  : AppColors.fats,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: MacroBadge(
                            label: 'بروتين',
                            grams: log.totalProteinGrams,
                            color: AppColors.protein,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: MacroBadge(
                            label: 'كارب',
                            grams: log.totalCarbsGrams,
                            color: AppColors.carbs,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: MacroBadge(
                            label: 'دهون',
                            grams: log.totalFatsGrams,
                            color: AppColors.fats,
                            compact: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 4 Meal Expandable Cards
              for (final slot in MealSlot.values) ...[
                _MealSlotExpandableCard(
                  slot: slot,
                  items: log.itemsForSlot(slot),
                  totalCalories: log.caloriesForSlot(slot),
                  onAddTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => FoodSearchScreen(initialSlot: slot),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
              ],

              const SizedBox(height: 4),
              // Water Tracker Card
              _WaterTrackerCard(
                waterMl: log.waterMl,
                goalMl: targetProfile.dailyWaterGoalMl,
                onAddWater: (delta) =>
                    context.read<DailyDiaryCubit>().addWater(delta),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HorizontalCalendarStrip extends StatefulWidget {
  const _HorizontalCalendarStrip({
    required this.selectedDate,
    required this.onDateSelected,
    required this.onDateShifted,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<int> onDateShifted;

  @override
  State<_HorizontalCalendarStrip> createState() =>
      _HorizontalCalendarStripState();
}

class _HorizontalCalendarStripState extends State<_HorizontalCalendarStrip> {
  static const int _centerIndex = 100000;
  static const int _itemCount = _centerIndex * 2 + 1;
  static const double _itemExtent = 64;
  static const double _initialScrollOffset = (_centerIndex - 6) * _itemExtent;

  late final DateTime _originDate;
  late final ScrollController _scrollController;
  late DateTime _selectedDate;
  double _selectionOffset = _initialScrollOffset;

  @override
  void initState() {
    super.initState();
    _originDate = _dateOnly(widget.selectedDate);
    _selectedDate = _originDate;
    _scrollController = ScrollController(
      initialScrollOffset: _initialScrollOffset,
    );
  }

  @override
  void didUpdateWidget(covariant _HorizontalCalendarStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameDay(oldWidget.selectedDate, widget.selectedDate)) {
      _selectedDate = _dateOnly(widget.selectedDate);
      if (_scrollController.hasClients) {
        _selectionOffset = _scrollController.offset;
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  bool _onScrollEnd(ScrollEndNotification notification) {
    if (notification.depth != 0 ||
        notification.metrics.axis != Axis.horizontal) {
      return false;
    }

    final offset = _scrollController.offset;
    final dayDelta = ((offset - _selectionOffset) / _itemExtent).round();
    _selectionOffset = offset;
    if (dayDelta != 0) {
      _selectedDate = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day + dayDelta,
      );
      widget.onDateShifted(dayDelta);
    }
    return false;
  }

  void _selectDate(DateTime date) {
    _selectedDate = _dateOnly(date);
    if (_scrollController.hasClients) {
      _selectionOffset = _scrollController.offset;
    }
    widget.onDateSelected(_selectedDate);
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 70,
      child: NotificationListener<ScrollEndNotification>(
        onNotification: _onScrollEnd,
        child: ListView.builder(
          key: const Key('daily_diary_calendar_slider'),
          controller: _scrollController,
          scrollDirection: Axis.horizontal,
          itemCount: _itemCount,
          itemExtent: _itemExtent,
          itemBuilder: (context, index) {
            final day = DateTime(
              _originDate.year,
              _originDate.month,
              _originDate.day + index - _centerIndex,
            );
            final isSelected = _sameDay(day, widget.selectedDate);
            final dayName = DateFormat('E', 'ar').format(day);

            return Align(
              alignment: AlignmentDirectional.centerStart,
              child: GestureDetector(
                key: ValueKey<DateTime>(day),
                onTap: () => _selectDate(day),
                child: Container(
                  width: 56,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.circular(
                      AppDimensions.buttonBorderRadius,
                    ),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : AppColors.border,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        dayName,
                        style: TextStyle(
                          fontSize: 11,
                          color: isSelected
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${day.day}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MealSlotExpandableCard extends StatelessWidget {
  const _MealSlotExpandableCard({
    required this.slot,
    required this.items,
    required this.totalCalories,
    required this.onAddTap,
  });

  final MealSlot slot;
  final List<LoggedMealItemEntity> items;
  final double totalCalories;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
        side: const BorderSide(
          color: AppColors.border,
          width: AppDimensions.cardBorderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: items.isNotEmpty,
          title: Row(
            children: [
              Expanded(
                child: Text(
                  slot.labelAr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '${totalCalories.round()} سعرة',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: onAddTap,
                tooltip: 'إضافة صنف',
                icon: const Icon(
                  Icons.add_circle_rounded,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          children: [
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 14, right: 16, left: 16),
                child: Text(
                  'لم يتم تسجيل أصناف بعد — اضغط + للإضافة',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              )
            else
              for (final item in items)
                Dismissible(
                  key: ValueKey(item.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    color: AppColors.fats.withValues(alpha: 0.25),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.fats,
                    ),
                  ),
                  onDismissed: (_) =>
                      context.read<DailyDiaryCubit>().removeItem(item.id),
                  child: ListTile(
                    dense: true,
                    title: Text(
                      item.nameAr,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${item.weightGrams.round()} جم • P ${item.proteinGrams.toStringAsFixed(0)}g • C ${item.carbsGrams.toStringAsFixed(0)}g • F ${item.fatsGrams.toStringAsFixed(0)}g',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    trailing: Text(
                      '${item.calories.round()} kcal',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () => _showEditWeightDialog(context, item),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditWeightDialog(
    BuildContext context,
    LoggedMealItemEntity item,
  ) async {
    final controller = TextEditingController(
      text: item.weightGrams.round().toString(),
    );
    final updated = await showDialog<double>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text('تعديل وزن ${item.nameAr}'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(suffixText: 'جم'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.of(dialogCtx).pop(double.tryParse(controller.text)),
              style: ElevatedButton.styleFrom(minimumSize: const Size(100, 44)),
              child: const Text('حفظ'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (updated != null && context.mounted) {
      await context.read<DailyDiaryCubit>().updateItemWeight(item.id, updated);
    }
  }
}

class _WaterTrackerCard extends StatelessWidget {
  const _WaterTrackerCard({
    required this.waterMl,
    required this.goalMl,
    required this.onAddWater,
  });

  final int waterMl;
  final int goalMl;
  final ValueChanged<int> onAddWater;

  @override
  Widget build(BuildContext context) {
    final progress = (waterMl / goalMl).clamp(0.0, 1.0);
    final cups = (waterMl / 250).round();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(Icons.water_drop_rounded, color: AppColors.protein),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'متتبع شرب المياه',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '$waterMl / $goalMl ml ($cups أكواب)',
                  key: const Key('water_tracker_text'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.protein,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.background,
              color: AppColors.protein,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('water_minus_250'),
                  onPressed: () => onAddWater(-250),
                  child: const Text('-250 ml'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  key: const Key('water_plus_250'),
                  onPressed: () => onAddWater(250),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.protein,
                    minimumSize: const Size(0, 44),
                  ),
                  child: const Text('+250 ml'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
