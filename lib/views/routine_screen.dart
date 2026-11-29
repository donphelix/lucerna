import 'package:material_ui/material_ui.dart';

import 'widgets/empty_state.dart';

class RoutineScreen extends StatelessWidget {
  const RoutineScreen({super.key});

  static const title = 'Routine';
  static const emptyMessage = 'No reading yet';
  static const emptyHint = 'Your daily goal and streak will appear here.';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(title)),
    body: const EmptyState(
      icon: Icons.local_fire_department_outlined,
      message: emptyMessage,
      hint: emptyHint,
    ),
  );
}
