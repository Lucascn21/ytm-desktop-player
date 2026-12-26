import 'package:flutter/material.dart';
import 'views/main_screen.dart';
import 'views/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const YTMDesktopApp());
}

class YTMDesktopApp extends StatelessWidget {
  const YTMDesktopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'YouTube Music',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const MainScreen(),
    );
  }
}
