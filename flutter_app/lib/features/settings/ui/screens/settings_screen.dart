import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/constants/app_constants.dart';

import '../../../../core/themes/app_spacing.dart';
import '../../../../core/themes/theme_cubit.dart';

import '../../../../core/localization/locale_cubit.dart';
import '../../../../core/services/auth_session_service.dart';
import '../../../../core/data/repositories/auth/auth_repository.dart';

import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';
import '../../../../core/widgets/layout/section_header.dart';
import '../../../../core/widgets/feedback/app_dialog.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';
import '../../../../core/widgets/inputs/app_password_field.dart';
import '../../../../core/widgets/states/loading_state_widget.dart';
import '../../../../core/widgets/states/error_state_widget.dart';

import '../../../profile/ui/screens/profile_screen.dart';

import '../../logic/settings_cubit.dart';
import '../../logic/settings_state.dart';

import 'appearance_screen.dart';
import 'planning_preferences_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _accountBusy = false;

  Future<void> _open(Widget screen) async {
    final cubit = context.read<SettingsCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(value: cubit, child: screen),
      ),
    );
  }

  Future<void> _accountAction(Future<void> Function() action) async {
    if (_accountBusy) return;

    setState(() => _accountBusy = true);

    try {
      await action();
    } catch (_) {
      if (mounted) {
        AppSnackBar.error(context, 'Unable to complete account operation.');
      }
    } finally {
      if (mounted) {
        setState(() => _accountBusy = false);
      }
    }
  }

  Future<void> _logout({bool allDevices = false}) async {
    final confirmed = await AppDialog.confirm(
      context,

      title: allDevices ? 'Sign out from all devices?' : context.l10n.logout,

      message: allDevices
          ? 'All your active sessions will be revoked.'
          : 'You will need to sign in again.',

      confirmText: context.l10n.logout,
      cancelText: context.l10n.cancel,
      isDestructive: true,
    );

    if (!mounted || !confirmed) return;

    await _accountAction(() async {
      final session = getIt<AuthSessionService>();

      if (allDevices) {
        await getIt<AuthRepository>().logoutAll();
        await session.clearSession();
      } else {
        await session.logout();
      }
    });
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final next = TextEditingController();
    final confirmation = TextEditingController();

    final formKey = GlobalKey<FormState>();

    try {
      final result = await showDialog<(String, String)>(
        context: context,

        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Change Password'),

            content: SingleChildScrollView(
              child: Form(
                key: formKey,

                child: Column(
                  mainAxisSize: MainAxisSize.min,

                  children: [
                    AppPasswordField(
                      controller: current,
                      label: 'Current password',

                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Enter current password';
                        }

                        return null;
                      },
                    ),

                    AppSpacing.vertical16,

                    AppPasswordField(
                      controller: next,
                      label: 'New password',

                      validator: (value) {
                        if (value == null ||
                            value.length < AppConstants.minPasswordLength ||
                            value.length > AppConstants.maxPasswordLength) {
                          return 'Use 15–128 characters';
                        }

                        return null;
                      },
                    ),

                    AppSpacing.vertical16,

                    AppPasswordField(
                      controller: confirmation,
                      label: context.l10n.confirmPassword,

                      validator: (value) {
                        return value != next.text
                            ? 'Passwords do not match'
                            : null;
                      },
                    ),
                  ],
                ),
              ),
            ),

            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),

                child: Text(context.l10n.cancel),
              ),

              ElevatedButton(
                onPressed: () {
                  if (formKey.currentState!.validate()) {
                    Navigator.pop(dialogContext, (current.text, next.text));
                  }
                },

                child: Text(context.l10n.save),
              ),
            ],
          );
        },
      );

      if (!mounted || result == null) return;

      await _accountAction(() async {
        await getIt<AuthRepository>().changePassword(
          currentPassword: result.$1,
          newPassword: result.$2,
        );

        if (mounted) {
          AppSnackBar.success(
            context,
            'Password changed. Please sign in again.',
          );
        }

        await getIt<AuthSessionService>().clearSession();
      });
    } finally {
      current.dispose();
      next.dispose();
      confirmation.dispose();
    }
  }

  Future<void> _closeAccount({required bool delete}) async {
    final confirmed = await AppDialog.confirm(
      context,

      title: delete ? 'Delete account permanently?' : 'Deactivate account?',

      message: delete
          ? 'This request permanently deletes your account '
                'according to the server deletion policy.'
          : 'Your account will be deactivated and '
                'you will be signed out.',

      confirmText: delete ? 'Delete Account' : 'Deactivate',
      cancelText: context.l10n.cancel,
      isDestructive: true,
    );

    if (!mounted || !confirmed) return;

    final controller = TextEditingController();

    try {
      final password = await showDialog<String>(
        context: context,

        builder: (dialogContext) => AlertDialog(
          title: const Text('Confirm your password'),

          content: AppPasswordField(controller: controller),

          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),

              child: Text(context.l10n.cancel),
            ),

            ElevatedButton(
              onPressed: () {
                if (controller.text.isNotEmpty) {
                  Navigator.pop(dialogContext, controller.text);
                }
              },

              child: Text(context.l10n.confirm),
            ),
          ],
        ),
      );

      if (!mounted || password == null || password.isEmpty) {
        return;
      }

      await _accountAction(() async {
        final repository = getIt<AuthRepository>();

        if (delete) {
          await repository.deleteAccount(password);
        } else {
          await repository.deactivateAccount(password);
        }

        await getIt<AuthSessionService>().clearSession();
      });
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeCubit>().state;

    final locale = context.watch<LocaleCubit>().state;

    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final cubit = context.read<SettingsCubit>();
        final settings = state.settings;

        final enabled = !state.isBusy && !_accountBusy && settings != null;

        return AppScaffold(
          appBar: AppBar(title: Text(context.l10n.settings)),

          body: state.isLoading && settings == null
              ? const LoadingStateWidget()
              : settings == null
              ? ErrorStateWidget(
                  message: state.errorMessage ?? 'Unable to load settings.',
                  onRetry: cubit.initialize,
                )
              : RefreshIndicator(
                  onRefresh: cubit.initialize,

                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),

                    children: [
                      AppCard(
                        onTap: enabled
                            ? () => _open(const ProfileScreen())
                            : null,

                        child: ListTile(
                          contentPadding: EdgeInsets.zero,

                          leading: const CircleAvatar(
                            child: Icon(Icons.person_outline),
                          ),

                          title: Text(state.fullName),
                          subtitle: Text(state.email),

                          trailing: const Icon(Icons.chevron_right),
                        ),
                      ),

                      AppSpacing.vertical24,

                      const SectionHeader(title: 'General'),

                      AppSpacing.vertical16,

                      AppCard(
                        padding: EdgeInsets.zero,

                        child: Column(
                          children: [
                            _tile(
                              icon: Icons.palette_outlined,
                              title: context.l10n.theme,

                              subtitle: switch (themeMode) {
                                ThemeMode.light => context.l10n.lightMode,
                                ThemeMode.dark => context.l10n.darkMode,
                                ThemeMode.system => context.l10n.systemMode,
                              },

                              onTap: enabled
                                  ? () => _open(const AppearanceScreen())
                                  : null,
                            ),

                            const Divider(),

                            _tile(
                              icon: Icons.language,

                              title: context.l10n.language,

                              subtitle: locale.languageCode == 'ar'
                                  ? 'العربية'
                                  : 'English',

                              onTap: enabled
                                  ? () => _open(const AppearanceScreen())
                                  : null,
                            ),

                            const Divider(),

                            SwitchListTile(
                              title: Text(context.l10n.notifications),

                              subtitle: const Text('Notification preference'),

                              secondary: const Icon(
                                Icons.notifications_outlined,
                              ),

                              value: settings.notificationsEnabled,

                              onChanged: enabled
                                  ? (value) {
                                      cubit.savePreferences(
                                        settings.copyWith(
                                          notificationsEnabled: value,
                                        ),
                                      );
                                    }
                                  : null,
                            ),
                          ],
                        ),
                      ),

                      AppSpacing.vertical24,

                      const SectionHeader(title: 'Planning & Intelligence'),

                      AppSpacing.vertical16,

                      AppCard(
                        padding: EdgeInsets.zero,

                        child: _tile(
                          icon: Icons.auto_awesome,

                          title: 'Planning Preferences',

                          subtitle:
                              '${settings.dailyProductiveMinutes} min daily capacity',

                          onTap: enabled
                              ? () => _open(
                                  PlanningPreferencesScreen(settings: settings),
                                )
                              : null,
                        ),
                      ),

                      AppSpacing.vertical24,

                      const SectionHeader(title: 'Account & Security'),

                      AppSpacing.vertical16,

                      AppCard(
                        padding: EdgeInsets.zero,

                        child: Column(
                          children: [
                            _tile(
                              icon: Icons.lock_outline,
                              title: 'Change Password',
                              onTap: enabled ? _changePassword : null,
                            ),

                            const Divider(),

                            _tile(
                              icon: Icons.devices_outlined,
                              title: 'Sign Out All Devices',
                              onTap: enabled
                                  ? () => _logout(allDevices: true)
                                  : null,
                            ),

                            const Divider(),

                            _tile(
                              icon: Icons.person_off_outlined,
                              title: 'Deactivate Account',
                              destructive: true,
                              onTap: enabled
                                  ? () => _closeAccount(delete: false)
                                  : null,
                            ),

                            const Divider(),

                            _tile(
                              icon: Icons.delete_outline,
                              title: 'Delete Account',
                              destructive: true,
                              onTap: enabled
                                  ? () => _closeAccount(delete: true)
                                  : null,
                            ),
                          ],
                        ),
                      ),

                      AppSpacing.vertical24,

                      AppCard(
                        padding: EdgeInsets.zero,

                        child: _tile(
                          icon: Icons.logout,
                          title: context.l10n.logout,
                          destructive: true,
                          onTap: enabled ? () => _logout() : null,
                        ),
                      ),

                      if (state.isSaving || _accountBusy) ...[
                        AppSpacing.vertical16,
                        const LinearProgressIndicator(),
                      ],

                      if (state.errorMessage != null) ...[
                        AppSpacing.vertical16,

                        Text(
                          state.errorMessage!,
                          style: TextStyle(color: context.colorScheme.error),
                        ),
                      ],

                      AppSpacing.vertical32,

                      Text(
                        'Bosla',
                        textAlign: TextAlign.center,
                        style: context.textTheme.titleMedium,
                      ),

                      Text(
                        context.l10n.appTagline,
                        textAlign: TextAlign.center,
                        style: context.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback? onTap,
    bool destructive = false,
  }) {
    final color = destructive
        ? context.colorScheme.error
        : context.colorScheme.onSurface;

    return ListTile(
      leading: Icon(icon, color: color),

      title: Text(title, style: TextStyle(color: color)),

      subtitle: subtitle == null ? null : Text(subtitle),

      trailing: const Icon(Icons.chevron_right),

      onTap: onTap,
    );
  }
}
