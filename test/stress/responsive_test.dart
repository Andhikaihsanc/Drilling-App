import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:test_app/providers/drilling_provider.dart';
import 'package:test_app/screens/drilling_form_screen.dart';
import 'package:test_app/screens/home_screen.dart';
import 'package:test_app/widgets/drilling_activity_card.dart';
import 'package:test_app/widgets/drilling_activity_preview.dart';

import '../helpers/test_helpers.dart';

const sizes = <String, Size>{
  'small phone': Size(320, 568),
  'compact phone': Size(360, 640),
  'phone': Size(390, 844),
  'large phone': Size(430, 932),
  'tablet': Size(768, 1024),
  'desktop': Size(1280, 800),
};

void useSize(WidgetTester tester, Size size, {double textScale = 1.0}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

Widget wrap(DrillingProvider provider, Widget child) {
  return ChangeNotifierProvider<DrillingProvider>.value(
    value: provider,
    child: MaterialApp(home: Scaffold(body: child)),
  );
}

void main() {
  for (final entry in sizes.entries) {
    for (final scale in [1.0, 1.3]) {
      testWidgets('home fits ${entry.key} @${scale}x', (tester) async {
        useSize(tester, entry.value, textScale: scale);
        final provider = FakeDrillingProvider(
          drafts: List.generate(
            20,
            (i) => buildActivity(
              id: i,
              holeId: 'HD-$i',
              date: '11 December 2026',
            ),
          ),
          submitted: List.generate(
            20,
            (i) => buildActivity(
              id: 100 + i,
              holeId: 'ON-$i',
              syncStatus: 'submitted',
            ),
          ),
        );
        await tester.pumpWidget(
          ChangeNotifierProvider<DrillingProvider>.value(
            value: provider,
            child: const MaterialApp(home: HomeScreen()),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('card fits ${entry.key} @${scale}x', (tester) async {
        useSize(tester, entry.value, textScale: scale);
        await tester.pumpWidget(
          wrap(
            FakeDrillingProvider(),
            SingleChildScrollView(
              child: DrillingActivityCard(
                activity: buildActivity(
                  holeId: 'H' * 60,
                  date: 'D' * 120,
                ),
                onTap: () {},
                onDelete: () {},
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      });

      testWidgets('preview fits ${entry.key} @${scale}x', (tester) async {
        useSize(tester, entry.value, textScale: scale);
        final activity = buildActivity(
          holeId: 'H' * 60,
          date: 'D' * 120,
          notes: 'N' * 300,
        );
        await tester.pumpWidget(
          wrap(
            FakeDrillingProvider(),
            Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showDrillingActivityPreview(
                  context,
                  activity: activity,
                  onEdit: () {},
                ),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('form fits ${entry.key} @${scale}x', (tester) async {
        useSize(tester, entry.value, textScale: scale);
        final draft = buildActivity(
          holeId: 'H' * 60,
          date: 'D' * 120,
          notes: 'N' * 300,
        );
        await tester.pumpWidget(
          ChangeNotifierProvider<DrillingProvider>.value(
            value: FakeDrillingProvider(drafts: [draft]),
            child: MaterialApp(
              home: DrillingFormScreen(initialActivity: draft),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
