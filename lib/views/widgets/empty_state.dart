import 'package:material_ui/material_ui.dart';

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.hint,
  });

  static const _iconSize = 64.0;
  static const _spacing = 12.0;
  static const _padding = EdgeInsets.all(32);

  final IconData icon;
  final String message;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: _padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: _spacing,
          children: [
            Icon(icon, size: _iconSize, color: theme.colorScheme.outline),
            Text(message, style: theme.textTheme.titleMedium),
            if (hint case final hint?)
              Text(
                hint,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}
