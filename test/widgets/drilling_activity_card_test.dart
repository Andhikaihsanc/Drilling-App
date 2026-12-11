import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/widgets/drilling_activity_card.dart';

import '../helpers/test_helpers.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  group('DrillingActivityCard', () {
    testWidgets('shows hole id, date, status and sensor values', (
      tester,
    ) async {
      final activity = buildActivity();
      await tester.pumpWidget(_wrap(DrillingActivityCard(activity: activity)));

      expect(find.text('DH-001A'), findsOneWidget);
      expect(find.text('11 December 2026'), findsOneWidget);
      expect(find.text('Complete'), findsOneWidget);
      expect(find.text('Accel.'), findsOneWidget);
      expect(find.text('Gyro.'), findsOneWidget);
      expect(find.text('1.00'), findsOneWidget);
      expect(find.text('2.00'), findsOneWidget);
      expect(find.text('3.00'), findsOneWidget);
      expect(find.text('4.00'), findsOneWidget);
      expect(find.text('5.00'), findsOneWidget);
      expect(find.text('6.00'), findsOneWidget);
    });

    testWidgets('falls back to placeholders for empty hole id and date', (
      tester,
    ) async {
      final activity = buildActivity(holeId: '   ', date: '');
      await tester.pumpWidget(_wrap(DrillingActivityCard(activity: activity)));

      expect(find.text('Untitled activity'), findsOneWidget);
      expect(find.text('No date selected'), findsOneWidget);
    });

    testWidgets('shows null sensor values as dashes', (tester) async {
      final activity = buildActivity(
        accelX: null,
        accelY: null,
        accelZ: null,
        gyroX: null,
        gyroY: null,
        gyroZ: null,
      );
      await tester.pumpWidget(_wrap(DrillingActivityCard(activity: activity)));

      expect(find.text('—'), findsNWidgets(6));
    });

    testWidgets('shows synchronization state for submitted activity', (
      tester,
    ) async {
      final activity = buildActivity(
        syncStatus: 'submitted',
        syncState: 'failed',
        syncError: 'Simulated timeout',
      );
      await tester.pumpWidget(_wrap(DrillingActivityCard(activity: activity)));

      expect(find.text('Sync failed'), findsOneWidget);
    });

    testWidgets('invokes onTap callback', (tester) async {
      var tapped = 0;
      final activity = buildActivity();
      await tester.pumpWidget(
        _wrap(DrillingActivityCard(activity: activity, onTap: () => tapped++)),
      );

      await tester.tap(find.byType(InkWell).first);
      await tester.pump();

      expect(tapped, 1);
    });

    testWidgets('renders image only when file exists', (tester) async {
      final image = createTempImageFile();
      final withImage = buildActivity(imagePath: image.path);
      await tester.pumpWidget(_wrap(DrillingActivityCard(activity: withImage)));
      await tester.pump();

      expect(find.byType(Image), findsOneWidget);

      final withoutImage = buildActivity(imagePath: '/does/not/exist.png');
      await tester.pumpWidget(
        _wrap(DrillingActivityCard(activity: withoutImage)),
      );
      await tester.pump();

      expect(find.byType(Image), findsNothing);
    });
  });
}
