import 'package:lucerna/core/settings/models/reader_layout.dart';

abstract interface class LayoutChangeable {
  Future<void> applyLayout(ReaderLayout layout);
}
