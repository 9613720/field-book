import 'package:flutter/material.dart';

import 'input_screen.dart';

void main() => runApp(const FieldBookApp());

class FieldBookApp extends StatelessWidget {
  const FieldBookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'פנקס שדה',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF2E6B4F),
        useMaterial3: true,
      ),
      // כל האפליקציה מימין לשמאל
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: const InputScreen(),
    );
  }
}
