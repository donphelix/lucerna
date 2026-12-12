import 'package:xml/xml.dart';

class DocxRunFormat {
  const DocxRunFormat({
    this.isBold = false,
    this.isItalic = false,
    this.isUnderlined = false,
    this.isStruckThrough = false,
    this.isSuperscript = false,
    this.isSubscript = false,
  });

  static const plain = DocxRunFormat();

  final bool isBold;
  final bool isItalic;
  final bool isUnderlined;
  final bool isStruckThrough;
  final bool isSuperscript;
  final bool isSubscript;

  List<XmlNode> wrap(List<XmlNode> content) {
    List<XmlNode> wrapped = content;
    for (final (bool isApplied, String tagName) in [
      (isSubscript, 'sub'),
      (isSuperscript, 'sup'),
      (isStruckThrough, 's'),
      (isUnderlined, 'u'),
      (isItalic, 'em'),
      (isBold, 'strong'),
    ]) {
      if (isApplied) {
        wrapped = [XmlElement(XmlName.parts(tagName), const [], wrapped)];
      }
    }
    return wrapped;
  }
}
