import 'package:lucerna/features/backup/domain/interfaces/app_closer.dart';

class FakeAppCloser implements AppCloser {
  bool isClosed = false;

  @override
  Future<void> close() async => isClosed = true;
}
