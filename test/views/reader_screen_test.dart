import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/adapters/format_registry.dart';
import 'package:lucerna/models/book.dart';
import 'package:lucerna/models/table_of_contents_entry.dart';
import 'package:lucerna/providers.dart';
import 'package:lucerna/views/reader_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_format_support.dart';
import '../support/fake_reader_adapter.dart';

void main() {
  final book = Book(
    id: 'walden',
    title: 'Walden',
    author: 'Henry David Thoreau',
    formatId: FakeFormatSupport.id,
    addedAt: DateTime(2026),
  );

  Future<void> pumpReader(
    WidgetTester tester,
    FakeReaderAdapter adapter,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          formatRegistryProvider.overrideWithValue(
            FormatRegistry([FakeFormatSupport(adapter)]),
          ),
        ],
        child: MaterialApp(home: ReaderScreen(book: book)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Offset pointInThird(WidgetTester tester, int thirdIndex) {
    final pageArea = tester.getRect(find.byKey(FakeReaderAdapter.pageKey));
    return Offset(
      pageArea.left + pageArea.width * (thirdIndex * 2 + 1) / 6,
      pageArea.center.dy,
    );
  }

  testWidgets('turns pages with the left and right tap zones', (tester) async {
    final adapter = FakeReaderAdapter();
    await pumpReader(tester, adapter);

    await tester.tapAt(pointInThird(tester, 2));
    await tester.tapAt(pointInThird(tester, 0));

    expect(adapter.calls, ['open', 'next', 'previous']);
  });

  testWidgets('turns pages with swipes', (tester) async {
    final adapter = FakeReaderAdapter();
    await pumpReader(tester, adapter);

    await tester.flingFrom(
      pointInThird(tester, 1),
      const Offset(-300, 0),
      1000,
    );
    await tester.flingFrom(pointInThird(tester, 1), const Offset(300, 0), 1000);

    expect(adapter.calls, ['open', 'next', 'previous']);
  });

  testWidgets('turns pages with the arrow keys', (tester) async {
    final adapter = FakeReaderAdapter();
    await pumpReader(tester, adapter);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);

    expect(adapter.calls, ['open', 'next', 'previous']);
  });

  testWidgets(
    'shows the menu from the middle and jumps to a chapter from the contents',
    (tester) async {
      final adapter = FakeReaderAdapter(
        tableOfContents: const [
          TableOfContentsEntry(title: 'Economy', chapterIndex: 1),
          TableOfContentsEntry(title: 'Solitude', chapterIndex: 4),
        ],
      );
      await pumpReader(tester, adapter);
      expect(find.text('Walden'), findsNothing);

      await tester.tapAt(pointInThird(tester, 1));
      await tester.pumpAndSettle();
      expect(find.text('Walden'), findsOneWidget);

      await tester.tap(find.byTooltip(ReaderScreen.contentsTooltip));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Solitude'));
      await tester.pumpAndSettle();

      expect(adapter.calls.last, 'chapter 4');
      expect(find.text('Solitude'), findsNothing);
    },
  );

  testWidgets('hides the contents button when a book has none', (tester) async {
    await pumpReader(tester, FakeReaderAdapter());

    await tester.tapAt(pointInThird(tester, 1));
    await tester.pumpAndSettle();

    expect(find.byTooltip(ReaderScreen.contentsTooltip), findsNothing);
  });

  testWidgets('explains when a book cannot be opened', (tester) async {
    await pumpReader(
      tester,
      FakeReaderAdapter(openFailure: const FormatException('broken')),
    );

    expect(find.text(ReaderScreen.openFailedMessage), findsOneWidget);
    expect(find.text('Walden'), findsOneWidget);
  });
}
