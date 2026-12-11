import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test_app/providers/theme_settings_provider.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('defaults to Light when no preference is stored', () async {
    final provider = ThemeSettingsProvider();

    await provider.load();

    expect(provider.themeMode, ThemeMode.light);
    expect(provider.isLoaded, isTrue);
  });

  test('ignores an invalid stored preference', () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'sepia'});
    final provider = ThemeSettingsProvider();

    await provider.load();

    expect(provider.themeMode, ThemeMode.light);
  });

  test('persists Light, Dark, and System selections', () async {
    final provider = ThemeSettingsProvider();
    await provider.load();

    await provider.setThemeMode(ThemeMode.dark);
    expect(provider.themeMode, ThemeMode.dark);

    final restored = ThemeSettingsProvider();
    await restored.load();
    expect(restored.themeMode, ThemeMode.dark);

    await restored.setThemeMode(ThemeMode.light);
    await restored.setThemeMode(ThemeMode.system);
    final reset = ThemeSettingsProvider();
    await reset.load();
    expect(reset.themeMode, ThemeMode.system);
  });
}
