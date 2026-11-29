class UnsupportedFormatException implements Exception {
  const UnsupportedFormatException();

  @override
  String toString() => 'This file type is not supported.';
}
