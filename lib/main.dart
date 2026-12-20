import 'package:flutter/material.dart';

import 'features/detector/waste_detector_page.dart';

void main() {
  runApp(const TrashCvApp());
}

class TrashCvApp extends StatelessWidget {
  const TrashCvApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF287A5A);

    return MaterialApp(
      title: 'Pilah Sampah',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: seedColor,
          surface: const Color(0xFFF7F8F3),
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F8F3),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF7F8F3),
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: const WasteDetectorPage(),
    );
  }
}
