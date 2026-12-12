import 'dart:typed_data';

import 'package:path/path.dart' as path;
import 'package:xml/xml.dart';

import 'package:lucerna/formats/docx/models/docx_block.dart';
import 'package:lucerna/formats/docx/models/docx_list_item.dart';
import 'package:lucerna/formats/docx/models/docx_list_reference.dart';
import 'package:lucerna/formats/docx/models/docx_note_kind.dart';
import 'package:lucerna/formats/docx/models/docx_note_reference.dart';
import 'package:lucerna/formats/docx/models/docx_run_format.dart';
import 'package:lucerna/formats/docx/parsing/docx_list_reference_reader.dart';
import 'package:lucerna/formats/docx/parsing/docx_numbering.dart';
import 'package:lucerna/formats/docx/parsing/docx_package.dart';
import 'package:lucerna/formats/docx/parsing/docx_relationships.dart';
import 'package:lucerna/formats/docx/parsing/docx_run_format_reader.dart';
import 'package:lucerna/formats/docx/parsing/docx_styles.dart';
import 'package:lucerna/formats/docx/parsing/docx_xml.dart';

class DocxHtmlWriter {
  DocxHtmlWriter(this._package, this._styles, this._numbering);

  static const mediaFolder = 'media';
  static const _displayableImageExtensions = {
    '.png',
    '.jpg',
    '.jpeg',
    '.gif',
    '.webp',
    '.svg',
  };
  static const _ignoredInlineElements = {
    'del',
    'moveFrom',
    'delText',
    'instrText',
    'fldChar',
    'commentReference',
    'commentRangeStart',
    'commentRangeEnd',
    'footnoteRef',
    'endnoteRef',
    'separator',
    'continuationSeparator',
    'lastRenderedPageBreak',
    'bookmarkStart',
    'bookmarkEnd',
    'proofErr',
    'sym',
  };
  static const _propertiesSuffix = 'Pr';
  static const _breaksLeftToTheReader = {'page', 'column'};
  static const _verticalMergeStart = 'restart';
  static const _wordSpace = ' ';
  static const _nonBreakingHyphen = '-';
  static const _softHyphen = '­';
  static const _alignmentStyles = {
    'center': 'text-align: center',
    'right': 'text-align: right',
    'end': 'text-align: right',
  };
  static final _unsafeFileNameCharacters = RegExp(r'[^A-Za-z0-9._-]');

  final DocxPackage _package;
  final DocxStyles _styles;
  final DocxNumbering _numbering;
  final Map<String, Uint8List> _mediaFiles = {};
  final Map<String, String> _mediaPathByPackagePath = {};
  int _lastNoteNumber = 0;

  Map<String, Uint8List> get mediaFiles => Map.unmodifiable(_mediaFiles);

  List<DocxBlock> blocksOf(
    XmlElement container,
    DocxRelationships relationships,
  ) => [
    for (final XmlElement child in container.childElements)
      ..._blocksFrom(child, relationships),
  ];

  List<XmlElement> noteParagraphs(
    DocxNoteReference reference,
    XmlElement note,
    DocxRelationships relationships,
  ) {
    final _BlockContext context = _BlockContext(relationships);
    final List<XmlElement> paragraphs = [
      for (final XmlElement paragraph in DocxXml.childrenNamed(note, 'p'))
        if (_visibleContentOf(paragraph, context) case final content?)
          XmlElement(XmlName.parts('p'), const [], content),
    ];
    if (paragraphs.isEmpty) {
      return const [];
    }
    paragraphs.first.children.insertAll(0, [
      XmlElement(XmlName.parts('sup'), const [], [
        XmlText('${reference.number}'),
      ]),
      XmlText(_wordSpace),
    ]);
    return paragraphs;
  }

  Iterable<DocxBlock> _blocksFrom(
    XmlElement element,
    DocxRelationships relationships,
  ) sync* {
    switch (element.name.local) {
      case 'p':
        if (_paragraphBlock(element, relationships) case final block?) {
          yield block;
        }
      case 'tbl':
        final _BlockContext context = _BlockContext(relationships);
        if (_tableElement(element, context) case final table?) {
          yield context.blockOf(table);
        }
      case 'sdt':
        if (DocxXml.childNamed(element, 'sdtContent') case final content?) {
          yield* blocksOf(content, relationships);
        }
      case 'customXml' || 'ins' || 'moveTo':
        yield* blocksOf(element, relationships);
      case 'AlternateContent':
        if (element.childElements.firstOrNull case final choice?) {
          yield* blocksOf(choice, relationships);
        }
    }
  }

  DocxBlock? _paragraphBlock(
    XmlElement paragraph,
    DocxRelationships relationships,
  ) {
    final _BlockContext context = _BlockContext(relationships);
    final List<XmlNode>? content = _visibleContentOf(paragraph, context);
    if (content == null) {
      return null;
    }
    final XmlElement? properties = DocxXml.childNamed(paragraph, 'pPr');
    final String? styleId = DocxXml.childValue(properties, 'pStyle');
    final bool isTitle = _styles.isTitle(styleId);
    final int? headingLevel =
        DocxStyles.outlineHeadingLevel(properties) ??
        _styles.headingLevelOf(styleId);
    final DocxListItem? listItem = isTitle || headingLevel != null
        ? null
        : _listItemOf(properties, styleId);
    final String tagName = switch ((isTitle, headingLevel, listItem)) {
      (true, _, _) => 'h1',
      (_, final int level?, _) => 'h$level',
      (_, _, _?) => 'li',
      _ => 'p',
    };
    return context.blockOf(
      XmlElement(XmlName.parts(tagName), _alignmentOf(properties), content),
      headingLevel: headingLevel,
      isTitle: isTitle,
      listItem: listItem,
    );
  }

  DocxListItem? _listItemOf(XmlElement? properties, String? styleId) {
    final DocxListReference? reference =
        DocxListReferenceReader.read(properties) ?? _styles.listOf(styleId);
    if (reference == null || !reference.isNumbered) {
      return null;
    }
    return DocxListItem(
      reference: reference,
      isOrdered: _numbering.isOrdered(reference),
    );
  }

  List<XmlAttribute> _alignmentOf(XmlElement? properties) {
    final String? alignmentStyle =
        _alignmentStyles[DocxXml.childValue(properties, 'jc')];
    return alignmentStyle == null
        ? const []
        : [XmlAttribute(XmlName.parts('style'), alignmentStyle)];
  }

  XmlElement? _tableElement(XmlElement table, _BlockContext context) {
    final List<XmlElement> rows = [
      for (final XmlElement row in DocxXml.childrenNamed(table, 'tr'))
        XmlElement(XmlName.parts('tr'), const [], [
          for (final XmlElement cell in DocxXml.childrenNamed(row, 'tc'))
            _cellElement(cell, context),
        ]),
    ];
    final XmlElement tableElement = XmlElement(
      XmlName.parts('table'),
      const [],
      rows,
    );
    return _hasVisibleContent(tableElement.children) ? tableElement : null;
  }

  XmlElement _cellElement(XmlElement cell, _BlockContext context) {
    final XmlElement? properties = DocxXml.childNamed(cell, 'tcPr');
    final int columnSpan =
        int.tryParse(DocxXml.childValue(properties, 'gridSpan') ?? '') ?? 1;
    final XmlElement? verticalMerge = DocxXml.childNamed(properties, 'vMerge');
    final bool continuesCellAbove =
        verticalMerge != null &&
        DocxXml.valueOf(verticalMerge) != _verticalMergeStart;
    return XmlElement(XmlName.parts('td'), [
      if (columnSpan > 1) XmlAttribute(XmlName.parts('colspan'), '$columnSpan'),
    ], continuesCellAbove ? const [] : _cellContentOf(cell, context));
  }

  List<XmlNode> _cellContentOf(XmlElement cell, _BlockContext context) => [
    for (final XmlElement child in cell.childElements)
      ...switch (child.name.local) {
        'p' => [
          if (_visibleContentOf(child, context) case final content?)
            XmlElement(
              XmlName.parts('p'),
              _alignmentOf(DocxXml.childNamed(child, 'pPr')),
              content,
            ),
        ],
        'tbl' => [?_tableElement(child, context)],
        _ => const <XmlNode>[],
      },
  ];

  List<XmlNode>? _visibleContentOf(
    XmlElement paragraph,
    _BlockContext context,
  ) {
    final List<XmlNode> content = _inlineContentOf(paragraph, context);
    return _hasVisibleContent(content) ? content : null;
  }

  static bool _hasVisibleContent(List<XmlNode> nodes) {
    final XmlElement wrapper = XmlElement(
      XmlName.parts('span'),
      const [],
      nodes.map((node) => node.copy()),
    );
    return wrapper.innerText.trim().isNotEmpty ||
        wrapper.descendantElements.any(
          (element) => element.name.local == 'img',
        );
  }

  List<XmlNode> _inlineContentOf(XmlElement container, _BlockContext context) =>
      [
        for (final XmlElement child in container.childElements)
          ..._inlineNodesFrom(child, context),
      ];

  List<XmlNode> _inlineNodesFrom(XmlElement element, _BlockContext context) {
    final String name = element.name.local;
    if (name.endsWith(_propertiesSuffix) ||
        _ignoredInlineElements.contains(name)) {
      return const [];
    }
    return switch (name) {
      'r' => _runFormatOf(element).wrap(_inlineContentOf(element, context)),
      't' => context.text(element.innerText),
      'tab' || 'ptab' => context.text(_wordSpace),
      'noBreakHyphen' => context.text(_nonBreakingHyphen),
      'softHyphen' => context.text(_softHyphen),
      'br' || 'cr' => _lineBreak(element),
      'drawing' || 'pict' || 'object' => _drawingContentOf(element, context),
      'hyperlink' => _hyperlink(element, context),
      'footnoteReference' => _noteMark(DocxNoteKind.footnote, element, context),
      'endnoteReference' => _noteMark(DocxNoteKind.endnote, element, context),
      'AlternateContent' => [
        if (element.childElements.firstOrNull case final choice?)
          ..._inlineContentOf(choice, context),
      ],
      _ => _inlineContentOf(element, context),
    };
  }

  DocxRunFormat _runFormatOf(XmlElement run) {
    final XmlElement? runProperties = DocxXml.childNamed(run, 'rPr');
    return DocxRunFormatReader.read(
      runProperties,
      inherited: _styles.runFormatOf(
        DocxXml.childValue(runProperties, 'rStyle'),
      ),
    );
  }

  static List<XmlNode> _lineBreak(XmlElement lineBreak) =>
      _breaksLeftToTheReader.contains(DocxXml.attribute(lineBreak, 'type'))
      ? const []
      : [XmlElement(XmlName.parts('br'))];

  List<XmlNode> _drawingContentOf(XmlElement drawing, _BlockContext context) {
    final String description =
        DocxXml.attribute(
          DocxXml.descendantsNamed(drawing, 'docPr').firstOrNull,
          'descr',
        ) ??
        '';
    return [
      for (final XmlElement picture in drawing.descendantElements.where(
        _isPictureOutsideTextBox,
      ))
        ..._image(
          DocxXml.attribute(picture, 'embed') ??
              DocxXml.attribute(picture, 'id'),
          description,
          context,
        ),
      for (final XmlElement textBox in DocxXml.descendantsNamed(
        drawing,
        'txbxContent',
      ))
        for (final XmlElement paragraph in DocxXml.descendantsNamed(
          textBox,
          'p',
        ))
          if (_visibleContentOf(paragraph, context) case final content?) ...[
            XmlElement(XmlName.parts('br')),
            ...content,
          ],
    ];
  }

  static bool _isPictureOutsideTextBox(XmlElement element) =>
      (element.name.local == 'blip' || element.name.local == 'imagedata') &&
      !element.ancestorElements.any(
        (ancestor) => ancestor.name.local == 'txbxContent',
      );

  List<XmlNode> _image(
    String? relationshipId,
    String description,
    _BlockContext context,
  ) {
    final String? packagePath = relationshipId == null
        ? null
        : context.relationships.packagePathOf(relationshipId);
    final String? mediaPath = packagePath == null
        ? null
        : _mediaPathOf(packagePath);
    if (mediaPath == null) {
      return const [];
    }
    context.noteImage(mediaPath);
    return [
      XmlElement(XmlName.parts('img'), [
        XmlAttribute(XmlName.parts('src'), mediaPath),
        XmlAttribute(XmlName.parts('alt'), description),
      ]),
    ];
  }

  String? _mediaPathOf(String packagePath) {
    final String? knownMediaPath = _mediaPathByPackagePath[packagePath];
    if (knownMediaPath != null) {
      return knownMediaPath;
    }
    final Uint8List? imageBytes = _package.bytesAt(packagePath);
    final String fileName = path.posix
        .basename(packagePath)
        .replaceAll(_unsafeFileNameCharacters, '-');
    if (imageBytes == null ||
        !_displayableImageExtensions.contains(
          path.posix.extension(fileName).toLowerCase(),
        )) {
      return null;
    }
    String mediaPath = '$mediaFolder/$fileName';
    if (_mediaFiles.containsKey(mediaPath)) {
      mediaPath = '$mediaFolder/${_mediaFiles.length}-$fileName';
    }
    _mediaFiles[mediaPath] = imageBytes;
    _mediaPathByPackagePath[packagePath] = mediaPath;
    return mediaPath;
  }

  List<XmlNode> _hyperlink(XmlElement hyperlink, _BlockContext context) {
    final List<XmlNode> content = _inlineContentOf(hyperlink, context);
    final String? relationshipId = DocxXml.attribute(hyperlink, 'id');
    final String? link = relationshipId == null
        ? null
        : context.relationships.externalLinkOf(relationshipId);
    if (link == null) {
      return content;
    }
    return [
      XmlElement(XmlName.parts('a'), [
        XmlAttribute(XmlName.parts('href'), link),
      ], content),
    ];
  }

  List<XmlNode> _noteMark(
    DocxNoteKind kind,
    XmlElement reference,
    _BlockContext context,
  ) {
    final String? noteId = DocxXml.attribute(reference, 'id');
    if (noteId == null) {
      return const [];
    }
    _lastNoteNumber++;
    context.noteReferences.add(
      DocxNoteReference(kind: kind, noteId: noteId, number: _lastNoteNumber),
    );
    return [
      XmlElement(XmlName.parts('sup'), const [], [XmlText('$_lastNoteNumber')]),
    ];
  }
}

class _BlockContext {
  _BlockContext(this.relationships);

  final DocxRelationships relationships;
  final List<DocxNoteReference> noteReferences = [];
  String? _leadingImagePath;
  bool _hasText = false;

  List<XmlNode> text(String text) {
    if (text.trim().isNotEmpty) {
      _hasText = true;
    }
    return [XmlText(text)];
  }

  void noteImage(String mediaPath) {
    if (!_hasText) {
      _leadingImagePath ??= mediaPath;
    }
  }

  DocxBlock blockOf(
    XmlElement element, {
    int? headingLevel,
    bool isTitle = false,
    DocxListItem? listItem,
  }) => DocxBlock(
    element: element,
    headingLevel: headingLevel,
    isTitle: isTitle,
    listItem: listItem,
    noteReferences: List.unmodifiable(noteReferences),
    leadingImagePath: _leadingImagePath,
  );
}
