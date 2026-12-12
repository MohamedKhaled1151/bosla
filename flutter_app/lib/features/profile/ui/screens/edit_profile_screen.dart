import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/inputs/app_text_field.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';
import '../../../../core/widgets/feedback/app_snackbar.dart';

import '../../../settings/logic/settings_cubit.dart';
import '../../../settings/logic/settings_state.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _firstName;
  late final TextEditingController _lastName;

  @override
  void initState() {
    super.initState();

    final profile = context.read<SettingsCubit>().state.profile;

    _firstName = TextEditingController(
      text: profile['first_name'] as String? ?? '',
    );

    _lastName = TextEditingController(
      text: profile['last_name'] as String? ?? '',
    );
  }

  @override
  void dispose() {
    _firstName.dispose();
    _lastName.dispose();

    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    context.hideKeyboard();

    final success = await context.read<SettingsCubit>().updateProfile(
      firstName: _firstName.text,
      lastName: _lastName.text,
    );

    if (!mounted || !success) return;

    AppSnackBar.success(context, 'Profile updated.');

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, SettingsState>(
      builder: (context, state) {
        return AppScaffold(
          appBar: AppBar(title: Text(context.l10n.edit)),

          body: Form(
            key: _formKey,

            child: ListView(
              children: [
                AppTextField(
                  controller: _firstName,
                  label: 'First name',
                  prefixIcon: Icons.person_outline,
                  enabled: !state.isBusy,
                  maxLength: AppConstants.maxNameLength,

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter your first name';
                    }

                    return null;
                  },
                ),

                AppSpacing.vertical16,

                AppTextField(
                  controller: _lastName,
                  label: 'Last name',
                  prefixIcon: Icons.person_outline,
                  enabled: !state.isBusy,
                  maxLength: AppConstants.maxNameLength,

                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter your last name';
                    }

                    return null;
                  },
                ),

                AppSpacing.vertical16,

                AppTextField(
                  controller: null,
                  label: context.l10n.email,
                  hint: state.email,
                  readOnly: true,
                  prefixIcon: Icons.email_outlined,
                ),

                if (state.errorMessage != null) ...[
                  AppSpacing.vertical16,

                  Text(
                    state.errorMessage!,
                    style: TextStyle(color: context.colorScheme.error),
                  ),
                ],

                AppSpacing.vertical32,

                PrimaryButton(
                  text: context.l10n.save,
                  isLoading: state.isSaving,
                  onPressed: state.isBusy ? null : _save,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
