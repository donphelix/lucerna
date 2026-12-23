enum WheelPageTurn { none, next, previous }

class WheelPageTurner {
  static const pauseBetweenGestures = Duration(milliseconds: 150);
  static const shortestTimeBetweenTurns = Duration(milliseconds: 350);
  static const distanceToTurn = 10.0;
  static const _strongerPushFactor = 1.5;
  static const _smallestNewPush = 8.0;

  double _distanceInGesture = 0.0;
  double _lastDistance = 0.0;
  DateTime? _lastScrolledAt;
  DateTime? _lastTurnedAt;
  bool _hasTurnedInGesture = false;

  WheelPageTurn turnFor(double forwardDistance, DateTime scrolledAt) {
    if (_isNewGesture(forwardDistance, scrolledAt)) {
      _distanceInGesture = 0.0;
      _hasTurnedInGesture = false;
    }
    _lastScrolledAt = scrolledAt;
    _lastDistance = forwardDistance;
    _distanceInGesture += forwardDistance;
    if (_hasTurnedInGesture || _distanceInGesture.abs() < distanceToTurn) {
      return WheelPageTurn.none;
    }
    _hasTurnedInGesture = true;
    _lastTurnedAt = scrolledAt;
    return _distanceInGesture > 0 ? WheelPageTurn.next : WheelPageTurn.previous;
  }

  bool _isNewGesture(double forwardDistance, DateTime scrolledAt) {
    final lastScrolledAt = _lastScrolledAt;
    if (lastScrolledAt == null ||
        scrolledAt.difference(lastScrolledAt) >= pauseBetweenGestures) {
      return true;
    }
    return _hasTurnedInGesture &&
        _isLongEnoughAfterTurn(scrolledAt) &&
        _isNewPush(forwardDistance);
  }

  bool _isLongEnoughAfterTurn(DateTime scrolledAt) {
    final lastTurnedAt = _lastTurnedAt;
    return lastTurnedAt == null ||
        scrolledAt.difference(lastTurnedAt) >= shortestTimeBetweenTurns;
  }

  bool _isNewPush(double forwardDistance) {
    if (forwardDistance.abs() < _smallestNewPush) {
      return false;
    }
    final isReversed = forwardDistance.sign != _lastDistance.sign;
    final isStronger =
        forwardDistance.abs() > _lastDistance.abs() * _strongerPushFactor;
    return isReversed || isStronger;
  }
}
