import 'package:material_ui/material_ui.dart';

import 'home_screen.dart';
import 'loading_screen.dart';
import 'startup_gate.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TCord',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
      home: StartupGate(
        homeBuilder: (context) =>
            LoadingScreen(homeBuilder: (context) => const HomeScreen()),
      ),
    );
  }
}
