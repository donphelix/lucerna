import 'package:lucerna/core/settings/models/reader_theme.dart';

abstract interface class Themable {
  Future<void> applyTheme(ReaderTheme theme);
}
