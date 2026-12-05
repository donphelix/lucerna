import 'package:sqflite/sqflite.dart';

import 'package:lucerna/features/routine/domain/interfaces/finished_book_counter.dart';

class LocalFinishedBookCounter implements FinishedBookCounter {
  const LocalFinishedBookCounter(this._database);

  static const _countBooksFinishedSince =
      'SELECT COUNT(*) AS finished FROM books WHERE finished_at >= ?';

  final Database _database;

  @override
  Future<int> booksFinishedSince(DateTime since) async {
    final rows = await _database.rawQuery(_countBooksFinishedSince, [
      since.millisecondsSinceEpoch,
    ]);
    return rows.single['finished']! as int;
  }
}
