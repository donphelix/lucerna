import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import 'package:lucerna/features/backup/domain/interfaces/app_closer.dart';

class DeviceAppCloser implements AppCloser {
  const DeviceAppCloser(this._database);

  final Database _database;

  @override
  Future<void> close() async {
    await _database.close();
    await SystemNavigator.pop();
  }
}
