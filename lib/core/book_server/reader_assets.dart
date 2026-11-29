import 'package:flutter/services.dart';

class ReaderAssets {
  const ReaderAssets({required this.styleSheet, required this.script});

  static const urlPathSegment = '__reader';
  static const styleSheetFileName = 'reader.css';
  static const scriptFileName = 'reader.js';
  static const _bundleDirectory = 'assets/reader';

  static const chapterHeadMarkup =
      '<meta name="viewport" content="width=device-width, initial-scale=1, '
      'maximum-scale=1, user-scalable=no"/>'
      '<link rel="stylesheet" href="/$urlPathSegment/$styleSheetFileName"/>'
      '<script src="/$urlPathSegment/$scriptFileName"></script>';

  final String styleSheet;
  final String script;

  static Future<ReaderAssets> load(AssetBundle bundle) async => ReaderAssets(
    styleSheet: await bundle.loadString(
      '$_bundleDirectory/$styleSheetFileName',
    ),
    script: await bundle.loadString('$_bundleDirectory/$scriptFileName'),
  );

  String? contentOf(String fileName) => switch (fileName) {
    styleSheetFileName => styleSheet,
    scriptFileName => script,
    _ => null,
  };
}
