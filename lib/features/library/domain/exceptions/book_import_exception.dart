class BookImportException implements Exception {
  const BookImportException.unsupportedFormat()
    : message = 'This file type is not supported.';

  const BookImportException.oldWordDocument()
    : message =
          'Old Word documents (.doc) cannot be opened. '
          'Save it as .docx or PDF in Word, then open that.';

  const BookImportException.damagedFile()
    : message = 'This book is damaged or incomplete.';

  final String message;

  @override
  String toString() => message;
}
