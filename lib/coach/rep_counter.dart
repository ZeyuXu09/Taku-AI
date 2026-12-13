/// Counts reps from a 0–100 contraction signal with hysteresis.
class RepCounter {
  RepCounter({this.enterTop = 80.0, this.enterBottom = 20.0})
      : assert(enterTop > enterBottom);

  final double enterTop;
  final double enterBottom;

  int reps = 0;
  bool _atTop = false;

  /// Returns true on the frame a rep completes.
  bool update(double signal) {
    if (signal >= enterTop) {
      _atTop = true;
      return false;
    }
    if (signal <= enterBottom && _atTop) {
      _atTop = false;
      reps++;
      return true;
    }
    return false;
  }

  void reset() {
    reps = 0;
    _atTop = false;
  }
}

/// Counts a rep when the joint angle bends by [travel] degrees and
/// straightens again. The absolute start and end angles do not matter,
/// so a shorter movement still counts.
class RangeRepCounter {
  RangeRepCounter({this.travel = 16});

  final double travel;

  int reps = 0;
  bool _descended = false;
  double? _peak;
  double? _trough;
  double? _smoothed;

  bool get isDown => _descended;

  /// [signal] is the joint angle in degrees. Larger means straighter.
  bool update(double signal) {
    final value = _smoothSignal(signal);
    _peak ??= value;
    _trough ??= value;

    if (!_descended) {
      if (value > _peak!) _peak = value;
      if (_peak! - value >= travel) {
        _descended = true;
        _trough = value;
      }
      return false;
    }

    if (value < _trough!) _trough = value;
    if (value - _trough! >= travel) {
      reps++;
      _descended = false;
      _peak = value;
      _trough = value;
      return true;
    }
    return false;
  }

  double _smoothSignal(double signal) {
    final previous = _smoothed;
    if (previous == null) {
      _smoothed = signal;
      return signal;
    }
    final next = previous + (signal - previous) * 0.7;
    _smoothed = next;
    return next;
  }

  void reset() {
    reps = 0;
    _descended = false;
    _peak = null;
    _trough = null;
    _smoothed = null;
  }
}
