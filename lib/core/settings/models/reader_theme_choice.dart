import 'package:lucerna/core/settings/models/reader_theme.dart';

enum ReaderThemeChoice {
  automatic(label: 'Automatic', fixedTheme: null),
  day(label: 'Day', fixedTheme: ReaderTheme.day),
  evening(label: 'Evening', fixedTheme: ReaderTheme.evening),
  night(label: 'Night', fixedTheme: ReaderTheme.night),
  midnight(label: 'Midnight', fixedTheme: ReaderTheme.midnight);

  const ReaderThemeChoice({required this.label, required this.fixedTheme});

  final String label;
  final ReaderTheme? fixedTheme;

  bool get followsTimeOfDay => fixedTheme == null;
}
