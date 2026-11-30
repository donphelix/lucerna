import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/books/book.dart';

class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    required this.onOpen,
    required this.onRemove,
  });

  static const removeLabel = 'Remove';
  static const cancelLabel = 'Cancel';
  static const removeExplanation =
      'The book and its reading position will be deleted.';
  static const finishedLabel = 'Finished';

  static String readLabel(double readFraction) =>
      'Read ${_readPercent(readFraction)}%';

  static int _readPercent(double readFraction) =>
      (readFraction * _percent).floor();

  static const _percent = 100;

  static const _cornerRadius = BorderRadius.all(Radius.circular(8));
  static const _coverToProgressSpacing = 8.0;
  static const _progressToTitleSpacing = 6.0;
  static const _placeholderIconSize = 40.0;
  static const _titleMaximumLines = 2;
  static const _authorMaximumLines = 1;

  final Book book;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onOpen,
      onLongPress: () => _confirmRemove(context),
      borderRadius: _cornerRadius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: _cornerRadius,
              child: _BookCover(
                coverPath: book.coverPath,
                placeholderIconSize: _placeholderIconSize,
              ),
            ),
          ),
          const SizedBox(height: _coverToProgressSpacing),
          LinearProgressIndicator(value: book.readingProgress),
          const SizedBox(height: _progressToTitleSpacing),
          Text(
            book.title,
            maxLines: _titleMaximumLines,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
          Text(
            book.author,
            maxLines: _authorMaximumLines,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
          if (book.isFinished || _readPercent(book.readFraction) > 0)
            Text(
              book.isFinished ? finishedLabel : readLabel(book.readFraction),
              maxLines: _authorMaximumLines,
              style: theme.textTheme.labelSmall,
            ),
        ],
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context) async {
    final shouldRemove = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove "${book.title}"?'),
        content: const Text(removeExplanation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(cancelLabel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(removeLabel),
          ),
        ],
      ),
    );
    if (shouldRemove ?? false) onRemove();
  }
}

class _BookCover extends StatelessWidget {
  const _BookCover({
    required this.coverPath,
    required this.placeholderIconSize,
  });

  final String? coverPath;
  final double placeholderIconSize;

  @override
  Widget build(BuildContext context) {
    final coverPath = this.coverPath;
    if (coverPath == null) return _placeholder(context);
    return Image.file(
      File(coverPath),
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
