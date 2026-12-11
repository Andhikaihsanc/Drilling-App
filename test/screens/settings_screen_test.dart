import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test_app/providers/drilling_provider.dart';
import 'package:test_app/providers/theme_settings_provider.dart';
import 'package:test_app/screens/settings_screen.dart';
import 'package:test_app/services/cache_service.dart';

import '../helpers/test_helpers.dart';

Widget _host(FakeDrillingProvider drilling, ThemeSettingsProvider settings) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<DrillingProvider>.value(value: drilling),
      ChangeNotifierProvider<ThemeSettingsProvider>.value(value: settings),
    ],
    child: MaterialApp(
      theme: ThemeData.light(useMaterial3: true),
      home: const SettingsScreen(),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('selects and persists a theme mode', (tester) async {
    final settings = ThemeSettingsProvider();
    await settings.load();
    final drilling = FakeDrillingProvider();

    await tester.pumpWidget(_host(drilling, settings));

    await tester.tap(find.text('Dark'));
    await tester.pump();

    expect(settings.themeMode, ThemeMode.dark);
  });

  testWidgets('shows cache summary and confirms unused-cache cleanup', (
    tester,
  ) async {
    final settings = ThemeSettingsProvider();
    await settings.load();
    final drilling = FakeDrillingProvider(
      cacheReadyOverride: true,
      cacheSummaryOverride: const CacheSummary(fileCount: 2, totalBytes: 1536),
      cleanupResultOverride: const CacheCleanupResult(
        summary: CacheSummary(fileCount: 1, totalBytes: 512),
        deletedFileCount: 1,
        deletedBytes: 1024,
      ),
    );
    await tester.pumpWidget(_host(drilling, settings));

    expect(find.text('Image cache: 1.5 KB (2 files)'), findsOneWidget);
    await tester.tap(find.text('Clear Unused Cache'));
    await tester.pumpAndSettle();
    expect(find.text('Clear unused cache?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(drilling.clearUnusedCacheCallCount, 0);

    await tester.tap(find.text('Clear Unused Cache'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Clear Unused Cache'));
    await tester.pumpAndSettle();

    expect(drilling.clearUnusedCacheCallCount, 1);
    expect(find.text('Removed 1 unused image (1.0 KB).'), findsOneWidget);
  });
}
