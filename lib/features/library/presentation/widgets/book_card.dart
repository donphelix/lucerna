import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/features/library/presentation/widgets/book_actions_sheet.dart';
import 'package:lucerna/features/library/presentation/widgets/book_cover.dart';

class BookCard extends StatelessWidget {
  const BookCard({
    super.key,
    required this.book,
    required this.onOpen,
    required this.onShowActions,
  });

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
  static const _menuButtonSize = 32.0;
  static const _menuIconSize = 20.0;
  static const _titleMaximumLines = 2;
  static const _authorMaximumLines = 1;

  final Book book;
  final VoidCallback onOpen;
  final VoidCallback onShowActions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = statusOf(book);
    return InkWell(
      onTap: onOpen,
      onLongPress: onShowActions,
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
                  child: BookCover(book: book),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  book.title,
                  maxLines: _titleMaximumLines,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.more_vert),
                tooltip: BookActionsSheet.menuTooltip,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: _menuButtonSize,
                  minHeight: _menuButtonSize,
                ),
                iconSize: _menuIconSize,
                onPressed: onShowActions,
              ),
            ],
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
}
