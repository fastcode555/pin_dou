import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Keeps the screen on while beading: hands are busy, the phone must not lock.
abstract class ScreenAwake {
  Future<void> enable();
  Future<void> disable();
}

/// [ScreenAwake] on the platform's wake lock. Failures are only logged: a
/// screen that dims is an annoyance, not a reason to break the page.
class WakelockScreenAwake implements ScreenAwake {
  @override
  Future<void> enable() => _quietly(WakelockPlus.enable);

  @override
  Future<void> disable() => _quietly(WakelockPlus.disable);

  static Future<void> _quietly(Future<void> Function() call) async {
    try {
      await call();
    } catch (e) {
      debugPrint('wake lock: $e');
    }
  }
}

final screenAwakeProvider = Provider<ScreenAwake>((_) => WakelockScreenAwake());

/// Counts the pages that want the screen on. The wake lock is one switch for
/// the whole app, and a bead page that is still closing can overlap the next
/// one opening: the first to leave must not turn it off under the other.
class KeepAwake {
  final ScreenAwake _screen;
  int _holders = 0;

  KeepAwake(this._screen);

  void hold() {
    if (_holders++ == 0) _screen.enable();
  }

  void release() {
    if (_holders == 0) return;
    if (--_holders == 0) _screen.disable();
  }
}

final keepAwakeProvider = Provider<KeepAwake>((ref) => KeepAwake(ref.watch(screenAwakeProvider)));
