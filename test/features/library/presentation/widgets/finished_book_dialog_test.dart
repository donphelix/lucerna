import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/books/models/book.dart';
import 'package:lucerna/features/library/domain/models/finished_book_summary.dart';
import 'package:lucerna/features/library/presentation/widgets/finished_book_dialog.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final summary = FinishedBookSummary(
    book: Book(
      id: 'time-machine',
      title: 'The Time Machine',
      author: 'H. G. Wells',
      formatId: 'epub',
      addedAt: DateTime(2026, 11, 20),
    ),
    readingMinutes: 260,
    daysTaken: 6,
    finishedOn: DateTime(2026, 12, 4),
  );

  testWidgets('shows the time spent, the days taken and the date', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: FinishedBookDialog(summary: summary)),
    );

    expect(find.text(FinishedBookDialog.title), findsOneWidget);
    expect(
      find.text('You finished "The Time Machine". Well done!'),
      findsOneWidget,
    );
    expect(find.text('4 h 20 min of reading'), findsOneWidget);
    expect(find.text('Read over 6 days'), findsOneWidget);
    expect(find.text('Finished on 4 Dec 2026'), findsOneWidget);
  });

  testWidgets('shows only the date for a book not read in Lucerna', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FinishedBookDialog(
          summary: FinishedBookSummary(
            book: summary.book,
            readingMinutes: 0,
            daysTaken: 12,
            finishedOn: DateTime(2026, 12, 4),
          ),
        ),
      ),
    );

    expect(find.textContaining('of reading'), findsNothing);
    expect(find.textContaining('Read over'), findsNothing);
    expect(find.text('Finished on 4 Dec 2026'), findsOneWidget);
  });
}
