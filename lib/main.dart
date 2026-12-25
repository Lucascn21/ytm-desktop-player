import 'package:flutter/material.dart';
import 'views/main_screen.dart';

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
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F0F12),
        fontFamily: 'Segoe UI',
      ),
      home: const MainScreen(),
    );
  }
}
