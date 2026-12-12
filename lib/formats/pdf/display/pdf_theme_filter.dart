import 'dart:ui';

import 'package:lucerna/core/settings/models/reader_theme.dart';

abstract final class PdfThemeFilter {
  static const _redLuminance = 0.2126;
  static const _greenLuminance = 0.7152;
  static const _blueLuminance = 0.0722;
  static const _largestChannelValue = 255.0;
  static const _keepAlpha = [0.0, 0.0, 0.0, 1.0, 0.0];

  static ColorFilter? of(ReaderTheme theme) {
    if (theme == ReaderTheme.day) {
      return null;
    }
    final Color paperColor = Color(theme.backgroundColorValue);
    final Color inkColor = Color(theme.textColorValue);
    return ColorFilter.matrix([
      ..._channelRow(inkColor.r, paperColor.r),
      ..._channelRow(inkColor.g, paperColor.g),
      ..._channelRow(inkColor.b, paperColor.b),
      ..._keepAlpha,
    ]);
  }

  static List<double> _channelRow(double inkChannel, double paperChannel) {
    final double range = paperChannel - inkChannel;
    return [
      range * _redLuminance,
      range * _greenLuminance,
      range * _blueLuminance,
      0.0,
      inkChannel * _largestChannelValue,
    ];
  }
}
