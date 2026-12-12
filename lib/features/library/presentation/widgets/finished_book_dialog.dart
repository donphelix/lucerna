import 'package:material_ui/material_ui.dart';

import 'package:lucerna/core/formatting/calendar_date_format.dart';
import 'package:lucerna/core/formatting/reading_time_format.dart';
import 'package:lucerna/features/library/domain/models/finished_book_summary.dart';

class FinishedBookDialog extends StatelessWidget {
  const FinishedBookDialog({super.key, required this.summary});

  static const title = 'Book finished';
  static const doneLabel = 'Done';

  static String finishedMessage(FinishedBookSummary summary) =>
      'You finished "${summary.book.title}". Well done!';

  static String readingTimeLabel(FinishedBookSummary summary) =>
      '${ReadingTimeFormat.full(summary.readingMinutes)} of reading';

  static String daysTakenLabel(FinishedBookSummary summary) =>
      summary.daysTaken == 1
      ? 'Read in 1 day'
      : 'Read over ${summary.daysTaken} days';

  static String finishedOnLabel(FinishedBookSummary summary) =>
      'Finished on ${CalendarDateFormat.full(summary.finishedOn)}';

  static Future<void> show(BuildContext context, FinishedBookSummary summary) =>
      showDialog<void>(
        context: context,
        builder: (_) => FinishedBookDialog(summary: summary),
      );

  final FinishedBookSummary summary;

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    icon: const Icon(Icons.emoji_events_outlined),
    title: const Text(title),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(finishedMessage(summary)),
        if (summary.hasReadingTime) ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.schedule),
            title: Text(readingTimeLabel(summary)),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.date_range),
            title: Text(daysTakenLabel(summary)),
          ),
        ],
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.event_available),
          title: Text(finishedOnLabel(summary)),
        ),
      ],
    ),
    actions: [
      FilledButton(
        onPressed: () => Navigator.pop(context),
        child: const Text(doneLabel),
      ),
    ],
  );
}
