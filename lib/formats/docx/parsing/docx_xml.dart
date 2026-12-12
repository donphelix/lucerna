import 'package:xml/xml.dart';

abstract final class DocxXml {
  static const _switchedOffValues = {'0', 'false', 'off', 'none'};

  static Iterable<XmlElement> childrenNamed(
    XmlElement element,
    String localName,
  ) => element.childElements.where((child) => child.name.local == localName);

  static XmlElement? childNamed(XmlElement? element, String localName) =>
      element == null ? null : childrenNamed(element, localName).firstOrNull;

  static Iterable<XmlElement> descendantsNamed(
    XmlNode node,
    String localName,
  ) => node.descendantElements.where(
    (descendant) => descendant.name.local == localName,
  );

  static String? attribute(XmlElement? element, String localName) => element
      ?.attributes
      .where((attribute) => attribute.name.local == localName)
      .firstOrNull
      ?.value;

  static String? valueOf(XmlElement? element) => attribute(element, 'val');

  static String? childValue(XmlElement? element, String localName) =>
      valueOf(childNamed(element, localName));

  static bool isSwitchedOn(XmlElement? toggle) {
    if (toggle == null) {
      return false;
    }
    final String? value = valueOf(toggle);
    return value == null || !_switchedOffValues.contains(value.toLowerCase());
  }
}
