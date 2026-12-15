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
