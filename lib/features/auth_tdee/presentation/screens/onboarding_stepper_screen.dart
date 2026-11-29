import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/custom_primary_button.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../cubit/tdee_calculator_cubit.dart';
import 'tdee_result_screen.dart';

class OnboardingStepperScreen extends StatefulWidget {
  const OnboardingStepperScreen({
    super.key,
    required this.onFinished,
  });

  final ValueChanged<UserProfileEntity> onFinished;

  @override
  State<OnboardingStepperScreen> createState() =>
      _OnboardingStepperScreenState();
}

class _OnboardingStepperScreenState extends State<OnboardingStepperScreen> {
  int _step = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        title: Text('إعداد خطتك الغذائية (${_step + 1}/3)'),
      ),
      body: BlocBuilder<TdeeCalculatorCubit, TdeeCalculatorState>(
        builder: (context, state) {
          final profile = state.profile;
          final cubit = context.read<TdeeCalculatorCubit>();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenPadding,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (_step + 1) / 3,
                    minHeight: 8,
                    backgroundColor: context.surfaceColor,
                    color: AppColors.primary,
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppDimensions.screenPadding),
                  child: switch (_step) {
                    0 => _StepGenderAndAge(profile: profile, cubit: cubit),
                    1 => _StepBodyMetrics(profile: profile, cubit: cubit),
                    _ => _StepActivityAndGoal(profile: profile, cubit: cubit),
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppDimensions.screenPadding),
                child: Row(
                  children: [
                    if (_step > 0) ...[
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _step--),
                          child: const Text('السابق'),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      flex: 2,
                      child: CustomPrimaryButton(
                        key: const Key('onboarding_next_button'),
                        label: _step < 2 ? 'التالي' : 'احسب احتياجي اليومي',
                        onPressed: () async {
                          if (_step < 2) {
                            setState(() => _step++);
                            return;
                          }
                          final saved =
                              await cubit.saveAndCompleteOnboarding();
                          if (!context.mounted) return;
                          await Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => TdeeResultScreen(
                                profile: saved,
                                onStartApp: () {
                                  Navigator.of(context).pop();
                                  widget.onFinished(saved);
                                },
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StepGenderAndAge extends StatelessWidget {
  const _StepGenderAndAge({required this.profile, required this.cubit});

  final UserProfileEntity profile;
  final TdeeCalculatorCubit cubit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'اختر النوع والسن',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _SelectableCard(
                label: 'ذكر',
                icon: Icons.male_rounded,
                isSelected: profile.gender == Gender.male,
                onTap: () => cubit.updateInputs(gender: Gender.male),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SelectableCard(
                label: 'أنثى',
                icon: Icons.female_rounded,
                isSelected: profile.gender == Gender.female,
                onTap: () => cubit.updateInputs(gender: Gender.female),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _SliderCard(
          title: 'السن',
          valueText: '${profile.age} سنة',
          value: profile.age.toDouble(),
          min: 14,
          max: 80,
          onChanged: (v) => cubit.updateInputs(age: v.round()),
        ),
      ],
    );
  }
}

class _StepBodyMetrics extends StatelessWidget {
  const _StepBodyMetrics({required this.profile, required this.cubit});

  final UserProfileEntity profile;
  final TdeeCalculatorCubit cubit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'القياسات الحالية والهدف',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 14),
        _SliderCard(
          title: 'الطول',
          valueText: '${profile.heightCm.round()} سم',
          value: profile.heightCm,
          min: 130,
          max: 220,
          onChanged: (v) => cubit.updateInputs(heightCm: v.roundToDouble()),
        ),
        const SizedBox(height: 14),
        _SliderCard(
          title: 'الوزن الحالي',
          valueText: '${profile.weightKg.round()} كجم',
          value: profile.weightKg,
          min: 40,
          max: 160,
          onChanged: (v) => cubit.updateInputs(weightKg: v.roundToDouble()),
        ),
        const SizedBox(height: 14),
        _SliderCard(
          title: 'الوزن المستهدف',
          valueText: '${profile.targetWeightKg.round()} كجم',
          value: profile.targetWeightKg,
          min: 40,
          max: 160,
          onChanged: (v) =>
              cubit.updateInputs(targetWeightKg: v.roundToDouble()),
        ),
      ],
    );
  }
}

class _StepActivityAndGoal extends StatelessWidget {
  const _StepActivityAndGoal({required this.profile, required this.cubit});

  final UserProfileEntity profile;
  final TdeeCalculatorCubit cubit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'الهدف ومستوى النشاط',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 12),
        for (final goal in FitnessGoal.values) ...[
          _SelectableCard(
            label: goal.labelAr,
            icon: goal == FitnessGoal.bulking
                ? Icons.fitness_center_rounded
                : goal == FitnessGoal.cutting
                    ? Icons.local_fire_department_rounded
                    : Icons.balance_rounded,
            isSelected: profile.goal == goal,
            onTap: () => cubit.updateInputs(goal: goal),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 14),
        Text(
          'مستوى النشاط الأسبوعي',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 8),
        for (final level in ActivityLevel.values) ...[
          _SelectableCard(
            label: level.labelAr,
            icon: Icons.directions_run_rounded,
            isSelected: profile.activityLevel == level,
            onTap: () => cubit.updateInputs(activityLevel: level),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _SelectableCard extends StatelessWidget {
  const _SelectableCard({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryGlow : context.surfaceColor,
          borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
          border: Border.all(
            color: isSelected ? AppColors.primary : context.borderColor,
            width: isSelected ? 1.5 : AppDimensions.cardBorderWidth,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color:
                  isSelected ? AppColors.primary : context.textSecondaryColor,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: context.textPrimaryColor,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}

class _SliderCard extends StatelessWidget {
  const _SliderCard({
    required this.title,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String title;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
        border: Border.all(color: context.borderColor),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: context.textSecondaryColor,
                    ),
              ),
              Text(
                valueText,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            activeColor: AppColors.primary,
            inactiveColor: context.borderColor,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
