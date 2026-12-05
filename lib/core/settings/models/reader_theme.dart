enum ReaderTheme {
  day(
    label: 'Day',
    backgroundColorValue: 0xFFFBF9F4,
    textColorValue: 0xFF222222,
  ),
  evening(
    label: 'Evening',
    backgroundColorValue: 0xFFF1E4C8,
    textColorValue: 0xFF4A3A28,
  ),
  night(
    label: 'Night',
    backgroundColorValue: 0xFF1B1A18,
    textColorValue: 0xFFC8C0B0,
  ),
  midnight(
    label: 'Midnight',
    backgroundColorValue: 0xFF000000,
    textColorValue: 0xFF9C9488,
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
