import 'package:material_ui/material_ui.dart';

import 'widgets/empty_state.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key});

  static const title = 'Library';
  static const emptyMessage = 'No books yet';
  static const emptyHint = 'Books you import will appear here.';

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text(title)),
    body: const EmptyState(
      icon: Icons.auto_stories_outlined,
      message: emptyMessage,
      hint: emptyHint,
    ),
  );
}
