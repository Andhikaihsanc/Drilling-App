import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/drilling_provider.dart';
import 'drilling_activity_card.dart';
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

        final items = provider.submittedActivities;
        if (items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Belum ada aktivitas drilling yang disubmit.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: provider.loadAllActivities,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  return DrillingActivityCard(
                    activity: item,
                    onTap: () {
                      showDrillingActivityPreview(
                        context,
                        activity: item,
                      );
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