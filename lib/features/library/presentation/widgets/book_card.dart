import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/features/library/presentation/widgets/book_cover.dart';

class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    required this.onOpen,
    required this.onToggleFavourite,
    required this.onRemove,
    this.onSetAside,
  });

  static const removeLabel = 'Remove';
  static const cancelLabel = 'Cancel';
  static const addFavouriteLabel = 'Add to favourites';
  static const removeFavouriteLabel = 'Remove from favourites';
  static const setAsideLabel = 'Set aside';
  static const removeExplanation =
      'The book and its reading position will be deleted.';
  static const finishedLabel = 'Finished';
  static const setAsideStatus = 'Set aside';

  static String readLabel(double readFraction) =>
      'Read ${_readPercent(readFraction)}%';

  static String? statusOf(Book book) {
    if (book.isFinished) {
      return finishedLabel;
    }
    final readPercent = _readPercent(book.readFraction);
    final readStatus = readPercent > 0 ? readLabel(book.readFraction) : null;
    if (book.isSetAside) {
      return readStatus == null
          ? setAsideStatus
          : '$setAsideStatus · $readStatus';
    }
    return readStatus;
  }

  static int _readPercent(double readFraction) =>
      (readFraction * _percent).floor();

  static const _percent = 100;
  static const _cornerRadius = BorderRadius.all(Radius.circular(8));
  static const _coverToProgressSpacing = 8.0;
  static const _progressToTitleSpacing = 6.0;
  static const _favouriteBadgePadding = EdgeInsets.all(4);
  static const _favouriteIconSize = 18.0;
  static const _favouriteBadgeRadius = 14.0;
  static const _titleMaximumLines = 2;
  static const _authorMaximumLines = 1;

  final Book book;
  final VoidCallback onOpen;
  final VoidCallback onToggleFavourite;
  final VoidCallback onRemove;
  final VoidCallback? onSetAside;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = statusOf(book);
    return InkWell(
      onTap: onOpen,
      onLongPress: () => _showActions(context),
      borderRadius: _cornerRadius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: _cornerRadius,
                  child: BookCover(coverPath: book.coverPath),
                ),
                if (book.isFavourite)
                  Align(
                    alignment: Alignment.topRight,
                    child: Padding(
                      padding: _favouriteBadgePadding,
                      child: CircleAvatar(
                        radius: _favouriteBadgeRadius,
                        backgroundColor: theme.colorScheme.surface,
                        child: Icon(
                          Icons.favorite,
                          size: _favouriteIconSize,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
              ],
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
          if (status != null)
            Text(
              status,
              maxLines: _authorMaximumLines,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall,
            ),
        ],
      ),
    );
  }

  Future<void> _showActions(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      void closeThen(VoidCallback action) {
        Navigator.pop(sheetContext);
        action();
      }

      final setAside = onSetAside;
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(
                book.isFavourite ? Icons.favorite : Icons.favorite_border,
              ),
              title: Text(
                book.isFavourite ? removeFavouriteLabel : addFavouriteLabel,
              ),
              onTap: () => closeThen(onToggleFavourite),
            ),
            if (setAside != null)
              ListTile(
                leading: const Icon(Icons.bookmark_remove_outlined),
                title: const Text(setAsideLabel),
                onTap: () => closeThen(setAside),
              ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text(removeLabel),
              onTap: () => closeThen(() => _confirmRemove(context)),
            ),
          ],
        ),
      );
    },
  );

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
    if (shouldRemove ?? false) {
      onRemove();
    }
  }
}
