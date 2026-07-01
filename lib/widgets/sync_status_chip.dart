import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:notes_app_offline/models/sync_status.dart';

class SyncStatusChip extends StatelessWidget {
  const SyncStatusChip({super.key, required this.status});

  final SyncStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      SyncStatus.synced => (Colors.green, Icons.cloud_done_outlined),
      SyncStatus.pendingSync => (Colors.orange, Icons.cloud_upload_outlined),
      SyncStatus.conflict => (Colors.red, Icons.warning_amber_rounded),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            status.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

String formatNoteDate(DateTime date) {
  return DateFormat('MMM d, yyyy · h:mm a').format(date);
}
