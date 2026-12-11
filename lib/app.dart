import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/theme_settings_provider.dart';
import 'screens/home_screen.dart';
import 'app_theme.dart';

class DrillingApp extends StatelessWidget {
  const DrillingApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<ThemeSettingsProvider>();
    return MaterialApp(
      title: 'Drilling Activity Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: settings.themeMode,
      home: const HomeScreen(),
    );
  }
}
