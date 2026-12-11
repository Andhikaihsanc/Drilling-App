import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:test_app/providers/drilling_provider.dart';
import 'package:test_app/screens/drilling_form_screen.dart';
import 'package:test_app/widgets/drilling_activity_card.dart';
import 'package:test_app/widgets/offline_tab_view.dart';
import 'package:test_app/widgets/online_tab_view.dart';

import '../helpers/test_helpers.dart';

Widget _wrap(DrillingProvider provider, Widget child) {
  return ChangeNotifierProvider<DrillingProvider>.value(
    value: provider,
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  group('OfflineTabView', () {
    testWidgets('shows loader while loading', (tester) async {
      final provider = FakeDrillingProvider(loading: true);
      await tester.pumpWidget(_wrap(provider, const OfflineTabView()));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows empty state when there are no drafts', (tester) async {
      final provider = FakeDrillingProvider();
      await tester.pumpWidget(_wrap(provider, const OfflineTabView()));

      expect(find.text('No drafts yet'), findsOneWidget);
      expect(find.byType(DrillingActivityCard), findsNothing);
    });

    testWidgets('renders one card per draft', (tester) async {
      final provider = FakeDrillingProvider(
        drafts: [
          buildActivity(id: 1, holeId: 'HD-1'),
          buildActivity(id: 2, holeId: 'HD-2'),
          buildActivity(id: 3, holeId: 'HD-3'),
        ],
      );
      await tester.pumpWidget(_wrap(provider, const OfflineTabView()));

      expect(find.byType(DrillingActivityCard), findsNWidgets(3));
      expect(find.text('HD-2'), findsOneWidget);
    });

    testWidgets('tap card opens edit form directly', (tester) async {
      final provider = FakeDrillingProvider(
        drafts: [buildActivity(id: 5, holeId: 'HD-5')],
      );
      await tester.pumpWidget(_wrap(provider, const OfflineTabView()));

      await tester.tap(find.byType(DrillingActivityCard));
      await tester.pumpAndSettle();

      expect(find.byType(DrillingFormScreen), findsOneWidget);
      expect(find.text('Edit Draft'), findsOneWidget);
      expect(find.text('Activity details'), findsNothing);
    });

    testWidgets('pull to refresh calls loadAllActivities', (tester) async {
      final provider = FakeDrillingProvider(
        drafts: [buildActivity(id: 1)],
      );
      await tester.pumpWidget(_wrap(provider, const OfflineTabView()));

      await tester.drag(find.byType(ListView), const Offset(0, 300));
      await tester.pumpAndSettle();

      expect(provider.loadCallCount, 1);
    });
  });

  group('OnlineTabView', () {
    testWidgets('shows loader while loading', (tester) async {
      final provider = FakeDrillingProvider(loading: true);
      await tester.pumpWidget(_wrap(provider, const OnlineTabView()));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('shows empty state when there are no submissions',
        (tester) async {
      final provider = FakeDrillingProvider();
      await tester.pumpWidget(_wrap(provider, const OnlineTabView()));

      expect(
        find.text('No submissions yet'),
        findsOneWidget,
      );
    });

    testWidgets('renders submitted cards', (tester) async {
      final provider = FakeDrillingProvider(
        submitted: [
          buildActivity(id: 1, syncStatus: 'submitted'),
          buildActivity(id: 2, syncStatus: 'submitted'),
        ],
      );
      await tester.pumpWidget(_wrap(provider, const OnlineTabView()));

      expect(find.byType(DrillingActivityCard), findsNWidgets(2));
    });

    testWidgets('tapping a card opens read-only preview without edit action',
        (tester) async {
      final provider = FakeDrillingProvider(
        submitted: [
          buildActivity(id: 1, syncStatus: 'submitted', holeId: 'HD-ONLINE'),
        ],
      );
      await tester.pumpWidget(_wrap(provider, const OnlineTabView()));

      await tester.tap(find.byType(DrillingActivityCard));
      await tester.pumpAndSettle();

      expect(find.text('Activity details'), findsOneWidget);
      expect(find.text('HD-ONLINE'), findsWidgets);
      expect(find.text('Edit Data'), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
    });
  });
}
