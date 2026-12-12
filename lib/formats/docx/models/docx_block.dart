import 'package:xml/xml.dart';

import 'package:lucerna/formats/docx/models/docx_list_item.dart';
import 'package:lucerna/formats/docx/models/docx_note_reference.dart';
import 'package:lucerna/formats/logic/word_count.dart';

class DocxBlock {
  const DocxBlock({
    required this.element,
    this.headingLevel,
    this.isTitle = false,
    this.listItem,
    this.noteReferences = const [],
    this.leadingImagePath,
  });

  final XmlElement element;
  final int? headingLevel;
  final bool isTitle;
  final DocxListItem? listItem;
  final List<DocxNoteReference> noteReferences;
  final String? leadingImagePath;

  String get text => element.innerText.trim();

  bool get hasText => text.isNotEmpty;

  int get wordCount => WordCount.of(text);
}
