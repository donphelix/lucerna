import 'package:flutter_test/flutter_test.dart';
import 'package:lucerna/features/reader/presentation/controllers/wheel_page_turner.dart';

void main() {
  final start = DateTime(2026, 12, 23, 15);
  late WheelPageTurner pageTurner;

  setUp(() => pageTurner = WheelPageTurner());

  List<WheelPageTurn> turnsFor(Map<int, double> distanceAtMilliseconds) => [
    for (final MapEntry(key: milliseconds, value: distance)
        in distanceAtMilliseconds.entries)
      if (pageTurner.turnFor(
            distance,
            start.add(Duration(milliseconds: milliseconds)),
          )
          case final turn when turn != WheelPageTurn.none)
        turn,
  ];

  test('turns forwards and backwards with the scroll direction', () {
    expect(turnsFor({0: 40, 500: -40}), [
      WheelPageTurn.next,
      WheelPageTurn.previous,
    ]);
  });

  test('turns one page for a swipe and the coasting after it', () {
    final coastingSwipe = {
      for (int step = 0; step < 60; step++) step * 16: 60.0 - step,
    };

    expect(turnsFor(coastingSwipe), [WheelPageTurn.next]);
  });

  test('turns again for a new push while still coasting', () {
    expect(turnsFor({0: 40, 100: 20, 200: 10, 300: 5, 400: 40}), [
      WheelPageTurn.next,
      WheelPageTurn.next,
    ]);
  });

  test('ignores a slight touch', () {
    expect(turnsFor({0: 2, 16: 3, 500: 4}), isEmpty);
  });
}
