import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/data/models/activity/activity_model.dart';

class ActivityCard extends StatelessWidget {
  const ActivityCard({
    super.key,
    required this.activity,
    required this.onEdit,
    required this.onArchive,
    this.categoryName,
  });

  final ActivityModel activity;
  final String? categoryName;

  final VoidCallback onEdit;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) {
    final color = Color(
      int.tryParse('FF${activity.color.replaceFirst('#', '')}', radix: 16) ??
          0xFF64748B,
    );

    return Card(
      margin: EdgeInsets.only(bottom: 12.h),
      child: ListTile(
        contentPadding: EdgeInsets.all(12.w),
        leading: Container(
          width: 48.w,
          height: 48.w,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14.r),
          ),
          child: Icon(Icons.bolt_outlined, color: color),
        ),
        title: Text(activity.name),
        subtitle: Text(
          categoryName ?? activity.description ?? 'Personal activity',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        onTap: onEdit,
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              onEdit();
            } else {
              onArchive();
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(
              value: 'archive',
              child: Text(activity.isArchived ? 'Restore' : 'Archive'),
            ),
          ],
        ),
      ),
    );
  }
}
