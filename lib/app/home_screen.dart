import 'package:material_ui/material_ui.dart';

import 'package:lucerna/features/library/presentation/library_screen.dart';
import 'package:lucerna/features/routine/presentation/routine_screen.dart';
import 'package:lucerna/features/settings/presentation/settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _tabScreens = [
    LibraryScreen(),
    RoutineScreen(),
    SettingsScreen(),
  ];

  int _selectedTabIndex = 0;

  void _selectTab(int tabIndex) => setState(() => _selectedTabIndex = tabIndex);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: IndexedStack(index: _selectedTabIndex, children: _tabScreens),
    bottomNavigationBar: NavigationBar(
      selectedIndex: _selectedTabIndex,
      onDestinationSelected: _selectTab,
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.menu_book_outlined),
          selectedIcon: Icon(Icons.menu_book),
          label: LibraryScreen.title,
        ),
        NavigationDestination(
          icon: Icon(Icons.local_fire_department_outlined),
          selectedIcon: Icon(Icons.local_fire_department),
          label: RoutineScreen.title,
        ),
        NavigationDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: SettingsScreen.title,
        ),
      ],
    ),
  );
}
