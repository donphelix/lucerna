import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;

import '../adapters/format_registry.dart';
import '../adapters/unsupported_format_exception.dart';
import '../interfaces/book_repository.dart';
import '../interfaces/book_storage.dart';
import '../interfaces/format_support.dart';
import '../models/book.dart';
import '../models/book_import_exception.dart';
import '../models/book_import_result.dart';

class BookImporter {
  BookImporter(
    this._formats,
    this._storage,
    this._books, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const unknownAuthor = 'Unknown author';

  final FormatRegistry _formats;
  final BookStorage _storage;
  final BookRepository _books;
  final DateTime Function() _clock;
  Future<void> _previousImport = Future.value();

  Future<BookImportResult> importBook(
    Uint8List fileBytes, {
    required String fileName,
  }) {
    final thisImport = _previousImport.then(
      (_) => _importOneAtATime(fileBytes, fileName),
    );
    _previousImport = thisImport.then<void>(
      _continueQueue,
      onError: _continueQueueAfterFailure,
    );
    return thisImport;
  }

  Future<BookImportResult> _importOneAtATime(
    Uint8List fileBytes,
    String fileName,
  ) async {
    final bookId = await compute(_contentHash, fileBytes);
    final existingBook = await _books.findById(bookId);
    if (existingBook != null) {
      return BookImportResult(book: existingBook, wasAlreadyInLibrary: true);
    }
    final format = _detectFormat(fileBytes);
    final book = await _unpackAndSave(bookId, format, fileBytes, fileName);
    return BookImportResult(book: book, wasAlreadyInLibrary: false);
  }

  FormatSupport _detectFormat(Uint8List fileBytes) {
    try {
      return _formats.detect(fileBytes);
    } on UnsupportedFormatException {
      throw const BookImportException.unsupportedFormat();
    }
  }

  Future<Book> _unpackAndSave(
    String bookId,
    FormatSupport format,
    Uint8List fileBytes,
    String fileName,
  ) async {
    final bookDirectory = await _storage.createBookDirectory(bookId);
    var isSaved = false;
    try {
      final metadata = await format.createParser().parse(
        fileBytes,
        bookDirectory,
      );
      final book = Book(
        id: bookId,
        title: metadata.title ?? path.basenameWithoutExtension(fileName),
        author: metadata.author ?? unknownAuthor,
        formatId: format.formatId,
        coverPath: metadata.coverPath,
        addedAt: _clock(),
      );
      await _books.add(book);
      isSaved = true;
      return book;
    } on Exception {
      throw const BookImportException.damagedFile();
    } finally {
      if (!isSaved) await _storage.deleteBookDirectory(bookId);
    }
  }

  static void _continueQueue(BookImportResult _) {}

  static void _continueQueueAfterFailure(Object _) {}

  static String _contentHash(Uint8List fileBytes) =>
      sha256.convert(fileBytes).toString();
}
