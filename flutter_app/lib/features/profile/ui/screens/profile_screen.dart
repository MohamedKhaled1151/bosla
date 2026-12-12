import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/themes/app_spacing.dart';

import '../../../../core/utils/extensions/context_extensions.dart';
import '../../../../core/utils/extensions/string_extensions.dart';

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
                      AppCard(
                        child: Column(
                          children: [
                            CircleAvatar(
                              radius: AppSizes.avatarLarge / 2,

                              backgroundColor:
                                  context.colorScheme.primaryContainer,

                              child: Text(
                                state.fullName.initials,

                                style: context.textTheme.headlineMedium
                                    ?.copyWith(
                                      color: context
                                          .colorScheme
                                          .onPrimaryContainer,
                                    ),
                              ),
                            ),

                            AppSpacing.vertical16,

                            Text(
                              state.fullName,
                              style: context.textTheme.headlineSmall,
                            ),

                            AppSpacing.vertical8,

                            Text(
                              state.email,
                              style: context.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),

                      AppSpacing.vertical24,

                      AppCard(
                        padding: EdgeInsets.zero,

                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.person_outline),
                              title: Text(context.l10n.fullName),
                              subtitle: Text(state.fullName),
                            ),

                            const Divider(),

                            ListTile(
                              leading: const Icon(Icons.email_outlined),
                              title: Text(context.l10n.email),
                              subtitle: Text(state.email),
                            ),

                            const Divider(),

                            ListTile(
                              leading: const Icon(Icons.verified_user_outlined),
                              title: const Text('Account status'),
                              subtitle: Text(
                                state.account['status']?.toString() ??
                                    'Unknown',
                              ),
                            ),
                          ],
                        ),
                      ),

                      AppSpacing.vertical24,

                      PrimaryButton(
                        text: 'Edit Profile',
                        icon: Icons.edit_outlined,
                        onPressed: state.isBusy ? null : () => _edit(context),
                      ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
