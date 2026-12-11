import 'package:flutter/material.dart';

class ActivityEmptyState extends StatelessWidget {
  final bool offline;
  final bool filtered;
  const ActivityEmptyState({
    super.key,
    required this.offline,
    this.filtered = false,
  });
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                filtered
                    ? Icons.search_off
                    : (offline ? Icons.edit_note : Icons.cloud_done_outlined),
                size: 32,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              filtered
                  ? 'No matching activities'
                  : (offline ? 'No drafts yet' : 'No submissions yet'),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              filtered
                  ? 'Try a different Hole ID, status, or date range.'
                  : (offline
                        ? 'Activities saved as drafts will appear here.'
                        : 'Submitted activities will appear here.'),
              textAlign: TextAlign.center,
              style: TextStyle(color: colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
