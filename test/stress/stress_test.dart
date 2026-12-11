import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:test_app/models/drilling_activity.dart';
import 'package:test_app/providers/drilling_provider.dart';
import 'package:test_app/screens/drilling_form_screen.dart';
import 'package:test_app/screens/home_screen.dart';
import 'package:test_app/widgets/drilling_activity_card.dart';
import 'package:test_app/widgets/drilling_activity_preview.dart';
import 'package:test_app/widgets/sensor_reading_box.dart';

import '../helpers/test_helpers.dart';

void _useNarrowScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(320, 640);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  testWidgets('card handles very long text on a narrow screen', (tester) async {
    _useNarrowScreen(tester);
    final activity = buildActivity(
      holeId: 'H' * 400,
      date: 'D' * 400,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DrillingActivityCard(activity: activity),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('sensor box handles extreme values on a narrow screen',
      (tester) async {
    _useNarrowScreen(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SensorReadingBox(
            title: 'Accelerometer',
            buttonLabel: 'Get Accelerometer',
            icon: Icons.speed_outlined,
            x: 1e308,
            y: -1e308,
            z: 0.0000001,
            isLoading: false,
            onCapture: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('preview handles long content on a narrow screen',
      (tester) async {
    _useNarrowScreen(tester);
    final activity = buildActivity(
      holeId: 'H' * 400,
      date: 'D' * 400,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () => showDrillingActivityPreview(
                  context,
                  activity: activity,
                ),
                child: const Text('open'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('form handles long pre-filled values on a narrow screen',
      (tester) async {
    _useNarrowScreen(tester);
    final draft = buildActivity(
      holeId: 'H' * 400,
      date: 'D' * 400,
    );
    final provider = FakeDrillingProvider(drafts: [draft]);

    await tester.pumpWidget(
      ChangeNotifierProvider<DrillingProvider>.value(
        value: provider,
        child: MaterialApp(home: DrillingFormScreen(initialActivity: draft)),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('home screen renders many activities without errors',
      (tester) async {
    _useNarrowScreen(tester);
    final provider = FakeDrillingProvider(
      drafts: List.generate(
        100,
        (index) => buildActivity(id: index, holeId: 'HD-$index'),
      ),
      submitted: List.generate(
        100,
        (index) => buildActivity(
          id: index + 1000,
          holeId: 'ON-$index',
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
    expect(find.text('Offline (100)'), findsOneWidget);
    expect(find.text('Online (100)'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Online (100)'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('ON-0'), findsOneWidget);

    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('rapid repeated taps on card and submit do not throw',
      (tester) async {
    final provider = FakeDrillingProvider(drafts: [buildActivity()]);
    await tester.pumpWidget(
      ChangeNotifierProvider<DrillingProvider>.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(
            body: DrillingActivityCard(
              activity: provider.drafts.first,
              onTap: () {},
            ),
          ),
        ),
      ),
    );

    for (var i = 0; i < 20; i++) {
      await tester.tap(find.byType(InkWell).first);
    }
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('many randomized activities render without layout errors',
      (tester) async {
    _useNarrowScreen(tester);
    final random = List<DrillingActivity>.generate(
      50,
      (index) => buildActivity(
        id: index,
        holeId: index.isEven ? 'HD-$index' : ' ',
        date: index % 3 == 0 ? '' : '0$index December 2026',
        accelX: index.isEven ? index.toDouble() : null,
        gyroZ: index % 4 == 0 ? null : index / 3,
        status: index.isEven ? 'Complete' : 'Not Complete',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: random
                .map((activity) => DrillingActivityCard(activity: activity))
                .toList(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
