import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/drilling_provider.dart';
import 'providers/theme_settings_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => DrillingProvider()..loadAllActivities(),
        ),
        ChangeNotifierProvider(create: (_) => ThemeSettingsProvider()..load()),
      ],
      child: const DrillingApp(),
    ),
  );
}
