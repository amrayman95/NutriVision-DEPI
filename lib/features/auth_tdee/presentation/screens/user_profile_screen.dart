import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/custom_primary_button.dart';
import '../../../../core/widgets/macro_badge.dart';
import '../../../../core/widgets/theme_mode_selector.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/tdee_calculator_cubit.dart';

class UserProfileScreen extends StatelessWidget {
  const UserProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        title: const Text('الملف الشخصي والأهداف'),
        actions: [
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: () {
              final authCubit = context.read<AuthCubit>();
              Navigator.of(context).popUntil((route) => route.isFirst);
              authCubit.logout();
            },
            icon: const Icon(Icons.logout_rounded, color: AppColors.fats),
          ),
        ],
      ),
      body: BlocBuilder<TdeeCalculatorCubit, TdeeCalculatorState>(
        builder: (context, state) {
          final profile = state.profile;
          final cubit = context.read<TdeeCalculatorCubit>();

          return ListView(
            padding: const EdgeInsets.all(AppDimensions.screenPadding),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.cardBorderRadius),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.primaryGlow,
                      child: Text(
                        profile.name.isNotEmpty ? profile.name[0] : 'ن',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      profile.name,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      profile.email,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.textSecondaryColor,
                          ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'الهدف الحالي: ${profile.targetCalories.round()} سعرة يومياً',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: MacroBadge(
                            label: 'بروتين',
                            grams: profile.targetProteinGrams,
                            color: AppColors.protein,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: MacroBadge(
                            label: 'كارب',
                            grams: profile.targetCarbsGrams,
                            color: AppColors.carbs,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: MacroBadge(
                            label: 'دهون',
                            grams: profile.targetFatsGrams,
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
              Container(
                padding: const EdgeInsets.all(14),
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
                        const Text('الوزن الحالي'),
                        Text(
                          '${profile.weightKg.round()} كجم',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      value: profile.weightKg.clamp(40, 160),
                      min: 40,
                      max: 160,
                      activeColor: AppColors.primary,
                      onChanged: (v) =>
                          cubit.updateInputs(weightKg: v.roundToDouble()),
                    ),
                    const SizedBox(height: 8),
                    const Text('الهدف الغذائي'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final goal in FitnessGoal.values)
                          ChoiceChip(
                            label: Text(goal.labelAr),
                            selected: profile.goal == goal,
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color: profile.goal == goal
                                  ? AppColors.onPrimary
                                  : context.textPrimaryColor,
                            ),
                            onSelected: (_) => cubit.updateInputs(goal: goal),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text('مستوى النشاط'),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<ActivityLevel>(
                      initialValue: profile.activityLevel,
                      isExpanded: true,
                      dropdownColor: context.surfaceColor,
                      items: [
                        for (final level in ActivityLevel.values)
                          DropdownMenuItem(
                            value: level,
                            child: Text(
                              level.labelAr,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) cubit.updateInputs(activityLevel: v);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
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
                      'مظهر التطبيق',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: context.textPrimaryColor,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'اختر الوضع التلقائي (حسب النظام)، الفاتح، أو الداكن',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.textSecondaryColor,
                          ),
                    ),
                    const SizedBox(height: 12),
                    const ThemeModeSelector(),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Material(
                color: context.surfaceColor,
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(AppDimensions.cardBorderRadius),
                  side: BorderSide(color: context.borderColor),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
                      child: Text(
                        'الخصوصية والحساب',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: context.textPrimaryColor,
                            ),
                      ),
                    ),
                    ListTile(
                      leading: const Icon(
                        Icons.privacy_tip_outlined,
                        color: AppColors.primary,
                      ),
                      title: const Text('سياسة الخصوصية وإخلاء المسؤولية الطبية'),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => _showPrivacyDialog(context),
                    ),
                    Divider(height: 1, color: context.borderColor),
                    ListTile(
                      key: const Key('delete_account_button'),
                      leading: const Icon(
                        Icons.delete_forever_rounded,
                        color: AppColors.fats,
                      ),
                      title: const Text(
                        'حذف الحساب نهائياً',
                        style: TextStyle(
                          color: AppColors.fats,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        'يمسح حسابك وسجلاتك من السحابة والجهاز',
                        style: TextStyle(
                          color: context.textSecondaryColor,
                          fontSize: 12,
                        ),
                      ),
                      onTap: () => _confirmDeleteAccount(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              CustomPrimaryButton(
                label: 'حفظ التعديلات',
                isLoading: state.isSaving,
                icon: Icons.save_rounded,
                onPressed: () async {
                  final updated = await cubit.saveGoalSettings();
                  if (!context.mounted) return;
                  await context.read<AuthCubit>().updateSessionProfile(updated);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم تحديث الأهداف والماكروز بنجاح'),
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

  Future<void> _showPrivacyDialog(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('سياسة الخصوصية وإخلاء المسؤولية'),
        content: const SingleChildScrollView(
          child: Text(
            '• الخصوصية: بيانات حسابك، أهدافك، يومياتك، وأوزانك محفوظة لك وحدك بشكل آمن عبر Firebase ولا يتم مشاركتها مع أي طرف ثالث أو استخدامها للإعلانات.\n\n'
            '• تحليل الصور: صور الوجبات تُعالج فقط لتقدير المكونات والسعرات عبر الذكاء الاصطناعي ولا يتم الاحتفاظ بها كملفات عامة.\n\n'
            '• إخلاء المسؤولية الطبية: القيم الغذائية والسعرات المحسوبة في NutriVision هي تقديرات استرشادية لمتابعة نمط الحياة الصحي واللياقة، ولا تُعد بديلاً عن استشارة الطبيب أو أخصائي التغذية العلاجية في الحالات المرضية.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('فهمت'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteAccount(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('تأكيد حذف الحساب'),
        content: const Text(
          'هل أنت متأكد من رغبتك في حذف حسابك نهائياً؟ سيتم مسح جميع وجباتك اليومية، أوزانك، وأهدافك من السحابة ومن هذا الجهاز ولا يمكن التراجع عن هذه الخطوة.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            key: const Key('confirm_delete_account_button'),
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.fats),
            child: const Text('نعم، احذف الحساب'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final authCubit = context.read<AuthCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final error = await authCubit.deleteAccount();
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    navigator.popUntil((route) => route.isFirst);
  }
}
