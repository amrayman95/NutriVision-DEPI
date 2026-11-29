import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/custom_primary_button.dart';
import '../../../../core/widgets/macro_badge.dart';
import '../../domain/entities/user_profile_entity.dart';

class TdeeResultScreen extends StatelessWidget {
  const TdeeResultScreen({
    super.key,
    required this.profile,
    required this.onStartApp,
  });

  final UserProfileEntity profile;
  final VoidCallback onStartApp;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(title: const Text('خطتك الغذائية المخصصة')),
      body: Padding(
        padding: const EdgeInsets.all(AppDimensions.screenPadding),
        child: Column(
          children: [
            const Spacer(),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius:
                    BorderRadius.circular(AppDimensions.cardBorderRadius),
                border: Border.all(color: AppColors.primary, width: 1.5),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.local_fire_department_rounded,
                    color: AppColors.primary,
                    size: 48,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'هدف السعرات اليومي',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: context.textSecondaryColor,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${profile.targetCalories.round()} kcal',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'معدل الأيض الأساسي (BMR): ${profile.bmr.round()} • الحرق اليومي: ${profile.tdee.round()}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.textSecondaryColor,
                        ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: MacroBadge(
                          label: 'بروتين',
                          grams: profile.targetProteinGrams,
                          color: AppColors.protein,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MacroBadge(
                          label: 'كارب',
                          grams: profile.targetCarbsGrams,
                          color: AppColors.carbs,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MacroBadge(
                          label: 'دهون',
                          grams: profile.targetFatsGrams,
                          color: AppColors.fats,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Spacer(),
            CustomPrimaryButton(
              label: 'ابدأ رحلتك الآن',
              icon: Icons.rocket_launch_rounded,
              onPressed: onStartApp,
            ),
          ],
        ),
      ),
    );
  }
}
