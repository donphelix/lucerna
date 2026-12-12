import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/books/models/book.dart';

class BookActionsSheet extends StatelessWidget {
  const BookActionsSheet({
    super.key,
    required this.book,
    required this.onToggleFavourite,
    required this.onToggleFinished,
    required this.onRemove,
    this.onSetAside,
  });

  static const menuTooltip = 'Book options';
  static const addFavouriteLabel = 'Add to favourites';
  static const removeFavouriteLabel = 'Remove from favourites';
  static const markFinishedLabel = 'Mark as finished';
  static const markUnfinishedLabel = 'Mark as not finished';
  static const setAsideLabel = 'Set aside';
  static const removeLabel = 'Remove';
  static const cancelLabel = 'Cancel';
  static const removeExplanation =
      'The book and its reading position will be deleted.';

  static String removeTitle(Book book) => 'Remove "${book.title}"?';

  static Future<void> show(
    BuildContext context, {
    required Book book,
    required VoidCallback onToggleFavourite,
    required VoidCallback onToggleFinished,
    required VoidCallback onRemove,
    VoidCallback? onSetAside,
  }) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => BookActionsSheet(
      book: book,
      onToggleFavourite: onToggleFavourite,
      onToggleFinished: onToggleFinished,
      onRemove: () => _confirmRemove(context, book, onRemove),
      onSetAside: onSetAside,
    ),
  );

  final Book book;
  final VoidCallback onToggleFavourite;
  final VoidCallback onToggleFinished;
  final VoidCallback onRemove;
  final VoidCallback? onSetAside;

  @override
  Widget build(BuildContext context) {
    void closeThen(VoidCallback action) {
      Navigator.pop(context);
      action();
    }

    final VoidCallback? setAside = onSetAside;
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
          ListTile(
            leading: Icon(book.isFinished ? Icons.remove_done : Icons.done_all),
            title: Text(
              book.isFinished ? markUnfinishedLabel : markFinishedLabel,
            ),
            onTap: () => closeThen(onToggleFinished),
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
            onTap: () => closeThen(onRemove),
          ),
        ],
      ),
    );
  }

  static Future<void> _confirmRemove(
    BuildContext context,
    Book book,
    VoidCallback onRemove,
  ) async {
    final bool? shouldRemove = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(removeTitle(book)),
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
