class ScrollCollapseTracker {
  ScrollCollapseTracker({this.topZone = 24, this.hysteresis = 10});
  final double topZone, hysteresis;
  bool _collapsed = false;
  double _anchor = 0;
  bool get collapsed => _collapsed;
  bool? update(double pixels) {
    if (!pixels.isFinite) return null;
    if (pixels <= topZone) {
      _anchor = pixels;
      if (!_collapsed) return null;
      _collapsed = false;
      return false;
    }
    final delta = pixels - _anchor;
    if (delta.abs() < hysteresis) return null;
    _anchor = pixels;
    final next = delta > 0;
    if (next == _collapsed) return null;
    _collapsed = next;
    return next;
  }

  void reset() {
    _anchor = 0;
    _collapsed = false;
  }
}
