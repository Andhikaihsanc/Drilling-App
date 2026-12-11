import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../providers/drilling_provider.dart';
import '../widgets/offline_tab_view.dart';
import '../widgets/online_tab_view.dart';
import 'drilling_form_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final TextEditingController _searchController;
  int _lastTabIndex = 0;

  @override
  void initState() {
    super.initState();
    final provider = context.read<DrillingProvider>();
    _searchController = TextEditingController(text: provider.searchQuery);
    _lastTabIndex = provider.syncStatusFilter == 'submitted' ? 1 : 0;
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: _lastTabIndex,
    );
    _tabController.addListener(_handleTabChange);
  }

  @override
  void dispose() {
    _tabController.removeListener(_handleTabChange);
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _handleTabChange() {
    final index = _tabController.index;
    if (index == _lastTabIndex) return;
    _dismissSearch();
    _lastTabIndex = index;
    context.read<DrillingProvider>().setSyncStatusFilter(
      index == 0 ? 'draft' : 'submitted',
    );
  }

  Future<void> _pickDateRange(DrillingProvider provider) async {
    _dismissSearch();
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 10),
      initialDateRange: provider.hasDateFilter
          ? DateTimeRange(
              start: provider.startDate ?? DateTime(2000),
              end: provider.endDate ?? DateTime(now.year + 10),
            )
          : null,
    );
    if (picked == null) return;
    provider.setDateRange(picked.start, picked.end);
  }

  String _dateLabel(DrillingProvider provider) {
    final formatter = DateFormat('dd MMM');
    if (provider.startDate != null && provider.endDate != null) {
      return '${formatter.format(provider.startDate!)} – '
          '${formatter.format(provider.endDate!)}';
    }
    if (provider.startDate != null) {
      return 'From ${formatter.format(provider.startDate!)}';
    }
    if (provider.endDate != null) {
      return 'Until ${formatter.format(provider.endDate!)}';
    }
    return 'Date';
  }

  void _clearFilters(DrillingProvider provider) {
    _dismissSearch();
    _searchController.clear();
    provider.clearFilters();
  }

  Future<void> _syncNow(DrillingProvider provider) async {
    _dismissSearch();
    try {
      final result = await provider.syncNow();
      if (!mounted) return;
      _showSnackBar(
        'Sync completed: ${result.succeeded} succeeded, '
        '${result.failed} failed.',
      );
    } catch (error) {
      if (!mounted) return;
      _showSnackBar('Unable to sync activities: $error');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _dismissSearch() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DrillingProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Drilling Activities'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.push<void>(
                context,
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Container(
              color: colorScheme.surface,
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 688),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Manage and record drilling activities.',
                        style: TextStyle(color: colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Text(
                            'Sync: ${provider.pendingSyncCount} pending · '
                            '${provider.failedSyncCount} failed',
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 13,
                            ),
                          ),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 40),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              visualDensity: VisualDensity.compact,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed:
                                provider.isSyncing ||
                                    provider.pendingSyncCount == 0 &&
                                        provider.failedSyncCount == 0
                                ? null
                                : () => _syncNow(provider),
                            icon: provider.isSyncing
                                ? const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.sync, size: 18),
                            label: const Text(
                              'Sync Now',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _searchController,
                        onChanged: provider.setSearchQuery,
                        onTapOutside: (_) => _dismissSearch(),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: 'Search Hole ID',
                          prefixIcon: const Icon(Icons.search),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          prefixIconConstraints: const BoxConstraints(
                            minWidth: 40,
                            minHeight: 40,
                          ),
                          suffixIconConstraints: const BoxConstraints(
                            minWidth: 40,
                            minHeight: 40,
                          ),
                          suffixIcon: provider.searchQuery.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () {
                                    _dismissSearch();
                                    _searchController.clear();
                                    provider.setSearchQuery('');
                                  },
                                ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      SizedBox(
                        height: 40,
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              ChoiceChip(
                                label: const Text('All'),
                                labelPadding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                selected: provider.statusFilter == null,
                                onSelected: (_) {
                                  _dismissSearch();
                                  provider.setStatusFilter(null);
                                },
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: const Text('Complete'),
                                labelPadding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                selected: provider.statusFilter == 'Complete',
                                onSelected: (_) {
                                  _dismissSearch();
                                  provider.setStatusFilter('Complete');
                                },
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: const Text('Not Complete'),
                                labelPadding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                selected:
                                    provider.statusFilter == 'Not Complete',
                                onSelected: (_) {
                                  _dismissSearch();
                                  provider.setStatusFilter('Not Complete');
                                },
                              ),
                              const SizedBox(width: 8),
                              InputChip(
                                avatar: const Icon(Icons.date_range, size: 18),
                                label: Text(_dateLabel(provider)),
                                labelPadding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                selected: provider.hasDateFilter,
                                onPressed: () => _pickDateRange(provider),
                                onDeleted: provider.hasDateFilter
                                    ? () {
                                        _dismissSearch();
                                        provider.setDateRange(null, null);
                                      }
                                    : null,
                                deleteIcon: const Icon(Icons.close, size: 16),
                              ),
                              if (provider.hasActiveFilters) ...[
                                const SizedBox(width: 4),
                                TextButton(
                                  onPressed: () => _clearFilters(provider),
                                  child: const Text('Clear'),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          indicatorSize: TabBarIndicatorSize.tab,
                          dividerColor: Colors.transparent,
                          labelColor: colorScheme.primary,
                          unselectedLabelColor: colorScheme.onSurfaceVariant,
                          labelPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                          ),
                          labelStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                          indicator: BoxDecoration(
                            color: colorScheme.surface,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          tabs: [
                            Tab(
                              height: 32,
                              text:
                                  'Offline (${provider.filteredDraftActivities.length})',
                            ),
                            Tab(
                              height: 32,
                              text:
                                  'Online (${provider.filteredSubmittedActivities.length})',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  OfflineTabView(
                    onSaved: (syncStatus) => _tabController.animateTo(
                      syncStatus == 'submitted' ? 1 : 0,
                    ),
                  ),
                  const OnlineTabView(),
                ],
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final result = await Navigator.push<String>(
            context,
            MaterialPageRoute(builder: (_) => const DrillingFormScreen()),
          );
          if (!mounted || result == null) return;
          _tabController.animateTo(result == 'submitted' ? 1 : 0);
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Activity'),
      ),
    );
  }
}
