import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

import '../logic/store.dart';

/// Watches real frame times. A phone that keeps missing frames gets the simple look by itself;
/// after that, or once the user has chosen in the settings, it stops watching.
class SlowPhoneWatch {
  SlowPhoneWatch(this._store);
  final Store _store;

  /// The first frames compile shaders and load images on every phone.
  static const skipped = 60, window = 120;
  static const _slow = Duration(milliseconds: 20);
  int _seen = 0, _late = 0;

  void start() {
    // Debug builds are always slow and would say nothing about the phone.
    if (!kDebugMode && !_store.simpleDecided) SchedulerBinding.instance.addTimingsCallback(_frames);
  }

  void _frames(List<FrameTiming> frames) {
    for (final f in frames) {
      if (!add(f.buildDuration, f.rasterDuration)) continue;
      SchedulerBinding.instance.removeTimingsCallback(_frames);
      _store.simplify();
      return;
    }
  }

  /// True once a quarter of a full window of frames came too late.
  @visibleForTesting
  bool add(Duration build, Duration raster) {
    if (++_seen <= skipped) return false;
    if (build > _slow || raster > _slow) _late++;
    if ((_seen - skipped) % window != 0) return false;
    final slow = _late * 4 >= window;
    _late = 0;
    return slow;
  }
}
