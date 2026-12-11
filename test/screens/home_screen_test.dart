import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:test_app/providers/drilling_provider.dart';
import 'package:test_app/screens/home_screen.dart';
import 'package:test_app/widgets/drilling_activity_card.dart';

import '../helpers/test_helpers.dart';

Future<void> _pumpHome(
  WidgetTester tester,
  FakeDrillingProvider provider, {
  Size size = const Size(900, 1200),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ChangeNotifierProvider<DrillingProvider>.value(
      value: provider,
      child: const MaterialApp(home: HomeScreen()),
    ),
  );
  await tester.pumpAndSettle();
}

FakeDrillingProvider _provider() => FakeDrillingProvider(
  drafts: [
    buildActivity(
      id: 1,
      holeId: 'DH-001',
      status: 'Complete',
      date: '11 December 2026',
    ),
    buildActivity(
      id: 2,
      holeId: 'DH-002',
      status: 'Not Complete',
      date: '10 December 2026',
    ),
  ],
  submitted: [
    buildActivity(
      id: 3,
      holeId: 'ON-001',
      syncStatus: 'submitted',
      status: 'Complete',
      date: '12 December 2026',
    ),
  ],
);

void main() {
  group('HomeScreen search and filters', () {
    testWidgets('shows all drafts and filtered tab counts initially', (
      tester,
    ) async {
      await _pumpHome(tester, _provider());

      expect(find.byType(DrillingActivityCard), findsNWidgets(2));
      expect(find.text('Offline (2)'), findsOneWidget);
      expect(find.text('Online (1)'), findsOneWidget);
      expect(find.text('DH-001'), findsOneWidget);
      expect(find.text('DH-002'), findsOneWidget);
      expect(find.byTooltip('Settings'), findsOneWidget);
    });

    testWidgets('uses compact sizing for sync, search, filters, and cards', (
      tester,
    ) async {
      final provider = _provider();
      await _pumpHome(tester, provider);

      final syncButton = find.widgetWithText(OutlinedButton, 'Sync Now');
      expect(tester.getSize(syncButton).height, lessThanOrEqualTo(44));
      expect(tester.getSize(find.byType(TextField).first).height, lessThan(56));
      expect(
        tester.getSize(find.widgetWithText(ChoiceChip, 'Complete')).height,
        lessThanOrEqualTo(40),
      );
      expect(
        tester.getSize(find.byType(DrillingActivityCard).first).height,
        lessThan(300),
      );
    });

    testWidgets(
      'keeps chip row spacing stable without reserving checkmark space',
      (tester) async {
        await _pumpHome(tester, _provider());

        final allChip = find.widgetWithText(ChoiceChip, 'All');
        final completeChip = find.widgetWithText(ChoiceChip, 'Complete');
        final filterRow = find.byType(SingleChildScrollView).first;
        final tabs = find.byType(TabBar);
        final filterTop = tester.getTopLeft(filterRow).dy;
        final tabsTop = tester.getTopLeft(tabs).dy;

        expect(tester.widget<ChoiceChip>(allChip).avatar, isNull);
        expect(tester.widget<ChoiceChip>(allChip).showCheckmark, isNull);

        await tester.tap(completeChip);
        await tester.pumpAndSettle();

        expect(tester.getTopLeft(filterRow).dy, filterTop);
        expect(tester.getTopLeft(tabs).dy, tabsTop);
      },
    );

    testWidgets('Sync Now processes the visible synchronization queue', (
      tester,
    ) async {
      final provider = FakeDrillingProvider(
        submitted: [
          buildActivity(
            syncStatus: 'submitted',
            syncState: 'pending_sync',
            idempotencyKey: 'activity-pending',
          ),
        ],
        cacheReadyOverride: true,
        syncResultOverride: const SyncBatchResult(
          attempted: 1,
          succeeded: 1,
          failed: 0,
        ),
      );
      await _pumpHome(tester, provider);

      expect(find.text('Sync: 1 pending · 0 failed'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Sync Now'));
      await tester.pumpAndSettle();

      expect(provider.syncNowCallCount, 1);
      expect(
        find.text('Sync completed: 1 succeeded, 0 failed.'),
        findsOneWidget,
      );
    });

    testWidgets('searching by hole ID filters the visible drafts', (
      tester,
    ) async {
      final provider = _provider();
      await _pumpHome(tester, provider);

      await tester.enterText(find.byType(TextField).first, 'DH-002');
      await tester.pumpAndSettle();

      expect(provider.searchQuery, 'DH-002');
      expect(find.byType(DrillingActivityCard), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(DrillingActivityCard),
          matching: find.text('DH-002'),
        ),
        findsOneWidget,
      );
      expect(find.text('DH-001'), findsNothing);
      expect(find.text('Offline (1)'), findsOneWidget);
    });

    testWidgets('tapping another filter dismisses search focus and keyboard', (
      tester,
    ) async {
      await _pumpHome(tester, _provider());

      final searchField = find.byType(TextField).first;
      await tester.tap(searchField);
      await tester.enterText(searchField, 'DH');
      await tester.pump();
      expect(tester.binding.focusManager.primaryFocus, isNotNull);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Complete'));
      await tester.pumpAndSettle();

      final editableText = tester.widget<EditableText>(
        find.byType(EditableText).first,
      );
      expect(editableText.focusNode.hasFocus, isFalse);
    });

    testWidgets('no matches shows the filtered empty state', (tester) async {
      await _pumpHome(tester, _provider());

      await tester.enterText(find.byType(TextField).first, 'ZZZ');
      await tester.pumpAndSettle();

      expect(find.byType(DrillingActivityCard), findsNothing);
      expect(find.text('No matching activities'), findsOneWidget);
      expect(
        find.text('Try a different Hole ID, status, or date range.'),
        findsOneWidget,
      );
    });

    testWidgets('status chips filter drafts by completion', (tester) async {
      final provider = _provider();
      await _pumpHome(tester, provider);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Not Complete'));
      await tester.pumpAndSettle();

      expect(provider.statusFilter, 'Not Complete');
      expect(find.byType(DrillingActivityCard), findsOneWidget);
      expect(find.text('DH-002'), findsOneWidget);
      expect(find.text('DH-001'), findsNothing);
    });

    testWidgets('date range filter updates results and clear resets it', (
      tester,
    ) async {
      final provider = _provider();
      await _pumpHome(tester, provider);

      provider.setDateRange(DateTime(2026, 12, 11), DateTime(2026, 12, 11));
      await tester.pumpAndSettle();

      expect(find.text('11 Dec – 11 Dec'), findsOneWidget);
      expect(find.byType(DrillingActivityCard), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(DrillingActivityCard),
          matching: find.text('DH-001'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(DrillingActivityCard),
          matching: find.text('DH-002'),
        ),
        findsNothing,
      );

      await tester.ensureVisible(find.text('Clear'));
      await tester.tap(find.widgetWithText(TextButton, 'Clear'));
      await tester.pumpAndSettle();

      expect(provider.hasDateFilter, isFalse);
      expect(find.byType(DrillingActivityCard), findsNWidgets(2));
    });

    testWidgets('clear button resets search and status filters', (
      tester,
    ) async {
      final provider = _provider();
      await _pumpHome(tester, provider);

      await tester.enterText(find.byType(TextField).first, 'DH');
      await tester.tap(find.widgetWithText(ChoiceChip, 'Complete'));
      await tester.pumpAndSettle();
      expect(provider.hasActiveFilters, isTrue);

      await tester.tap(find.widgetWithText(TextButton, 'Clear'));
      await tester.pumpAndSettle();

      expect(provider.hasActiveFilters, isFalse);
      expect(provider.searchQuery, isEmpty);
      expect(provider.statusFilter, isNull);
      expect(find.byType(DrillingActivityCard), findsNWidgets(2));
    });

    testWidgets('selecting the Online tab syncs the provider filter', (
      tester,
    ) async {
      final provider = _provider();
      await _pumpHome(tester, provider);

      await tester.tap(find.text('Online (1)'));
      await tester.pumpAndSettle();

      expect(provider.syncStatusFilter, 'submitted');
      expect(find.text('ON-001'), findsOneWidget);
      expect(find.text('DH-001'), findsNothing);
    });
  });
}
