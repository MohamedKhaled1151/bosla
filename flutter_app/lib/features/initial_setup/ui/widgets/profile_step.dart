import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../logic/initial_setup_cubit.dart';
import '../../logic/initial_setup_state.dart';

class ProfileStep extends StatefulWidget {
  const ProfileStep({super.key});

  @override
  State<ProfileStep> createState() => _ProfileStepState();
}

class _ProfileStepState extends State<ProfileStep> {
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;

  @override
  void initState() {
    super.initState();

    final state = context.read<InitialSetupCubit>().state;

    _firstNameController = TextEditingController(text: state.firstName);

    _lastNameController = TextEditingController(text: state.lastName);
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<InitialSetupCubit>();
    final theme = Theme.of(context);

    return BlocBuilder<InitialSetupCubit, InitialSetupState>(
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('First name', style: theme.textTheme.titleSmall),

            SizedBox(height: 10.h),

            TextField(
              controller: _firstNameController,
              enabled: !state.isLoading,
              onChanged: cubit.updateFirstName,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              maxLength: 100,
              autofillHints: const [AutofillHints.givenName],
              decoration: const InputDecoration(
                hintText: 'Enter your first name',
                prefixIcon: Icon(Icons.person_outline),
                counterText: '',
              ),
            ),

            SizedBox(height: 24.h),

            Text('Last name', style: theme.textTheme.titleSmall),

            SizedBox(height: 10.h),

            TextField(
              controller: _lastNameController,
              enabled: !state.isLoading,
              onChanged: cubit.updateLastName,
              textCapitalization: TextCapitalization.words,
              maxLength: 100,
              autofillHints: const [AutofillHints.familyName],
              decoration: const InputDecoration(
                hintText: 'Enter your last name',
                prefixIcon: Icon(Icons.person_outline),
                counterText: '',
              ),
            ),

            SizedBox(height: 28.h),

            Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16.r),
                color: theme.colorScheme.primary.withValues(alpha: 0.06),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline, color: theme.colorScheme.primary),

                  SizedBox(width: 12.w),

                  Expanded(
                    child: Text(
                      'Bosla uses your profile to make your '
                      'experience more personal.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
