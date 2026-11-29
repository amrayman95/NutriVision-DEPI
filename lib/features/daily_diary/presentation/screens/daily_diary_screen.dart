import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/macro_badge.dart';
import '../../../../core/widgets/single_input_dialog.dart';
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
      backgroundColor: context.bgColor,
      appBar: AppBar(
        title: const Text('يوميات التغذية'),
        actions: [
          BlocBuilder<DailyDiaryCubit, DailyDiaryState>(
            builder: (context, state) {
              return IconButton(
                tooltip: state.currentLog.isPendingSync
                    ? 'بانتظار المزامنة (اضغط للمزامنة)'
                    : 'تمت المزامنة',
                onPressed: state.isSyncing
                    ? null
                    : () async {
                        final cubit = context.read<DailyDiaryCubit>();
                        final messenger = ScaffoldMessenger.of(context);
                        final synced = await cubit.syncNow();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              synced
                                  ? 'تمت مزامنة يومياتك مع السحابة بنجاح'
                                  : 'تعذر الوصول للسحابة الآن — محفوظة محلياً لحين الاتصال',
                            ),
                          ),
                        );
                      },
                icon: state.isSyncing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : Icon(
                        state.currentLog.isPendingSync
                            ? Icons.cloud_upload_outlined
                            : Icons.cloud_done_rounded,
                        color: state.currentLog.isPendingSync
                            ? AppColors.carbs
                            : AppColors.primary,
                      ),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<DailyDiaryCubit, DailyDiaryState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          final log = state.currentLog;
          final remainingCalories =
              (targetProfile.targetCalories - log.totalCalories).round();

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () => context.read<DailyDiaryCubit>().syncNow(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppDimensions.screenPadding),
              children: [
              _HorizontalCalendarStrip(
                selectedDate: state.selectedDate,
                onDateSelected: (d) =>
                    context.read<DailyDiaryCubit>().selectDate(d),
              ),
              const SizedBox(height: 14),
              // Summary bar
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.cardBorderRadius),
                  border: Border.all(color: context.borderColor),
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
            ),
          );
        },
      ),
    );
  }
}

class _HorizontalCalendarStrip extends StatelessWidget {
  const _HorizontalCalendarStrip({
    required this.selectedDate,
    required this.onDateSelected,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final days = List.generate(
      7,
      (i) => today.subtract(Duration(days: i)),
    );

    return SizedBox(
      height: 70,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: days.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final day = days[index];
          final isSelected = day.year == selectedDate.year &&
              day.month == selectedDate.month &&
              day.day == selectedDate.day;
          final dayName = DateFormat('E', 'ar').format(day);

          return GestureDetector(
            onTap: () => onDateSelected(day),
            child: Container(
              width: 56,
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary : context.surfaceColor,
                borderRadius:
                    BorderRadius.circular(AppDimensions.buttonBorderRadius),
                border: Border.all(
                  color: isSelected ? AppColors.primary : context.borderColor,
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
                          ? AppColors.onPrimary
                          : context.textSecondaryColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${day.day}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: isSelected
                          ? AppColors.onPrimary
                          : context.textPrimaryColor,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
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
      color: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
        side: BorderSide(
          color: context.borderColor,
          width: AppDimensions.cardBorderWidth,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: ValueKey('${slot.name}_${items.isNotEmpty}'),
          initiallyExpanded: items.isNotEmpty,
          title: Row(
            children: [
              Expanded(
                child: Text(
                  slot.labelAr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: context.textPrimaryColor,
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
              const SizedBox(width: 4),
              if (items.isNotEmpty)
                IconButton(
                  key: Key('clear_slot_${slot.name}'),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _clearSlotWithUndo(context),
                  tooltip: 'حذف أصناف ${slot.labelAr}',
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.fats,
                    size: 20,
                  ),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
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
              Padding(
                padding: const EdgeInsets.only(bottom: 14, right: 16, left: 16),
                child: Text(
                  'لم يتم تسجيل أصناف بعد — اضغط + للإضافة',
                  style: TextStyle(
                    color: context.textSecondaryColor,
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
                  onDismissed: (_) => _deleteWithUndo(context, item),
                  child: ListTile(
                    dense: true,
                    title: Text(
                      item.nameAr,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${item.weightGrams.round()} جم • P ${item.proteinGrams.toStringAsFixed(0)}g • C ${item.carbsGrams.toStringAsFixed(0)}g • F ${item.fatsGrams.toStringAsFixed(0)}g',
                      style: TextStyle(
                        color: context.textSecondaryColor,
                        fontSize: 11,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${item.calories.round()} kcal',
                          style: TextStyle(
                            color: context.textPrimaryColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        IconButton(
                          key: Key('delete_diary_item_${item.id}'),
                          tooltip: 'حذف الوجبة',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _deleteWithUndo(context, item),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.fats,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    onTap: () => _showEditWeightDialog(context, item),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Future<void> _clearSlotWithUndo(BuildContext context) async {
    final removedItems = List<LoggedMealItemEntity>.from(items);
    final cubit = context.read<DailyDiaryCubit>();
    await cubit.clearSlot(slot);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('تم مسح وجبة ${slot.labelAr}'),
          action: SnackBarAction(
            label: 'تراجع',
            textColor: AppColors.primary,
            onPressed: () => cubit.addLoggedItems(removedItems),
          ),
        ),
      );
  }

  Future<void> _deleteWithUndo(
    BuildContext context,
    LoggedMealItemEntity item,
  ) async {
    final cubit = context.read<DailyDiaryCubit>();
    await cubit.removeItem(item.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('تم حذف "${item.nameAr}"'),
          action: SnackBarAction(
            label: 'تراجع',
            textColor: AppColors.primary,
            onPressed: () => cubit.addLoggedItem(item),
          ),
        ),
      );
  }

  Future<void> _showEditWeightDialog(
    BuildContext context,
    LoggedMealItemEntity item,
  ) async {
    final raw = await SingleInputDialog.show(
      context,
      title: 'تعديل وزن ${item.nameAr}',
      initialValue: item.weightGrams.round().toString(),
      suffixText: 'جم',
      confirmLabel: 'حفظ',
      keyboardType: TextInputType.number,
    );
    final updated = raw == null ? null : double.tryParse(raw);
    if (updated != null && context.mounted) {
      await context
          .read<DailyDiaryCubit>()
          .updateItemWeight(item.id, updated);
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
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
        border: Border.all(color: context.borderColor),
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
              backgroundColor: context.bgColor,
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
