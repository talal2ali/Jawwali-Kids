// Browser stand-in. Pinning is simulated, recording is faked (the "recording"
// plays back as synthesised speech), tones use Web Audio, speech uses the
// browser's speechSynthesis if it has an Arabic voice.
import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

import 'device.dart';

Device create() => _WebDevice();

class _WebDevice implements Device {
  bool _pinned = false;
  web.AudioContext? _ctx;
  Completer<void>? _playing;

  @override
  bool get isReal => false;

  @override
  Future<String> manufacturer() async => 'browser';

  @override
  Future<void> startPin() async {
    _pinned = true;
    debugPrint('[stub] startLockTask()');
  }

  @override
  Future<void> stopPin() async {
    _pinned = false;
    debugPrint('[stub] stopLockTask()');
  }

  @override
  Future<PinState> pinState() async => _pinned ? PinState.pinned : PinState.none;
  @override
  Future<void> openSecuritySettings() async => debugPrint('[stub] open Settings');
  @override
  Future<void> keepScreenOn(bool on) async {}

  @override
  Future<bool> ensureMicPermission() async => true;
  @override
  Future<String> startRecording(String name) async => 'stub://$name';
  @override
  Future<void> stopRecording() async {}

  @override
  Future<void> play(String path) async {
    // No real recording in the browser: say something in its place.
    _playing = Completer<void>();
    _say('مرحبا يا حبيبي، أنا أحبك كثيرا', onEnd: () {
      if (!(_playing?.isCompleted ?? true)) _playing!.complete();
    });
    // Fallback in case the browser has no voice and never fires onend.
    Timer(const Duration(seconds: 4), () {
      if (!(_playing?.isCompleted ?? true)) _playing!.complete();
    });
    return _playing!.future;
  }

  @override
  Future<void> stopPlayback() async {
    web.window.speechSynthesis.cancel();
    if (!(_playing?.isCompleted ?? true)) _playing!.complete();
  }

  @override
  Future<void> deleteFile(String path) async {}

  @override
  Future<void> speak(String text) async => _say(text);

  void _say(String text, {void Function()? onEnd}) {
    final synth = web.window.speechSynthesis;
    synth.cancel();
    final u = web.SpeechSynthesisUtterance(text)
      ..lang = 'ar-SA'
      ..rate = 0.9;
    final voices = synth.getVoices().toDart;
    for (final v in voices) {
      if (v.lang.startsWith('ar')) {
        u.voice = v;
        break;
      }
    }
    if (onEnd != null) u.onend = ((web.Event _) => onEnd()).toJS;
    synth.speak(u);
  }

  @override
  Future<void> tone(double hz, int ms) async {
    final ctx = _ctx ??= web.AudioContext();
    final osc = ctx.createOscillator();
    final gain = ctx.createGain();
    osc.type = 'sine';
    osc.frequency.value = hz;
    final t = ctx.currentTime;
    gain.gain.setValueAtTime(0.0001, t);
    gain.gain.exponentialRampToValueAtTime(0.3, t + 0.01);
    gain.gain.exponentialRampToValueAtTime(0.0001, t + ms / 1000);
    osc.connect(gain);
    gain.connect(ctx.destination);
    osc.start(t);
    osc.stop(t + ms / 1000 + 0.05);
  }
}
