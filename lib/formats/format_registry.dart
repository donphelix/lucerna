import 'dart:typed_data';

import 'package:lucerna/formats/format_support.dart';
import 'package:lucerna/formats/unsupported_format_exception.dart';

class FormatRegistry {
  const FormatRegistry(this._formats);

  final List<FormatSupport> _formats;

  List<String> get fileExtensions => [
    for (final format in _formats) ...format.fileExtensions,
  ];

  FormatSupport detect(Uint8List fileBytes) =>
      _firstWhere((format) => format.canOpen(fileBytes));

  FormatSupport byFormatId(String formatId) =>
      _firstWhere((format) => format.formatId == formatId);

  FormatSupport _firstWhere(bool Function(FormatSupport format) matches) =>
      _formats.firstWhere(
        matches,
        orElse: () => throw const UnsupportedFormatException(),
      );
}
