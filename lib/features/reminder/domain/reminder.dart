class Reminder {
  const Reminder({
    required this.showAt,
    required this.title,
    required this.message,
    this.bookId,
  });

  final DateTime showAt;
  final String title;
  final String message;
  final String? bookId;
}
