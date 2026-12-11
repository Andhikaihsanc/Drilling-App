import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:test_app/app_theme.dart';
import 'package:test_app/models/drilling_activity.dart';
import 'package:test_app/providers/drilling_provider.dart';
import 'package:test_app/screens/drilling_form_screen.dart';

import '../helpers/test_helpers.dart';

Widget _host(
  FakeDrillingProvider provider, {
  DrillingActivity? initial,
  ThemeData? theme,
}) {
  return ChangeNotifierProvider<DrillingProvider>.value(
    value: provider,
    child: MaterialApp(
      theme: theme,
      home: Builder(
        builder: (context) {
          return Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          DrillingFormScreen(initialActivity: initial),
                    ),
                  );
                },
                child: const Text('launch'),
              ),
            ),
          );
        },
      ),
    ),
  );
}

Future<void> _openForm(
  WidgetTester tester,
  FakeDrillingProvider provider, {
  DrillingActivity? initial,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(_host(provider, initial: initial, theme: theme));
  await tester.tap(find.text('launch'));
  await tester.pumpAndSettle();
}

FilledButton _formSubmitButton(WidgetTester tester) {
  return tester.widget<FilledButton>(
    find.widgetWithText(FilledButton, 'Submit activity'),
  );
}

Finder _dialogAction(String label) {
  return find.descendant(
    of: find.byType(AlertDialog),
    matching: find.text(label),
  );
}

void main() {
  group('DrillingFormScreen add flow', () {
    testWidgets('renders add activity fields', (tester) async {
      final provider = FakeDrillingProvider();
      await _openForm(tester, provider);

      expect(find.text('Add Activity'), findsOneWidget);
      expect(find.text('Save as Draft'), findsOneWidget);
      expect(find.text('Capture'), findsNWidgets(2));

      expect(find.text('Add photo'), findsOneWidget);
      expect(find.text('Select status'), findsOneWidget);
    });

    testWidgets('status hint is readable in dark mode', (tester) async {
      await _openForm(tester, FakeDrillingProvider(), theme: AppTheme.dark);

      final hint = tester.widget<Text>(find.text('Select status'));
      expect(hint.style?.color, AppTheme.dark.colorScheme.onSurfaceVariant);
    });

    testWidgets(
      'submit with empty form shows validation errors and no dialog',
      (tester) async {
        final provider = FakeDrillingProvider();
        await _openForm(tester, provider);

        await tester.tap(find.widgetWithText(FilledButton, 'Submit activity'));
        await tester.pumpAndSettle();

        expect(find.text('Date is required'), findsOneWidget);
        expect(find.text('Hole ID is required'), findsOneWidget);
        expect(find.text('Status is required'), findsOneWidget);
        expect(find.text('Submit Activity'), findsNothing);
        expect(provider.savedActivities, isEmpty);
      },
    );

    testWidgets('save draft without hole ID shows error and saves nothing', (
      tester,
    ) async {
      final provider = FakeDrillingProvider();
      await _openForm(tester, provider);

      await tester.tap(find.widgetWithText(TextButton, 'Save as Draft'));
      await tester.pumpAndSettle();

      expect(find.text('Hole ID is required'), findsOneWidget);
      expect(find.text('Hole ID is required to save a draft.'), findsOneWidget);
      expect(find.text('Add Activity'), findsOneWidget);
      expect(provider.savedActivities, isEmpty);
    });

    testWidgets('save draft with only a hole ID succeeds', (tester) async {
      final provider = FakeDrillingProvider();
      await _openForm(tester, provider);

      await tester.enterText(find.byType(TextFormField).at(1), 'DH-DRAFT');
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, 'Save as Draft'));
      await tester.pumpAndSettle();

      expect(provider.savedActivities, hasLength(1));
      expect(provider.savedActivities.single['holeId'], 'DH-DRAFT');
      expect(provider.savedActivities.single['syncStatus'], 'draft');
      expect(find.text('launch'), findsOneWidget);
    });

    testWidgets('sensor failure shows snackbar and resets loading', (
      tester,
    ) async {
      final provider = FakeDrillingProvider(sensorError: 'boom');
      await _openForm(tester, provider);

      await tester.tap(find.text('Capture').first);
      await tester.pumpAndSettle();

      expect(
        find.text('Failed to read Accelerometer sensor: boom'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(provider.accelCallCount, 1);
    });

    testWidgets('valid submission asks for confirmation then saves', (
      tester,
    ) async {
      final image = createTempImageFile();
      final provider = FakeDrillingProvider(imageToReturn: image);
      await _openForm(tester, provider);

      await tester.tap(find.byType(TextFormField).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).at(1), 'DH-100');
      await tester.pump();

      await tester.tap(find.text('Capture').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Capture').last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take from Camera'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('File size:'), findsOneWidget);

      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Complete').last);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Submit activity'));
      await tester.pumpAndSettle();
      expect(find.text('Submit Activity'), findsOneWidget);

      await tester.tap(_dialogAction('Submit'));
      await tester.pumpAndSettle();

      expect(provider.savedActivities, hasLength(1));
      expect(provider.savedActivities.single['holeId'], 'DH-100');
      expect(provider.savedActivities.single['status'], 'Complete');
      expect(provider.savedActivities.single['syncStatus'], 'submitted');
      expect(provider.savedActivities.single['imagePath'], image.path);
      expect(find.text('launch'), findsOneWidget);
    });

    testWidgets('cancelling confirmation keeps form and saves nothing', (
      tester,
    ) async {
      final image = createTempImageFile();
      final provider = FakeDrillingProvider(imageToReturn: image);
      await _openForm(tester, provider);

      await tester.tap(find.byType(TextFormField).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(1), 'DH-200');
      await tester.pump();
      await tester.tap(find.text('Capture').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Capture').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add photo'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take from Camera'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Complete').last);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(FilledButton, 'Submit activity'));
      await tester.pumpAndSettle();
      await tester.tap(_dialogAction('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Submit Activity'), findsNothing);
      expect(find.text('Add Activity'), findsOneWidget);
      expect(provider.savedActivities, isEmpty);
    });
  });

  group('DrillingFormScreen edit draft flow', () {
    testWidgets('save as draft is disabled until data changes', (tester) async {
      final image = createTempImageFile();
      final draft = buildActivity(
        id: 9,
        holeId: 'DH-009',
        imagePath: image.path,
      );
      final provider = FakeDrillingProvider(drafts: [draft]);
      await _openForm(tester, provider, initial: draft);

      expect(find.text('Edit Draft'), findsOneWidget);

      TextButton saveButton() => tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Save as Draft'),
      );

      expect(saveButton().onPressed, isNull);

      await tester.enterText(find.byType(TextFormField).at(1), 'DH-010');
      await tester.pump();
      expect(saveButton().onPressed, isNotNull);

      await tester.enterText(find.byType(TextFormField).at(1), 'DH-009');
      await tester.pump();
      expect(saveButton().onPressed, isNull);
    });

    testWidgets('save as draft persists edits with draft sync status', (
      tester,
    ) async {
      final image = createTempImageFile();
      final draft = buildActivity(
        id: 9,
        holeId: 'DH-009',
        imagePath: image.path,
      );
      final provider = FakeDrillingProvider(drafts: [draft]);
      await _openForm(tester, provider, initial: draft);

      await tester.enterText(find.byType(TextFormField).at(1), 'DH-011');
      await tester.pump();
      await tester.tap(find.widgetWithText(TextButton, 'Save as Draft'));
      await tester.pumpAndSettle();

      expect(provider.updatedActivities, hasLength(1));
      expect(provider.updatedActivities.single['id'], 9);
      expect(provider.updatedActivities.single['holeId'], 'DH-011');
      expect(provider.updatedActivities.single['syncStatus'], 'draft');
      expect(find.text('launch'), findsOneWidget);
    });

    testWidgets('submit edit confirms then updates as submitted', (
      tester,
    ) async {
      final image = createTempImageFile();
      final draft = buildActivity(
        id: 9,
        holeId: 'DH-009',
        imagePath: image.path,
      );
      final provider = FakeDrillingProvider(drafts: [draft]);
      await _openForm(tester, provider, initial: draft);

      expect(_formSubmitButton(tester).onPressed, isNotNull);

      await tester.tap(find.widgetWithText(FilledButton, 'Submit activity'));
      await tester.pumpAndSettle();
      expect(find.text('Submit Activity'), findsOneWidget);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Cancel'),
        ),
      );
      await tester.pumpAndSettle();
      expect(provider.updatedActivities, isEmpty);

      await tester.tap(find.widgetWithText(FilledButton, 'Submit activity'));
      await tester.pumpAndSettle();
      await tester.tap(_dialogAction('Submit'));
      await tester.pumpAndSettle();

      expect(provider.updatedActivities, hasLength(1));
      expect(provider.updatedActivities.single['id'], 9);
      expect(provider.updatedActivities.single['syncStatus'], 'submitted');
      expect(find.text('launch'), findsOneWidget);
    });
  });
}
