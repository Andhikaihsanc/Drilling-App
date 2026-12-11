import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/widgets/sensor_reading_box.dart';

Widget _wrap(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

SensorReadingBox _box({
  double? x = 1,
  double? y = 2,
  double? z = 3,
  bool isLoading = false,
  VoidCallback? onCapture,
  int sampleCount = 0,
  double? stdDev,
}) {
  return SensorReadingBox(
    title: 'Accelerometer',
    buttonLabel: 'Get Accelerometer',
    icon: Icons.speed_outlined,
    x: x,
    y: y,
    z: z,
    isLoading: isLoading,
    onCapture: onCapture ?? () {},
    sampleCount: sampleCount,
    stdDev: stdDev,
  );
}

void main() {
  group('SensorReadingBox', () {
    testWidgets('shows formatted axis values', (tester) async {
      await tester.pumpWidget(_wrap(_box(x: 1.23456, y: -2.5, z: 0)));

      expect(find.text('1.2346'), findsOneWidget);
      expect(find.text('-2.5000'), findsOneWidget);
      expect(find.text('0.0000'), findsOneWidget);
    });

    testWidgets('shows dashes for null values', (tester) async {
      await tester.pumpWidget(_wrap(_box(x: null, y: null, z: null)));

      expect(find.text('—'), findsNWidgets(3));
    });

    testWidgets('shows averaged sample count and stability', (tester) async {
      await tester.pumpWidget(
        _wrap(_box(sampleCount: 8, stdDev: 0.02)),
      );

      expect(
        find.text('Averaged from 8 samples · Stable'),
        findsOneWidget,
      );
    });

    testWidgets('flags unstable averaged readings', (tester) async {
      await tester.pumpWidget(
        _wrap(_box(sampleCount: 8, stdDev: 0.9)),
      );

      expect(
        find.text('Averaged from 8 samples · Slight movement'),
        findsOneWidget,
      );
    });

    testWidgets('invokes onCapture when tapped', (tester) async {
      var calls = 0;
      await tester.pumpWidget(_wrap(_box(onCapture: () => calls++)));

      await tester.tap(find.text('Recapture'));
      await tester.pump();

      expect(calls, 1);
    });

    testWidgets('disables button and shows progress while loading',
        (tester) async {
      var calls = 0;
      await tester.pumpWidget(
        _wrap(_box(isLoading: true, onCapture: () => calls++)),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Reading…'), findsOneWidget);

      await tester.tap(find.text('Reading…'));
      await tester.pump();
      expect(calls, 0);
    });
  });
}
