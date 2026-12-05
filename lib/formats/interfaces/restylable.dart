import 'package:lucerna/core/settings/models/reader_settings.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';

abstract interface class Restylable {
  Future<void> applySettings(ReaderSettings settings, ReaderTheme theme);
}
