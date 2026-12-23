import 'dart:ui';

import 'package:lucerna/formats/pdf/models/pdf_view_position.dart';

abstract final class PdfVisibleArea {
  static const _pageStart = 0.0;
  static const _pageEnd = 1.0;
  static const _roundingTolerance = 1.0;

  static PdfViewPosition? positionOf(List<Rect> pageRects, Rect visibleRect) {
    final List<int> visiblePageIndexes = [
      for (final (int pageIndex, Rect pageRect) in pageRects.indexed)
        if (pageRect.overlaps(visibleRect)) pageIndex,
    ];
    if (visiblePageIndexes.isEmpty) {
      return null;
    }
    final int topPageIndex = visiblePageIndexes.first;
    final int bottomPageIndex = visiblePageIndexes.last;
    final double bottomPageProgression = _seenPartOf(
      pageRects[bottomPageIndex],
      visibleRect,
    );
    return PdfViewPosition(
      pageIndex: topPageIndex,
      pageProgression: _seenPartOf(pageRects[topPageIndex], visibleRect),
      documentProgression:
          (bottomPageIndex + bottomPageProgression) / pageRects.length,
    );
  }

  static bool showsWholePage(List<Rect> pageRects, Rect visibleRect) {
    final Rect viewWithTolerance = visibleRect.inflate(_roundingTolerance);
    return pageRects.any(
      (pageRect) =>
          viewWithTolerance.contains(pageRect.topLeft) &&
          viewWithTolerance.contains(pageRect.bottomRight),
    );
  }

  static double viewTopFor(
    Rect pageRect,
    double visibleHeight,
    double pageProgression,
  ) {
    final double seenBottom = pageRect.top + pageRect.height * pageProgression;
    final double viewTop = seenBottom - visibleHeight;
    return viewTop < pageRect.top ? pageRect.top : viewTop;
  }

  static double _seenPartOf(Rect pageRect, Rect visibleRect) =>
      ((visibleRect.bottom - pageRect.top) / pageRect.height).clamp(
        _pageStart,
        _pageEnd,
      );
}
