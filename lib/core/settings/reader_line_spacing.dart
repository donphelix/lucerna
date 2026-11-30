enum ReaderLineSpacing {
  compact(label: 'Compact', cssLineHeight: 1.5),
  comfortable(label: 'Comfortable', cssLineHeight: 1.9),
  spacious(label: 'Spacious', cssLineHeight: 2.3);

  const ReaderLineSpacing({required this.label, required this.cssLineHeight});

  final String label;
  final double cssLineHeight;
}
