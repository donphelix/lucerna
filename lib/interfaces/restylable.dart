import '../models/reader_settings.dart';

abstract interface class Restylable {
  Future<void> applySettings(ReaderSettings settings);
}
