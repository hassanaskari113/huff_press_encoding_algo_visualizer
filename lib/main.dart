import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const HuffPressApp());
}

class HuffPressApp extends StatelessWidget {
  const HuffPressApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'HuffPress', debugShowCheckedModeBanner: false, home: const HomeScreen());
  }
}
