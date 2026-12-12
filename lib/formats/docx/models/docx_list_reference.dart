class DocxListReference {
  const DocxListReference({required this.numberingId, required this.level});

  static const noNumberingId = '0';

  final String numberingId;
  final int level;

  bool get isNumbered => numberingId != noNumberingId;
}
