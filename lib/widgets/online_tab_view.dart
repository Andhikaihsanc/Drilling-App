import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/drilling_provider.dart';
import 'drilling_activity_card.dart';
import 'activity_empty_state.dart';
import 'drilling_activity_preview.dart';

class OnlineTabView extends StatelessWidget {
  const OnlineTabView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DrillingProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final items = provider.filteredSubmittedActivities;
        if (items.isEmpty) {
          return ActivityEmptyState(
            offline: false,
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
                  final item = items[index];
                  return DrillingActivityCard(
                    activity: item,
                    onTap: () {
                      showDrillingActivityPreview(context, activity: item);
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
