class PdfViewPosition {
  const PdfViewPosition({
    required this.pageIndex,
    required this.pageProgression,
    required this.documentProgression,
  });

  final int pageIndex;
  final double pageProgression;
  final double documentProgression;

  @override
  bool operator ==(Object other) =>
      other is PdfViewPosition &&
      other.pageIndex == pageIndex &&
      other.pageProgression == pageProgression &&
      other.documentProgression == documentProgression;

  @override
  int get hashCode =>
      Object.hash(pageIndex, pageProgression, documentProgression);
}
