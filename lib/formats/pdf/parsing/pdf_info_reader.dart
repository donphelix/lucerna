import 'dart:convert';
import 'dart:typed_data';

import 'package:lucerna/formats/models/book_metadata.dart';

abstract final class PdfInfoReader {
  static const _titleKey = 'Title';
  static const _authorKey = 'Author';
  static const _encryptionMarker = '/Encrypt';
  static const _objectEnd = 'endobj';
  static const _dictionaryEnd = '>>';
  static const _longestObjectLength = 8192;
  static const _utf16ByteOrderMark = [0xFE, 0xFF];
  static const _utf8ByteOrderMark = [0xEF, 0xBB, 0xBF];
  static const _backslash = 0x5C;
  static const _openParenthesis = 0x28;
  static const _closeParenthesis = 0x29;
  static const _carriageReturn = 0x0D;
  static const _lineFeed = 0x0A;
  static const _longestOctalEscape = 3;
  static const _octalRadix = 8;
  static const _hexRadix = 16;
  static const _hexDigitsPerByte = 2;
  static const _bitsPerByte = 8;
  static const _byteMask = 0xFF;
  static const _bytesPerUtf16CodeUnit = 2;
  static const _nullCharacter = '\u0000';
  static const _escapedCharacters = {
    'n': 0x0A,
    'r': 0x0D,
    't': 0x09,
    'b': 0x08,
    'f': 0x0C,
  };

  static final _infoReference = RegExp(r'/Info\s+(\d+)\s+(\d+)\s+R');
  static final _inlineInfo = RegExp(r'/Info\s*<<');
  static final _octalDigit = RegExp('[0-7]');
  static final _whitespace = RegExp(r'\s+');

  static BookMetadata read(Uint8List fileBytes) {
    final String fileText = latin1.decode(fileBytes);
    final String? infoDictionary = _infoDictionaryIn(fileText);
    if (infoDictionary == null || fileText.contains(_encryptionMarker)) {
      return const BookMetadata();
    }
    return BookMetadata(
      title: _textValue(fileText, infoDictionary, _titleKey),
      author: _textValue(fileText, infoDictionary, _authorKey),
    );
  }

  static String? _infoDictionaryIn(String fileText) {
    final RegExpMatch? reference = _infoReference
        .allMatches(fileText)
        .lastOrNull;
    if (reference != null) {
      return _objectBody(
        fileText,
        int.parse(reference.group(1)!),
        int.parse(reference.group(2)!),
      );
    }
    final RegExpMatch? inlineInfo = _inlineInfo.allMatches(fileText).lastOrNull;
    if (inlineInfo == null) {
      return null;
    }
    final int dictionaryEnd = fileText.indexOf(_dictionaryEnd, inlineInfo.end);
    if (dictionaryEnd < 0) {
      return null;
    }
    return fileText.substring(inlineInfo.end, dictionaryEnd);
  }

  static String? _objectBody(
    String fileText,
    int objectNumber,
    int generation,
  ) {
    final RegExpMatch? objectStart = RegExp(
      '(?<![0-9])$objectNumber\\s+$generation\\s+obj\\b',
    ).allMatches(fileText).lastOrNull;
    if (objectStart == null) {
      return null;
    }
    final int windowEnd = _windowEnd(fileText, objectStart.end);
    final int objectEnd = fileText.indexOf(_objectEnd, objectStart.end);
    return fileText.substring(
      objectStart.end,
      objectEnd < 0 || objectEnd > windowEnd ? windowEnd : objectEnd,
    );
  }

  static int _windowEnd(String fileText, int windowStart) {
    final int longestEnd = windowStart + _longestObjectLength;
    return longestEnd < fileText.length ? longestEnd : fileText.length;
  }

  static String? _textValue(String fileText, String dictionary, String key) {
    final RegExpMatch? value = RegExp(
      '/$key(?![A-Za-z0-9])\\s*(\\(|<(?!<)|(\\d+)\\s+(\\d+)\\s+R)',
    ).firstMatch(dictionary);
    if (value == null) {
      return null;
    }
    final String? objectNumber = value.group(2);
    if (objectNumber == null) {
      return _decodedString(dictionary, value.end - 1);
    }
    final String? referencedObject = _objectBody(
      fileText,
      int.parse(objectNumber),
      int.parse(value.group(3)!),
    );
    if (referencedObject == null) {
      return null;
    }
    final String trimmedObject = referencedObject.trimLeft();
    if (trimmedObject.isEmpty) {
      return null;
    }
    return _decodedString(trimmedObject, 0);
  }

  static String? _decodedString(String text, int openingIndex) {
    final List<int>? stringBytes = switch (text[openingIndex]) {
      '(' => _literalStringBytes(text, openingIndex + 1),
      '<' => _hexStringBytes(text, openingIndex + 1),
      _ => null,
    };
    if (stringBytes == null) {
      return null;
    }
    final String decoded = _textOf(stringBytes)
        .replaceAll(_nullCharacter, '')
        .trim();
    return decoded.isEmpty ? null : decoded;
  }

  static List<int> _literalStringBytes(String text, int startIndex) {
    final List<int> stringBytes = [];
    int depth = 1;
    int index = startIndex;
    while (index < text.length) {
      final int character = text.codeUnitAt(index);
      if (character == _backslash && index + 1 < text.length) {
        index = _readEscape(text, index + 1, stringBytes);
        continue;
      }
      if (character == _openParenthesis) {
        depth++;
      } else if (character == _closeParenthesis) {
        depth--;
        if (depth == 0) {
          break;
        }
      }
      stringBytes.add(character);
      index++;
    }
    return stringBytes;
  }

  static int _readEscape(String text, int escapeIndex, List<int> stringBytes) {
    final String escaped = text[escapeIndex];
    final int? escapedCharacter = _escapedCharacters[escaped];
    if (escapedCharacter != null) {
      stringBytes.add(escapedCharacter);
      return escapeIndex + 1;
    }
    if (_octalDigit.hasMatch(escaped)) {
      int digitsEnd = escapeIndex;
      while (digitsEnd < text.length &&
          digitsEnd - escapeIndex < _longestOctalEscape &&
          _octalDigit.hasMatch(text[digitsEnd])) {
        digitsEnd++;
      }
      stringBytes.add(
        int.parse(text.substring(escapeIndex, digitsEnd), radix: _octalRadix) &
            _byteMask,
      );
      return digitsEnd;
    }
    final int escapedCode = text.codeUnitAt(escapeIndex);
    if (escapedCode == _carriageReturn) {
      final bool isFollowedByLineFeed =
          escapeIndex + 1 < text.length &&
          text.codeUnitAt(escapeIndex + 1) == _lineFeed;
      return escapeIndex + (isFollowedByLineFeed ? 2 : 1);
    }
    if (escapedCode == _lineFeed) {
      return escapeIndex + 1;
    }
    stringBytes.add(escapedCode);
    return escapeIndex + 1;
  }

  static List<int>? _hexStringBytes(String text, int startIndex) {
    final int closingIndex = text.indexOf('>', startIndex);
    if (closingIndex < 0) {
      return null;
    }
    String hexDigits = text
        .substring(startIndex, closingIndex)
        .replaceAll(_whitespace, '');
    if (hexDigits.length.isOdd) {
      hexDigits = '${hexDigits}0';
    }
    final List<int> stringBytes = [];
    for (
      int digitIndex = 0;
      digitIndex < hexDigits.length;
      digitIndex += _hexDigitsPerByte
    ) {
      final int? byte = int.tryParse(
        hexDigits.substring(digitIndex, digitIndex + _hexDigitsPerByte),
        radix: _hexRadix,
      );
      if (byte == null) {
        return null;
      }
      stringBytes.add(byte);
    }
    return stringBytes;
  }

  static String _textOf(List<int> stringBytes) {
    if (_startsWith(stringBytes, _utf16ByteOrderMark)) {
      return _utf16BigEndian(stringBytes.sublist(_utf16ByteOrderMark.length));
    }
    if (_startsWith(stringBytes, _utf8ByteOrderMark)) {
      return utf8.decode(
        stringBytes.sublist(_utf8ByteOrderMark.length),
        allowMalformed: true,
      );
    }
    return latin1.decode(stringBytes);
  }

  static String _utf16BigEndian(List<int> stringBytes) {
    final List<int> codeUnits = [
      for (
        int byteIndex = 0;
        byteIndex + 1 < stringBytes.length;
        byteIndex += _bytesPerUtf16CodeUnit
      )
        (stringBytes[byteIndex] << _bitsPerByte) | stringBytes[byteIndex + 1],
    ];
    return String.fromCharCodes(codeUnits);
  }

  static bool _startsWith(List<int> stringBytes, List<int> prefix) {
    if (stringBytes.length < prefix.length) {
      return false;
    }
    for (int index = 0; index < prefix.length; index++) {
      if (stringBytes[index] != prefix[index]) {
        return false;
      }
    }
    return true;
  }
}
