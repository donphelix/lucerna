import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/features/library/presentation/screens/library_screen.dart';
import 'package:lucerna/features/reader/presentation/screens/reader_screen.dart';
import 'package:lucerna/features/reminder/reminder_providers.dart';
import 'package:lucerna/features/routine/presentation/screens/routine_screen.dart';
import 'package:lucerna/features/settings/presentation/screens/settings_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  static const railMinimumWidth = 600.0;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  static const _libraryTabIndex = 0;

  static const _tabScreens = [
    LibraryScreen(),
    RoutineScreen(),
    SettingsScreen(),
  ];

  static const _tabs = [
    _HomeTab(
      label: LibraryScreen.title,
      icon: Icons.menu_book_outlined,
      selectedIcon: Icons.menu_book,
    ),
    _HomeTab(
      label: RoutineScreen.title,
      icon: Icons.local_fire_department_outlined,
      selectedIcon: Icons.local_fire_department,
    ),
    _HomeTab(
      label: SettingsScreen.title,
      icon: Icons.settings_outlined,
      selectedIcon: Icons.settings,
    ),
  ];

  final GlobalKey _tabScreensKey = GlobalKey();

  int _selectedTabIndex = _libraryTabIndex;

  void _selectTab(int tabIndex) => setState(() => _selectedTabIndex = tabIndex);

  void _openFromReminder(Book book) {
    _selectTab(_libraryTabIndex);
    Navigator.of(context)
      ..popUntil((route) => route.isFirst)
      ..push(MaterialPageRoute<void>(builder: (_) => ReaderScreen(book: book)));
  }

  @override
  Widget build(BuildContext context) {
    ref
      ..watch(reminderRefresherProvider)
      ..listen(tappedReminderBooksProvider, (_, tappedBook) {
        if (tappedBook case AsyncData(value: final book)) {
          _openFromReminder(book);
        }
      });
    return _tabbedHome();
  }

  Widget _tabbedHome() {
    final bool hasRoomForRail =
        MediaQuery.sizeOf(context).width >= HomeScreen.railMinimumWidth;
    return Scaffold(
      body: Row(
        children: [
          if (hasRoomForRail) _navigationRail(),
          Expanded(
            child: MediaQuery.removePadding(
              key: _tabScreensKey,
              context: context,
              removeLeft: hasRoomForRail,
              child: IndexedStack(
                index: _selectedTabIndex,
                children: _tabScreens,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: hasRoomForRail ? null : _navigationBar(),
    );
  }

  Widget _navigationRail() => NavigationRail(
    selectedIndex: _selectedTabIndex,
    onDestinationSelected: _selectTab,
    labelType: NavigationRailLabelType.all,
    destinations: [
      for (final tab in _tabs)
        NavigationRailDestination(
          icon: Icon(tab.icon),
          selectedIcon: Icon(tab.selectedIcon),
          label: Text(tab.label),
        ),
    ],
  );

  Widget _navigationBar() => NavigationBar(
    selectedIndex: _selectedTabIndex,
    onDestinationSelected: _selectTab,
    destinations: [
      for (final tab in _tabs)
        NavigationDestination(
          icon: Icon(tab.icon),
          selectedIcon: Icon(tab.selectedIcon),
          label: tab.label,
        ),
    ],
  );
}

class _HomeTab {
  const _HomeTab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
