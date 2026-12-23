import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/formats/pdf/logic/pdf_visible_area.dart';
import 'package:lucerna/formats/pdf/models/pdf_view_position.dart';

void main() {
  const double pageWidth = 400;
  const double pageHeight = 600;
  const double spacing = 10;
  final List<Rect> stackedPages = [
    for (int pageIndex = 0; pageIndex < 4; pageIndex++)
      Rect.fromLTWH(
        0,
        pageIndex * (pageHeight + spacing),
        pageWidth,
        pageHeight,
      ),
  ];
  final List<Rect> sideBySidePages = [
    for (int pageIndex = 0; pageIndex < 4; pageIndex++)
      Rect.fromLTWH(pageIndex * 1000 + 100, 50, pageWidth, pageHeight),
  ];

  test('a page shown whole in its own slot is seen to its end', () {
    final PdfViewPosition position = PdfVisibleArea.positionOf(
      sideBySidePages,
      const Rect.fromLTWH(2000, 0, 1000, 700),
    )!;

    expect(position.pageIndex, 2);
    expect(position.pageProgression, 1.0);
    expect(position.documentProgression, 3 / 4);
  });

  test('the first page is the one at the top of the view', () {
    final PdfViewPosition position = PdfVisibleArea.positionOf(
      stackedPages,
      const Rect.fromLTWH(0, 300, pageWidth, 600),
    )!;

    expect(position.pageIndex, 0);
    expect(position.pageProgression, 1.0);
    expect(position.documentProgression, closeTo((1 + 290 / 600) / 4, 1e-9));
  });

  test('a zoomed page is seen down to the bottom of the view', () {
    final PdfViewPosition position = PdfVisibleArea.positionOf(
      stackedPages,
      const Rect.fromLTWH(0, 610, 200, 150),
    )!;

    expect(position.pageIndex, 1);
    expect(position.pageProgression, closeTo(150 / 600, 1e-9));
  });

  test('the end of the last page is the end of the document', () {
    final PdfViewPosition position = PdfVisibleArea.positionOf(
      stackedPages,
      Rect.fromLTRB(
        0,
        stackedPages.last.bottom - 600,
        pageWidth,
        stackedPages.last.bottom,
      ),
    )!;

    expect(position.documentProgression, 1.0);
  });

  test('no position while only the gap between pages shows', () {
    expect(
      PdfVisibleArea.positionOf(
        sideBySidePages,
        const Rect.fromLTWH(0, 0, 50, 50),
      ),
      isNull,
    );
  });

  test('knows when a whole page shows and when it is zoomed in', () {
    const List<Rect> pages = [Rect.fromLTWH(0, 0, 400, 600)];

    expect(
      PdfVisibleArea.showsWholePage(
        pages,
        const Rect.fromLTWH(-100, 0, 600, 600),
      ),
      isTrue,
    );
    expect(
      PdfVisibleArea.showsWholePage(
        pages,
        const Rect.fromLTWH(100, 100, 200, 300),
      ),
      isFalse,
    );
  });

  test('returns to a place inside a tall page', () {
    const Rect tallPage = Rect.fromLTWH(0, 1000, 400, 1200);

    expect(PdfVisibleArea.viewTopFor(tallPage, 600, 0.75), 1300);
    expect(PdfVisibleArea.viewTopFor(tallPage, 600, 0.25), 1000);
  });
}
