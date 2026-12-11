import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/models/drilling_activity.dart';
import 'package:test_app/widgets/drilling_activity_preview.dart';

import '../helpers/test_helpers.dart';

Widget _host({
  required DrillingActivity activity,
  VoidCallback? onEdit,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) {
          return ElevatedButton(
            onPressed: () => showDrillingActivityPreview(
              context,
              activity: activity,
              onEdit: onEdit,
            ),
            child: const Text('open'),
          );
        },
      ),
    ),
  );
}

void main() {
  group('DrillingActivityPreview', () {
    testWidgets('renders activity details', (tester) async {
      await tester.pumpWidget(
        _host(activity: buildActivity(), onEdit: () {}),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Activity details'), findsOneWidget);
      expect(find.text('DH-001A'), findsOneWidget);
      expect(find.text('11 December 2026'), findsOneWidget);
      expect(find.text('Accelerometer'), findsOneWidget);
      expect(find.text('Gyroscope'), findsOneWidget);
      expect(find.text('Edit Data'), findsOneWidget);
    });

    testWidgets('hides edit actions when onEdit is null', (tester) async {
      await tester.pumpWidget(_host(activity: buildActivity()));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Data'), findsNothing);
      expect(find.byIcon(Icons.edit_outlined), findsNothing);
    });

    testWidgets('pencil triggers callback and closes sheet', (tester) async {
      var edits = 0;
      await tester.pumpWidget(
        _host(activity: buildActivity(), onEdit: () => edits++),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();

      expect(edits, 1);
      expect(find.text('Activity details'), findsNothing);
    });

    testWidgets('image opens full screen and supports double-tap zoom',
        (tester) async {
      final image = createTempImageFile();
      await tester.pumpWidget(
        _host(activity: buildActivity(imagePath: image.path)),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.fullscreen));
      await tester.pumpAndSettle();

      expect(find.text('Activity photo'), findsOneWidget);
      final viewer = tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      final controller = viewer.transformationController!;
      expect(controller.value.getMaxScaleOnAxis(), 1.0);

      final target = find.byType(InteractiveViewer);
      await tester.tap(target);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(target);
      await tester.pumpAndSettle();

      expect(controller.value.getMaxScaleOnAxis(), greaterThan(1.0));

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(InteractiveViewer), findsNothing);
    });
  });
}
