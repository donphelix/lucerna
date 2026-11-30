import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/core/formatting/reading_time_format.dart';

void main() {
  test('writes reading time in hours and minutes', () {
    expect(ReadingTimeFormat.full(0), '0 min');
    expect(ReadingTimeFormat.full(45), '45 min');
    expect(ReadingTimeFormat.full(60), '1 h');
    expect(ReadingTimeFormat.full(90), '1 h 30 min');
    expect(ReadingTimeFormat.full(180), '3 h');
    expect(ReadingTimeFormat.full(135), '2 h 15 min');
  });

  test('writes short labels for narrow places', () {
    expect(ReadingTimeFormat.compact(0), '0m');
    expect(ReadingTimeFormat.compact(45), '45m');
    expect(ReadingTimeFormat.compact(120), '2h');
    expect(ReadingTimeFormat.compact(125), '2h05');
  });
}
