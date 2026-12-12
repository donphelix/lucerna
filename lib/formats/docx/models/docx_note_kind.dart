enum DocxNoteKind {
  footnote(partPath: 'word/footnotes.xml', elementName: 'footnote'),
  endnote(partPath: 'word/endnotes.xml', elementName: 'endnote');

  const DocxNoteKind({required this.partPath, required this.elementName});

  final String partPath;
  final String elementName;
}
