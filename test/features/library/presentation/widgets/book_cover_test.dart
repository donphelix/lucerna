import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/widgets/stored_book_image.dart';
import 'package:lucerna/features/library/presentation/widgets/book_cover.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../support/in_memory_book_content_store.dart';

void main() {
  const coverPath = 'content/cover.png';
  final Uint8List onePixelPng = Uint8List.fromList([
    0x89,
    0x50,
    0x4E,
    0x47,
    0x0D,
    0x0A,
    0x1A,
    0x0A,
    0x00,
    0x00,
    0x00,
    0x0D,
    0x49,
    0x48,
    0x44,
    0x52,
    0x00,
    0x00,
    0x00,
    0x01,
    0x00,
    0x00,
    0x00,
    0x01,
    0x08,
    0x06,
    0x00,
    0x00,
    0x00,
    0x1F,
    0x15,
    0xC4,
    0x89,
    0x00,
    0x00,
    0x00,
    0x0D,
    0x49,
    0x44,
    0x41,
    0x54,
    0x78,
    0x9C,
    0x63,
    0xF8,
    0xCF,
    0xC0,
    0xF0,
    0x1F,
    0x00,
    0x05,
    0x00,
    0x01,
    0xFF,
    0x89,
    0x99,
    0x3D,
    0x1D,
    0x00,
    0x00,
    0x00,
    0x00,
    0x49,
    0x45,
    0x4E,
    0x44,
    0xAE,
    0x42,
    0x60,
    0x82,
  ]);
  late InMemoryBookContentStore store;

  setUp(() => store = InMemoryBookContentStore());

  Book walden({String? coverPath}) => Book(
    id: 'walden',
    title: 'Walden',
    author: 'Henry David Thoreau',
    formatId: 'epub',
    addedAt: DateTime(2026, 12, 8),
    coverPath: coverPath,
  );

  Future<void> showCover(WidgetTester tester, Book book) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [bookContentStoreProvider.overrideWithValue(store)],
        child: MaterialApp(
          home: SizedBox(width: 120, height: 180, child: BookCover(book: book)),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
  }

  testWidgets('shows a placeholder for a book without a cover', (tester) async {
    await showCover(tester, walden());

    expect(find.byIcon(Icons.menu_book), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('loads the cover from the book content store', (tester) async {
    await store.write('walden', coverPath, onePixelPng);

    await showCover(tester, walden(coverPath: coverPath));

    final Image image = tester.widget(find.byType(Image));
    expect(
      image.image,
      StoredBookImage(store, bookId: 'walden', filePath: coverPath),
    );
    expect(find.byIcon(Icons.menu_book), findsNothing);
  });

  testWidgets('shows the placeholder when the cover file is missing', (
    tester,
  ) async {
    await showCover(tester, walden(coverPath: coverPath));

    expect(find.byIcon(Icons.menu_book), findsOneWidget);
  });
}
