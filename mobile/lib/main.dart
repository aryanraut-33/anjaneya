import 'package:material_ui/material_ui.dart';

import 'features/benchmark/benchmark_screen.dart';

void main() {
  runApp(const AnjaneyaApp());
}

class AnjaneyaApp extends StatelessWidget {
  const AnjaneyaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Anjaneya Companion',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0B0C),
        colorScheme: const ColorScheme.dark(
          surface: Color(0xFF141416),
          primary: Color(0xFFF5F4F0),
          secondary: Color(0xFFD4AF7A),
        ),
      ),
      home: const BenchmarkScreen(),
    );
  }
}
