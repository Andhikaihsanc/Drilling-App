import 'package:flutter/material.dart';

import '../app_theme.dart';

class ActivityEmptyState extends StatelessWidget {
  final bool offline;
  const ActivityEmptyState({super.key, required this.offline});
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppTheme.tint,
              shape: BoxShape.circle,
            ),
            child: Icon(
              offline ? Icons.edit_note : Icons.cloud_done_outlined,
              size: 32,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            offline ? 'No drafts yet' : 'No submissions yet',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            offline
                ? 'Activities saved as drafts will appear here.'
                : 'Submitted activities will appear here.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.muted),
          ),
        ],
      ),
    ),
  );
}
