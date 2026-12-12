import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;

import 'package:lucerna/core/books/interfaces/book_content_store.dart';
import 'package:lucerna/core/books/models/book_files.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/features/library/domain/exceptions/book_import_exception.dart';
import 'package:lucerna/features/library/domain/interfaces/book_repository.dart';
import 'package:lucerna/features/library/domain/models/book_import_result.dart';
import 'package:lucerna/formats/exceptions/unsupported_format_exception.dart';
import 'package:lucerna/formats/format_registry.dart';
import 'package:lucerna/formats/interfaces/format_support.dart';
import 'package:lucerna/formats/logic/old_word_signature.dart';

class BookImporter {
  BookImporter(
    this._formats,
    this._store,
    this._books, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static const unknownAuthor = 'Unknown author';

  final FormatRegistry _formats;
  final BookContentStore _store;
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
    return _unpackAndSave(bookId, format, fileBytes, fileName);
  }

  FormatSupport _detectFormat(Uint8List fileBytes) {
    try {
      return _formats.detect(fileBytes);
    } on UnsupportedFormatException {
      if (OldWordSignature.startsFile(fileBytes)) {
        throw const BookImportException.oldWordDocument();
      }
      throw const BookImportException.unsupportedFormat();
    }
  }

  Future<BookImportResult> _unpackAndSave(
    String bookId,
    FormatSupport format,
    Uint8List fileBytes,
    String fileName,
  ) async {
    bool isSaved = false;
    try {
      final metadata = await format.createParser().parse(
        fileBytes,
        BookFiles(_store, bookId),
      );
      final title = metadata.title ?? path.basenameWithoutExtension(fileName);
      final author = metadata.author ?? unknownAuthor;
      final sameBookInLibrary = await _books.findByTitleAndAuthor(
        title,
        author,
      );
      if (sameBookInLibrary != null) {
        return BookImportResult(
          book: sameBookInLibrary,
          wasAlreadyInLibrary: true,
        );
      }
      final book = Book(
        id: bookId,
        title: title,
        author: author,
        formatId: format.formatId,
        coverPath: metadata.coverPath,
        addedAt: _clock(),
      );
      await _books.add(book);
      isSaved = true;
      return BookImportResult(book: book, wasAlreadyInLibrary: false);
    } on Exception {
      throw const BookImportException.damagedFile();
    } finally {
      if (!isSaved) {
        await _store.deleteBook(bookId);
      }
    }
  }

  static void _continueQueue(BookImportResult _) {}

  static void _continueQueueAfterFailure(Object _) {}

  static String _contentHash(Uint8List fileBytes) =>
      sha256.convert(fileBytes).toString();
}
