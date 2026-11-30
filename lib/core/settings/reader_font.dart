enum ReaderFont {
  serif(label: 'Serif', cssFontFamily: 'serif'),
  sans(label: 'Sans', cssFontFamily: 'sans-serif'),
  original(label: 'Original', cssFontFamily: null);

  const ReaderFont({required this.label, required this.cssFontFamily});

  final String label;
  final String? cssFontFamily;
}
