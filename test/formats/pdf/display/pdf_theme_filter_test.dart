import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/settings/models/reader_theme.dart';
import 'package:lucerna/formats/pdf/display/pdf_theme_filter.dart';

void main() {
  const int matrixColumns = 5;
  const double largestChannelValue = 255;

  List<double> filtered(ColorFilter filter, Color color) {
    final List<double> matrix = _matrixOf(filter);
    final List<double> input = [
      color.r * largestChannelValue,
      color.g * largestChannelValue,
      color.b * largestChannelValue,
      color.a * largestChannelValue,
      1,
    ];
    return [
      for (int row = 0; row < 3; row++)
        [
          for (int column = 0; column < matrixColumns; column++)
            matrix[row * matrixColumns + column] * input[column],
        ].reduce((total, value) => total + value),
    ];
  }

  List<double> channelsOf(int colorValue) {
    final Color color = Color(colorValue);
    return [
      color.r * largestChannelValue,
      color.g * largestChannelValue,
      color.b * largestChannelValue,
    ];
  }

  test('leaves pages as they are in the Day theme', () {
    expect(PdfThemeFilter.of(ReaderTheme.day), isNull);
  });

  for (final ReaderTheme theme in [
    ReaderTheme.evening,
    ReaderTheme.night,
    ReaderTheme.midnight,
  ]) {
    test('turns white paper and black ink into ${theme.label} colours', () {
      final ColorFilter filter = PdfThemeFilter.of(theme)!;

      final List<double> paper = filtered(filter, const Color(0xFFFFFFFF));
      final List<double> ink = filtered(filter, const Color(0xFF000000));

      for (int channel = 0; channel < 3; channel++) {
        expect(
          paper[channel],
          closeTo(channelsOf(theme.backgroundColorValue)[channel], 0.5),
        );
        expect(
          ink[channel],
          closeTo(channelsOf(theme.textColorValue)[channel], 0.5),
        );
      }
    });
  }
}

List<double> _matrixOf(ColorFilter filter) {
  final String description = filter.toString();
  final RegExpMatch match = RegExp(r'\[(.*)\]').firstMatch(description)!;
  return [
    for (final String value in match.group(1)!.split(','))
      double.parse(value.trim()),
  ];
}
