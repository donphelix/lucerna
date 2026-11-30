enum ReaderLayout {
  paged(label: 'Pages'),
  scrolled(label: 'Scroll');

  const ReaderLayout({required this.label});

  final String label;
}
