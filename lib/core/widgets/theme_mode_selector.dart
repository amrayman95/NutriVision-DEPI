import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimensions.dart';
import '../theme/theme_cubit.dart';

/// 3-option Theme Mode selector: System default, Light, and Dark.
class ThemeModeSelector extends StatelessWidget {
  const ThemeModeSelector({super.key, this.cubit});

  final ThemeCubit? cubit;

  static const List<({ThemeMode mode, String label, IconData icon, String keyId})>
      _options = [
    (
      mode: ThemeMode.system,
      label: 'النظام',
      icon: Icons.brightness_auto_rounded,
      keyId: 'theme_option_system',
    ),
    (
      mode: ThemeMode.light,
      label: 'فاتح',
      icon: Icons.light_mode_rounded,
      keyId: 'theme_option_light',
    ),
    (
      mode: ThemeMode.dark,
      label: 'داكن',
      icon: Icons.dark_mode_rounded,
      keyId: 'theme_option_dark',
    ),
  ];

  static String labelFor(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => 'تلقائي (النظام)',
      ThemeMode.light => 'الوضع الفاتح',
      ThemeMode.dark => 'الوضع الداكن',
    };
  }

  static IconData iconFor(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.system => Icons.brightness_auto_rounded,
      ThemeMode.light => Icons.light_mode_rounded,
      ThemeMode.dark => Icons.dark_mode_rounded,
    };
  }

  static ThemeCubit? _maybeCubit(BuildContext context) {
    try {
      return context.read<ThemeCubit>();
    } catch (_) {
      return null;
    }
  }

  static Future<void> showBottomSheet(BuildContext context) {
    final themeCubit = _maybeCubit(context);
    if (themeCubit == null) return Future.value();
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        final resolvedCubit = _maybeCubit(sheetCtx) ?? themeCubit;
        return Material(
          color: sheetCtx.surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'مظهر التطبيق',
                  style: Theme.of(sheetCtx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: sheetCtx.textPrimaryColor,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'اختر الوضع المناسب أو اتركه يتبع إعدادات جهازك تلقائياً',
                  style: Theme.of(sheetCtx).textTheme.bodySmall?.copyWith(
                        color: sheetCtx.textSecondaryColor,
                      ),
                ),
                const SizedBox(height: 16),
                ThemeModeSelector(cubit: resolvedCubit),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeCubit = cubit ?? _maybeCubit(context);
    if (themeCubit == null) {
      return _buildSelector(context, ThemeMode.system, null);
    }
    return BlocBuilder<ThemeCubit, ThemeMode>(
      bloc: themeCubit,
      builder: (context, activeMode) =>
          _buildSelector(context, activeMode, themeCubit),
    );
  }

  Widget _buildSelector(
    BuildContext context,
    ThemeMode activeMode,
    ThemeCubit? cubit,
  ) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.bgColor,
        borderRadius: BorderRadius.circular(AppDimensions.buttonBorderRadius),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: _options.map((opt) {
          final selected = opt.mode == activeMode;
          return Expanded(
            child: InkWell(
              key: Key(opt.keyId),
              borderRadius: BorderRadius.circular(
                AppDimensions.buttonBorderRadius - 2,
              ),
              onTap: cubit == null ? null : () => cubit.setThemeMode(opt.mode),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 6,
                ),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(
                    AppDimensions.buttonBorderRadius - 2,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      opt.icon,
                      size: 16,
                      color: selected
                          ? AppColors.onPrimary
                          : context.textSecondaryColor,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        opt.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w600,
                          color: selected
                              ? AppColors.onPrimary
                              : context.textPrimaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
