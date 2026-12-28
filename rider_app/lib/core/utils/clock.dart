// @req spec-4.6
abstract class AppClock {
  DateTime nowUtc();
}

class SystemClock implements AppClock {
  const SystemClock();

  @override
  DateTime nowUtc() => DateTime.now().toUtc();
}

class FakeClock implements AppClock {
  FakeClock(this._now);

  DateTime _now;

  @override
  DateTime nowUtc() => _now.toUtc();

  void advance(Duration duration) {
    _now = _now.add(duration);
  }

  void setNow(DateTime dt) {
    _now = dt.toUtc();
  }
}
