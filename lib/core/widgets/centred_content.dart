import 'dart:math';

import 'package:material_ui/material_ui.dart';

class CentredContent extends StatelessWidget {
  const CentredContent({
    super.key,
    required this.maximumWidth,
    required this.padding,
    required this.builder,
  });

  static const _sidesOfContent = 2;

  final double maximumWidth;
  final EdgeInsets padding;
  final Widget Function(BuildContext context, EdgeInsets contentPadding)
  builder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final double spareWidth =
          constraints.maxWidth - padding.horizontal - maximumWidth;
      final double sideSpace = max(0, spareWidth / _sidesOfContent);
      return builder(
        context,
        padding + EdgeInsets.symmetric(horizontal: sideSpace),
      );
    },
  );
}
