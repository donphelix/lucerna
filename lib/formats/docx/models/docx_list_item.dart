import 'package:lucerna/formats/docx/models/docx_list_reference.dart';

class DocxListItem {
  const DocxListItem({required this.reference, required this.isOrdered});

  final DocxListReference reference;
  final bool isOrdered;

  int get level => reference.level;

  bool belongsToSameListAs(DocxListItem other) =>
      other.reference.numberingId == reference.numberingId &&
      other.isOrdered == isOrdered;
}
