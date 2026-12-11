import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/app_theme.dart';

void main() {
  test('dark theme exposes readable text and component colors', () {
    final theme = AppTheme.dark;

    expect(theme.textTheme.titleMedium?.color, theme.colorScheme.onSurface);
    expect(theme.textTheme.bodyMedium?.color, theme.colorScheme.onSurface);
    expect(theme.chipTheme.backgroundColor, isNot(Colors.white));
    expect(theme.chipTheme.labelStyle?.color, theme.colorScheme.onSurface);
  });
}
