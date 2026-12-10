import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/drilling_provider.dart';
import '../screens/drilling_form_screen.dart';
import 'drilling_activity_card.dart';
import 'drilling_activity_preview.dart';

class OfflineTabView extends StatelessWidget {
  const OfflineTabView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<DrillingProvider>(
      builder: (context, provider, _) {
        if (provider.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        final items = provider.draftActivities;
        if (items.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Belum ada aktivitas drilling berstatus draft.',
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
                  final draftItem = items[index];
                  return DrillingActivityCard(
                    activity: draftItem,
                    onTap: () {
                      showDrillingActivityPreview(
                        context,
                        activity: draftItem,
                        onEdit: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DrillingFormScreen(
                                initialActivity: draftItem,
                              ),
                            ),
                          );
                        },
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