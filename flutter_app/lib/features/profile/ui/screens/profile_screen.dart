import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/themes/app_colors.dart';
import '../../../../core/themes/app_radius.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/extensions/string_extensions.dart';

import '../../../../core/widgets/animations/app_motion.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';
import '../../../../core/widgets/states/loading_state_widget.dart';
import '../../../../core/widgets/states/error_state_widget.dart';

import '../../../settings/logic/settings_cubit.dart';
import '../../../settings/logic/settings_state.dart';

import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _edit(BuildContext context) async {
    final cubit = context.read<SettingsCubit>();

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            BlocProvider.value(value: cubit, child: const EditProfileScreen()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        final cubit = context.read<SettingsCubit>();

        return AppScaffold(
          appBar: AppBar(title: Text(context.l10n.profile)),

          body: state.isLoading
              ? const LoadingStateWidget()
              : state.profile.isEmpty && state.errorMessage != null
              ? ErrorStateWidget(
                  message: state.errorMessage!,
                  onRetry: cubit.initialize,
                )
              : RefreshIndicator(
                  onRefresh: cubit.initialize,

                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),

                    children: [
                      FadeSlide(
                        child: _ProfileHero(
                          name: state.fullName,
                          email: state.email,
                        ),
                      ),

                      AppSpacing.vertical24,

                      Text(
                        isArabic ? 'المعلومات الشخصية' : 'Personal Information',

                        style: context.textTheme.titleLarge,
                      ),

                      AppSpacing.vertical16,

                      FadeSlide(
                        child: AppCard(
                          padding: EdgeInsets.zero,

                          child: Column(
                            children: [
                              _ProfileTile(
                                icon: Icons.person_outline,
                                title: context.l10n.fullName,
                                value: state.fullName,
                              ),

                              const Divider(),

                              _ProfileTile(
                                icon: Icons.email_outlined,
                                title: context.l10n.email,
                                value: state.email,
                              ),

                              const Divider(),

                              _ProfileTile(
                                icon: Icons.verified_user_outlined,

                                title: isArabic
                                    ? 'حالة الحساب'
                                    : 'Account status',

                                value:
                                    state.account['status']?.toString() ??
                                    (isArabic ? 'غير معروفة' : 'Unknown'),
                              ),
                            ],
                          ),
                        ),
                      ),

                      AppSpacing.vertical24,

                      PrimaryButton(
                        text: isArabic ? 'تعديل الملف الشخصي' : 'Edit Profile',

                        icon: Icons.edit_outlined,

                        onPressed: state.isBusy ? null : () => _edit(context),
                      ),

                      AppSpacing.vertical32,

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
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({required this.name, required this.email});

  final String name;
  final String email;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(30),

      decoration: BoxDecoration(
        borderRadius: AppRadius.cardRadius,

        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,

          colors: [Color(0xFF203B65), Color(0xFF111D33)],
        ),

        border: Border.all(
          color: AppColors.primaryLight.withValues(alpha: 0.18),
        ),
      ),

      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(5),

            decoration: BoxDecoration(
              shape: BoxShape.circle,

              border: Border.all(
                color: AppColors.primaryLight.withValues(alpha: 0.65),
              ),

              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  blurRadius: 24,
                ),
              ],
            ),

            child: CircleAvatar(
              radius: 43,

              backgroundColor: AppColors.primary.withValues(alpha: 0.25),

              child: Text(
                name.initials,

                style: context.textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),

          AppSpacing.vertical24,

          Text(
            name,

            textAlign: TextAlign.center,

            style: context.textTheme.headlineSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),

          AppSpacing.vertical8,

          Text(
            email,

            textAlign: TextAlign.center,

            style: const TextStyle(color: AppColors.darkTextSecondary),
          ),
        ],
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),

      leading: Container(
        padding: const EdgeInsets.all(10),

        decoration: BoxDecoration(
          color: context.colorScheme.primary.withValues(alpha: 0.10),

          borderRadius: BorderRadius.circular(AppRadius.md),
        ),

        child: Icon(icon, color: context.colorScheme.primary),
      ),

      title: Text(title),

      subtitle: Text(value),
    );
  }
}
