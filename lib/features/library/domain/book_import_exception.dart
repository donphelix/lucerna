class BookImportException implements Exception {
  const BookImportException.unsupportedFormat()
    : message = 'This file type is not supported.';

  const BookImportException.damagedFile()
    : message = 'This book is damaged or incomplete.';

  final String message;

  @override
  String toString() => message;
}
