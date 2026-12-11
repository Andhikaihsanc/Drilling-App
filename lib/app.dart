import 'package:flutter/material.dart';

import 'screens/home_screen.dart';
import 'app_theme.dart';

class DrillingApp extends StatelessWidget {
  const DrillingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Drilling Activity Tracker',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const HomeScreen(),
    );
  }
}
