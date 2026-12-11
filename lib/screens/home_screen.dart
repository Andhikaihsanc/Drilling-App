import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_theme.dart';
import '../providers/drilling_provider.dart';
import '../widgets/offline_tab_view.dart';
import '../widgets/online_tab_view.dart';
import 'drilling_form_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DrillingProvider>();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(title: const Text('Drilling Activities')),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Container(
                color: Colors.white,
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 688),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Manage and record drilling activities.',
                          style: TextStyle(color: AppTheme.muted),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.tint,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: TabBar(
                            indicatorSize: TabBarIndicatorSize.tab,
                            dividerColor: Colors.transparent,
                            labelColor: AppTheme.primary,
                            unselectedLabelColor: AppTheme.muted,
                            labelPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                            ),
                            labelStyle: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            indicator: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            tabs: [
                              Tab(
                                height: 34,
                                text:
                                    'Offline (${provider.draftActivities.length})',
                              ),
                              Tab(
                                height: 34,
                                text:
                                    'Online (${provider.submittedActivities.length})',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Expanded(
                child: TabBarView(
                  children: [OfflineTabView(), OnlineTabView()],
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: Builder(
          builder: (fabContext) => FloatingActionButton.extended(
            onPressed: () async {
              final result = await Navigator.push<String>(
                fabContext,
                MaterialPageRoute(
                  builder: (_) => const DrillingFormScreen(),
                ),
              );
              if (!fabContext.mounted || result == null) return;
              DefaultTabController.of(
                fabContext,
              ).animateTo(result == 'submitted' ? 1 : 0);
            },
            icon: const Icon(Icons.add),
            label: const Text('Add Activity'),
          ),
        ),
      ),
    );
  }
}
