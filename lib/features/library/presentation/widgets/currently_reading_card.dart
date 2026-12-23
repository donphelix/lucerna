import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/features/library/presentation/widgets/book_actions_sheet.dart';
import 'package:lucerna/features/library/presentation/widgets/book_cover.dart';
import 'package:lucerna/features/reader/domain/models/time_left.dart';
import 'package:lucerna/features/reader/presentation/widgets/time_left_label.dart';

class CurrentlyReadingCard extends StatelessWidget {
  const CurrentlyReadingCard({
    super.key,
    required this.book,
    required this.onContinue,
    required this.onShowActions,
    this.timeLeft,
  });

  static const heading = 'Currently reading';
  static const continueLabel = 'Continue';

  static String progressLabel(Book book) =>
      '${_percentOf(book.readingProgress)}% through · '
      'Read ${_percentOf(book.readFraction)}%';

  static int _percentOf(double fraction) => (fraction * _percent).floor();

  static const _percent = 100;
  static const _margin = EdgeInsets.fromLTRB(0, 8, 0, 16);
  static const _padding = EdgeInsets.all(12);
  static const maximumWidth = 640.0;
  static const _coverWidth = 84.0;
  static const _coverHeight = 126.0;
  static const _coverSpacing = 16.0;
  static const _lineSpacing = 6.0;
  static const _cornerRadius = BorderRadius.all(Radius.circular(8));
  static const _titleMaximumLines = 2;

  final Book book;
  final VoidCallback onContinue;
  final VoidCallback onShowActions;
  final TimeLeft? timeLeft;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maximumWidth),
        child: Card.filled(
          margin: _margin,
          child: InkWell(
            onTap: onContinue,
            onLongPress: onShowActions,
            borderRadius: _cornerRadius,
            child: Padding(
              padding: _padding,
              child: Row(
                children: [
                  SizedBox(
                    width: _coverWidth,
                    height: _coverHeight,
                    child: ClipRRect(
                      borderRadius: _cornerRadius,
                      child: BookCover(book: book),
                    ),
                  ),
                  const SizedBox(width: _coverSpacing),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                heading,
                                style: theme.textTheme.labelMedium,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.more_vert),
                              tooltip: BookActionsSheet.menuTooltip,
                              visualDensity: VisualDensity.compact,
                              onPressed: onShowActions,
                            ),
                          ],
                        ),
                        Text(
                          book.title,
                          maxLines: _titleMaximumLines,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          book.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                        const SizedBox(height: _lineSpacing),
                        LinearProgressIndicator(value: book.readingProgress),
                        const SizedBox(height: _lineSpacing),
                        Text(
                          progressLabel(book),
                          style: theme.textTheme.labelSmall,
                        ),
                        if (timeLeft case final timeLeft?)
                          Text(
                            TimeLeftLabel.of(timeLeft),
                            style: theme.textTheme.labelSmall,
                          ),
                        const SizedBox(height: _lineSpacing),
                        FilledButton.icon(
                          onPressed: onContinue,
                          icon: const Icon(Icons.menu_book),
                          label: const Text(continueLabel),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
