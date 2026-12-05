import 'dart:async';

import 'package:lucerna/features/reader/domain/models/reader_event.dart';

class ReaderEvents {
  final _events = StreamController<ReaderEvent>.broadcast();

  Stream<ReaderEvent> get stream => _events.stream;

  void emit(ReaderEvent event) => _events.add(event);

  Future<void> dispose() => _events.close();
}
