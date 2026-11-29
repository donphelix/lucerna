enum ReaderTheme {
  light(
    label: 'Light',
    backgroundColorValue: 0xFFFFFFFF,
    textColorValue: 0xFF1A1A1A,
  ),
  sepia(
    label: 'Sepia',
    backgroundColorValue: 0xFFF4ECD8,
    textColorValue: 0xFF3B2F2F,
  ),
  dark(
    label: 'Dark',
    backgroundColorValue: 0xFF121212,
    textColorValue: 0xFFDDDDDD,
  );

  const ReaderTheme({
    required this.label,
    required this.backgroundColorValue,
    required this.textColorValue,
  });

  final String label;
  final int backgroundColorValue;
  final int textColorValue;
}
