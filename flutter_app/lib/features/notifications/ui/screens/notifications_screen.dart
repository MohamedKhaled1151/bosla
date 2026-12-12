import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/themes/app_spacing.dart';
import '../../../../core/utils/extensions/context_extensions.dart';

import '../../../../core/widgets/cards/app_card.dart';
import '../../../../core/widgets/layout/app_scaffold.dart';
import '../../../../core/widgets/layout/app_header.dart';
import '../../../../core/widgets/states/empty_state_widget.dart';
import '../../../../core/widgets/states/error_state_widget.dart';
import '../../../../core/widgets/states/loading_state_widget.dart';

import '../../logic/notifications_cubit.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<NotificationsCubit>();

    return BlocBuilder<NotificationsCubit, NotificationsState>(
      builder: (context, state) {
        return AppScaffold(
          appBar: AppBar(
            title: Text(context.l10n.notifications),

            actions: [
              TextButton(
                onPressed:
                    state.isLoading || state.isSaving || state.items.isEmpty
                    ? null
                    : cubit.markAllRead,

                child: const Text('Read all'),
              ),
            ],
          ),

          body: state.isLoading
              ? const LoadingStateWidget()
              : state.error != null && state.items.isEmpty
              ? ErrorStateWidget(message: state.error!, onRetry: cubit.load)
              : state.items.isEmpty
              ? EmptyStateWidget(
                  title: 'You are all caught up',
                  description: 'Your notifications will appear here.',
                  icon: Icons.notifications_none,
                  actionText: context.l10n.retry,
                  onAction: cubit.load,
                )
              : RefreshIndicator(
                  onRefresh: cubit.load,

                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),

                    children: [
                      AppHeader(
                        title: 'Your Updates',

                        subtitle: '${state.unreadCount} unread notifications',
                      ),

                      AppSpacing.vertical24,

                      if (state.isSaving) const LinearProgressIndicator(),

                      if (state.error != null)
                        Text(
                          state.error!,
                          style: TextStyle(color: context.colorScheme.error),
                        ),

                      ...state.items.map((item) {
                        final read = NotificationsState.isRead(item);

                        final id = item['id']?.toString();

                        return Padding(
                          padding: AppSpacing.cardPadding.copyWith(
                            left: 0,
                            right: 0,
                            top: 0,
                          ),

                          child: AppCard(
                            borderColor: read
                                ? null
                                : context.colorScheme.primary,

                            onTap: state.isSaving || read || id == null
                                ? null
                                : () => cubit.markRead(id),

                            child: ListTile(
                              contentPadding: EdgeInsets.zero,

                              leading: Icon(
                                read
                                    ? Icons.notifications_none
                                    : Icons.notifications_active,

                                color: context.colorScheme.primary,
                              ),

                              title: Text(
                                item['title']?.toString() ?? 'Notification',
                              ),

                              subtitle: Text(
                                item['message']?.toString() ??
                                    item['body']?.toString() ??
                                    '',
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
        );
      },
    );
  }
}
