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
    return _tabs();
  }

  Widget _tabs() => Scaffold(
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
