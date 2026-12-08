import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/core/core_providers.dart';
import 'package:lucerna/core/widgets/stored_book_image.dart';

class BookCover extends ConsumerWidget {
  const BookCover({
    super.key,
    required this.book,
    this.placeholderIconSize = defaultPlaceholderIconSize,
  });

  static const defaultPlaceholderIconSize = 40.0;

  final Book book;
  final double placeholderIconSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String? coverPath = book.coverPath;
    if (coverPath == null) {
      return _placeholder(context);
    }
    return Image(
      image: StoredBookImage(
        ref.watch(bookContentStoreProvider),
        bookId: book.id,
        filePath: coverPath,
      ),
      fit: BoxFit.cover,
      width: double.infinity,
      errorBuilder: (context, _, _) => _placeholder(context),
    );
  }

  Widget _placeholder(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox.expand(
      child: ColoredBox(
        color: colorScheme.surfaceContainerHighest,
        child: Icon(
          Icons.menu_book,
          size: placeholderIconSize,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
