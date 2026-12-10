import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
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
        appBar: AppBar(
          title: const Text('Aktivitas Drilling'),
          centerTitle: false,
          bottom: TabBar(
            tabs: [
              Tab(
                icon: const Icon(Icons.cloud_off_outlined),
                text: 'Offline (${provider.draftActivities.length})',
              ),
              Tab(
                icon: const Icon(Icons.cloud_done_outlined),
                text: 'Online (${provider.submittedActivities.length})',
              ),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            OfflineTabView(),
            OnlineTabView(),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const DrillingFormScreen(),
              ),
            );
          },
          icon: const Icon(Icons.add),
          label: const Text('Tambah Aktivitas'),
        ),
      ),
    );
  }
}