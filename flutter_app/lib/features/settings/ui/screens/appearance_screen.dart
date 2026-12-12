import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/themes/theme_cubit.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/localization/locale_cubit.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';
import '../../../../core/widgets/layout/section_header.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';

import '../../logic/settings_cubit.dart';
import '../../logic/settings_state.dart';

class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  Future<void> _changeTheme(BuildContext context, ThemeMode mode) async {
    final themeCubit = context.read<ThemeCubit>();
    final settingsCubit = context.read<SettingsCubit>();

    final settings = settingsCubit.state.settings;

    if (settings == null) return;

    final saved = await settingsCubit.savePreferences(
      settings.copyWith(theme: mode.name),
    );

    if (!context.mounted) return;

    if (!saved) {
      AppSnackBar.error(context, 'Unable to save theme preference.');

      return;
    }

    await themeCubit.changeTheme(mode);

    if (!context.mounted) return;

    if (themeCubit.state != mode) {
      AppSnackBar.warning(
        context,
        'Theme saved on server but not on this device.',
      );
    }
  }

  Future<void> _changeLanguage(BuildContext context, String language) async {
    final localeCubit = context.read<LocaleCubit>();
    final settingsCubit = context.read<SettingsCubit>();

    final settings = settingsCubit.state.settings;

    if (settings == null) return;

    final saved = await settingsCubit.savePreferences(
      settings.copyWith(language: language),
    );

    if (!context.mounted) return;

    if (!saved) {
      AppSnackBar.error(context, 'Unable to save language preference.');

      return;
    }

    await localeCubit.changeLanguage(language);

    if (!context.mounted) return;

    if (localeCubit.state.languageCode != language) {
      AppSnackBar.warning(
        context,
        'Language saved on server but not on this device.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeCubit>().state;
    final locale = context.watch<LocaleCubit>().state;

    final isArabic = locale.languageCode == 'ar';

    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final enabled = !state.isBusy && state.settings != null;

        return AppScaffold(
          appBar: AppBar(
            title: Text(isArabic ? 'المظهر واللغة' : 'Appearance'),
          ),

          body: ListView(
            children: [
              SectionHeader(title: isArabic ? 'المظهر' : 'Theme'),

              AppSpacing.vertical16,

              AppCard(
                padding: EdgeInsets.zero,

                child: Column(
                  children: [
                    _ThemeTile(
                      title: isArabic ? 'الوضع الفاتح' : 'Light Mode',

                      icon: Icons.light_mode_outlined,

                      selected: theme == ThemeMode.light,

                      onTap: enabled
                          ? () => _changeTheme(context, ThemeMode.light)
                          : null,
                    ),

                    const Divider(),

                    _ThemeTile(
                      title: isArabic ? 'الوضع الداكن' : 'Dark Mode',

                      icon: Icons.dark_mode_outlined,

                      selected: theme == ThemeMode.dark,

                      onTap: enabled
                          ? () => _changeTheme(context, ThemeMode.dark)
                          : null,
                    ),

                    const Divider(),

                    _ThemeTile(
                      title: isArabic ? 'إعدادات الجهاز' : 'System Default',

                      icon: Icons.settings_brightness,

                      selected: theme == ThemeMode.system,

                      onTap: enabled
                          ? () => _changeTheme(context, ThemeMode.system)
                          : null,
                    ),
                  ],
                ),
              ),

              AppSpacing.vertical32,

              SectionHeader(title: isArabic ? 'اللغة' : 'Language'),

              AppSpacing.vertical16,

              AppCard(
                padding: EdgeInsets.zero,

                child: Column(
                  children: [
                    ListTile(
                      title: const Text('English'),

                      trailing: locale.languageCode == 'en'
                          ? Icon(
                              Icons.check_circle,
                              color: context.colorScheme.primary,
                            )
                          : null,

                      onTap: enabled
                          ? () => _changeLanguage(context, 'en')
                          : null,
                    ),

                    const Divider(),

                    ListTile(
                      title: const Text('العربية'),

                      trailing: locale.languageCode == 'ar'
                          ? Icon(
                              Icons.check_circle,
                              color: context.colorScheme.primary,
                            )
                          : null,

                      onTap: enabled
                          ? () => _changeLanguage(context, 'ar')
                          : null,
                    ),
                  ],
                ),
              ),

              if (state.isSaving) ...[
                AppSpacing.vertical24,
                const LinearProgressIndicator(),
              ],

              if (state.errorMessage != null) ...[
                AppSpacing.vertical16,

                Text(
                  state.errorMessage!,
                  style: context.textTheme.bodyMedium?.copyWith(
                    color: context.colorScheme.error,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ThemeTile extends StatelessWidget {
  const _ThemeTile({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: context.colorScheme.primary),

      title: Text(title),

      trailing: Icon(
        selected ? Icons.check_circle : Icons.radio_button_unchecked,

        color: selected
            ? context.colorScheme.primary
            : context.colorScheme.onSurfaceVariant,
      ),

      onTap: onTap,
    );
  }
}
