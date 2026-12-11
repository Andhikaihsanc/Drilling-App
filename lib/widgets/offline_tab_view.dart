import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/drilling_provider.dart';
import '../screens/drilling_form_screen.dart';
import 'drilling_activity_card.dart';
import 'activity_empty_state.dart';

class OfflineTabView extends StatelessWidget {
  final ValueChanged<String>? onSaved;

  const OfflineTabView({super.key, this.onSaved});

  @override
  Widget build(BuildContext context) {
    return Consumer<DrillingProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final items = provider.filteredDraftActivities;
        if (items.isEmpty) {
          return ActivityEmptyState(
            offline: true,
            filtered: provider.hasActiveFilters,
          );
        }

        return RefreshIndicator(
          onRefresh: provider.loadAllActivities,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 88),
                physics: const AlwaysScrollableScrollPhysics(),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final draftItem = items[index];
                  return DrillingActivityCard(
                    activity: draftItem,
                    onDelete: draftItem.id == null
                        ? null
                        : () async {
                            final id = draftItem.id;
                            if (id == null) return;
                            final confirmed = await showDialog<bool>(
                              context: context,
                              builder: (dialogContext) => AlertDialog(
                                title: const Text('Delete draft?'),
                                content: const Text(
                                  'This draft will be permanently deleted. This action cannot be undone.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, false),
                                    child: const Text('Cancel'),
                                  ),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      foregroundColor: Theme.of(dialogContext)
                                          .colorScheme
                                          .error,
                                    ),
                                    onPressed: () =>
                                        Navigator.pop(dialogContext, true),
                                    child: const Text('Delete draft'),
                                  ),
                                ],
                              ),
                            );
                            if (confirmed != true || !context.mounted) return;
                            final messenger = ScaffoldMessenger.of(context);
                            try {
                              final deleted = await provider.deleteDraft(id);
                              if (messenger.mounted) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      deleted
                                          ? 'Draft deleted.'
                                          : 'Draft is no longer available.',
                                    ),
                                  ),
                                );
                              }
                            } catch (_) {
                              if (messenger.mounted) {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Unable to delete draft. Please try again.',
                                    ),
                                  ),
                                );
                              }
                            }
                          },
                    onTap: () async {
                      final result = await Navigator.push<String>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              DrillingFormScreen(initialActivity: draftItem),
                        ),
                      );
                      if (!context.mounted || result == null) return;
                      if (onSaved != null) {
                        onSaved!(result);
                        return;
                      }
                      DefaultTabController.maybeOf(context)
                          ?.animateTo(result == 'submitted' ? 1 : 0);
                    },
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
