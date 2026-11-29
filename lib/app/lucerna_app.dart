import 'package:material_ui/material_ui.dart';

import 'package:lucerna/app/home_screen.dart';

class LucernaApp extends StatelessWidget {
  const LucernaApp({super.key});

  static const title = 'Lucerna';
  static const _seedColor = Colors.brown;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: title,
    theme: ThemeData(colorSchemeSeed: _seedColor),
    darkTheme: ThemeData(
      colorSchemeSeed: _seedColor,
      brightness: Brightness.dark,
    ),
    home: const HomeScreen(),
  );
}
