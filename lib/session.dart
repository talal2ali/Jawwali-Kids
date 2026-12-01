import 'dart:async';

import 'package:flutter/material.dart';

import 'child/goodbye.dart';
import 'platform/device.dart';
import 'store.dart';

final navigatorKey = GlobalKey<NavigatorState>();

/// One child session: starts pinning (if set up), counts down, and ends itself.
/// The phone ends the session, not the parent; but the phone stays pinned
/// until the parent's PIN, so the end of play never leaves an open phone.
class Session extends ChangeNotifier {
  Session._();
  static final Session I = Session._();

  DateTime? _endsAt;
  Duration _total = Duration.zero;
  Timer? _tick;
  bool _sawPinned = false;
  bool _warned = false;
  Timer? _waitForUnpin;

  /// The session is over but the phone stays pinned until a parent enters
  /// the device PIN. Unpinning here would hand a toddler an open phone.
  bool get holdingPin => _waitForUnpin != null;
  bool get active => _endsAt != null;
  bool get pinned => _sawPinned;

  Duration get remaining {
    if (_endsAt == null) return Duration.zero;
    final r = _endsAt!.difference(DateTime.now());
    return r.isNegative ? Duration.zero : r;
  }

  /// 1.0 at the start, 0.0 when time is up.
  double get fractionLeft => _total.inMilliseconds == 0 ? 0 : remaining.inMilliseconds / _total.inMilliseconds;

  Future<void> start() async {
    _total = Duration(minutes: Store.I.minutes);
    _endsAt = DateTime.now().add(_total);
    _sawPinned = false;
    _warned = false;
    Device.instance.keepScreenOn(true);
    if (Store.I.pinningReady == true || !Device.instance.isReal) {
      // Android: raises the system "Pin app?" dialog; the parent confirms it.
      // Browser: goes full screen. Must run before any await (user gesture).
      await Device.instance.startPin();
    }
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    notifyListeners();
  }

  Future<void> _onTick() async {
    if (!active) return;
    if (remaining == Duration.zero) {
      end(timeUp: true);
      return;
    }
    if (!_warned && remaining.inSeconds <= 60) {
      // A minute's warning, so the goodbye is never an ambush.
      _warned = true;
      Device.instance.speak('بَقِيَتْ دَقيقَةٌ واحِدَة');
    }
    final state = await Device.instance.pinState();
    if (state != PinState.none) {
      _sawPinned = true;
    } else if (_sawPinned) {
      // The parent unpinned with the system gesture + their PIN: hand back.
      end(timeUp: false);
      return;
    }
    notifyListeners();
  }

  /// [timeUp]: the timer ran out, show the child the goodbye screen.
  /// Otherwise the parent ended it, go straight back to the parent screen.
  Future<void> end({required bool timeUp}) async {
    if (!active) return;
    _tick?.cancel();
    _endsAt = null;
    Device.instance.stopPlayback();
    Device.instance.keepScreenOn(false);
    final nav = navigatorKey.currentState!;
    if (timeUp && _sawPinned) {
      // Stay pinned on the goodbye screen; return to the parent screen only
      // once the parent has unpinned with the device PIN.
      _waitForUnpin = Timer.periodic(const Duration(seconds: 1), (t) async {
        if (await Device.instance.pinState() == PinState.none) {
          t.cancel();
          _waitForUnpin = null;
          _sawPinned = false;
          nav.popUntil((r) => r.isFirst);
        }
      });
    } else {
      await Device.instance.stopPin();
      _sawPinned = false;
    }
    notifyListeners();
    if (timeUp) {
      nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const GoodbyeScreen()), (r) => r.isFirst);
    } else {
      nav.popUntil((r) => r.isFirst);
    }
  }
}
