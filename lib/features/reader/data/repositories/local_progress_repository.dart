import 'package:sqflite/sqflite.dart';

import 'package:lucerna/features/reader/domain/interfaces/progress_repository.dart';
import 'package:lucerna/formats/models/locator.dart';

class LocalProgressRepository implements ProgressRepository {
  LocalProgressRepository(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const _locatorsTable = 'locators';
  static const _bookIdColumn = 'book_id';
  static const _chapterColumn = 'chapter';
  static const _progressionColumn = 'progression';
  static const _totalColumn = 'total';
  static const _updatedAtColumn = 'updated_at';

  final Database _database;
  final DateTime Function() _clock;

  @override
  Future<Locator?> findByBookId(String bookId) async {
    final rows = await _database.query(
      _locatorsTable,
      where: '$_bookIdColumn = ?',
      whereArgs: [bookId],
    );
    if (rows.isEmpty) {
      return null;
    }
    final row = rows.single;
    return Locator(
      bookId: bookId,
      chapterIndex: row[_chapterColumn] as int,
      chapterProgression: (row[_progressionColumn] as num).toDouble(),
      bookProgression: (row[_totalColumn] as num).toDouble(),
    );
  }

  @override
  Future<void> save(Locator locator) => _database.insert(_locatorsTable, {
    _bookIdColumn: locator.bookId,
    _chapterColumn: locator.chapterIndex,
    _progressionColumn: locator.chapterProgression,
    _totalColumn: locator.bookProgression,
    _updatedAtColumn: _clock().millisecondsSinceEpoch,
  }, conflictAlgorithm: ConflictAlgorithm.replace);
}
