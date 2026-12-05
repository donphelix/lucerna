import 'dart:io';

import 'package:material_ui/material_ui.dart';

class BookCover extends StatelessWidget {
  const BookCover({
    super.key,
    required this.coverPath,
    this.placeholderIconSize = defaultPlaceholderIconSize,
  });

  static const defaultPlaceholderIconSize = 40.0;

  final String? coverPath;
  final double placeholderIconSize;

  @override
  Widget build(BuildContext context) {
    final coverPath = this.coverPath;
    if (coverPath == null) {
      return _placeholder(context);
    }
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
