// Browser version (GitHub Pages). There is no screen pinning in a browser, so
// "pinning" becomes full screen. Recording is real (MediaRecorder); each clip is
// kept in this browser's localStorage as a data URL, so it never leaves the
// device. Tones use Web Audio; speech uses speechSynthesis if it has Arabic.
import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'device.dart';

Device create() => _WebDevice();

class _WebDevice implements Device {
  web.AudioContext? _ctx;
  web.MediaStream? _mic;
  web.MediaRecorder? _rec;
  final _chunks = <web.Blob>[];
  String? _recKey;
  web.HTMLAudioElement? _audio;
  Completer<void>? _playing;
  JSObject? _wakeLock;

  @override
  bool get isReal => false;

  @override
  Future<String> manufacturer() async => 'browser';

  // ---- "pinning": full screen is the closest a web page can get ----
  @override
  Future<void> startPin() async {
    // Don't await: some browsers never settle this promise, and the session
    // must start regardless. iPhone Safari has no full screen at all.
    try {
      web.document.documentElement!.requestFullscreen().toDart.ignore();
    } catch (_) {}
  }

  @override
  Future<void> stopPin() async {
    try {
      if (web.document.fullscreenElement != null) await web.document.exitFullscreen().toDart;
    } catch (_) {}
  }

  /// Always "none": leaving full screen must not end the child's session.
  @override
  Future<PinState> pinState() async => PinState.none;
  @override
  Future<void> openSecuritySettings() async {}

  @override
  Future<void> keepScreenOn(bool on) async {
    try {
      if (on) {
        _wakeLock = await web.window.navigator.wakeLock.request('screen').toDart;
      } else {
        await (_wakeLock as web.WakeLockSentinel?)?.release().toDart;
        _wakeLock = null;
      }
    } catch (_) {}
  }

  // ---- recording ----
  @override
  Future<bool> ensureMicPermission() async {
    try {
      _mic = await web.window.navigator.mediaDevices.getUserMedia(web.MediaStreamConstraints(audio: true.toJS)).toDart;
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> startRecording(String name) async {
    _chunks.clear();
    _recKey = 'voice.$name';
    final rec = web.MediaRecorder(_mic!);
    rec.ondataavailable = ((web.BlobEvent e) => _chunks.add(e.data)).toJS;
    rec.start();
    _rec = rec;
    return _recKey!;
  }

  @override
  Future<void> stopRecording() async {
    final rec = _rec;
    if (rec == null) return;
    _rec = null;
    final stopped = Completer<void>();
    rec.onstop = ((web.Event _) => stopped.complete()).toJS;
    rec.stop();
    await stopped.future;
    for (final t in _mic!.getTracks().toDart) {
      t.stop(); // turn the microphone indicator off
    }
    final blob = web.Blob(_chunks.toJS, web.BlobPropertyBag(type: rec.mimeType));
    final reader = web.FileReader();
    final read = Completer<void>();
    reader.onloadend = ((web.Event _) => read.complete()).toJS;
    reader.readAsDataURL(blob);
    await read.future;
    web.window.localStorage.setItem(_recKey!, (reader.result as JSString).toDart);
  }

  @override
  Future<void> play(String path) async {
    await stopPlayback();
    final done = _playing = Completer<void>();
    final data = web.window.localStorage.getItem(path);
    if (data == null) {
      // Nothing recorded under this key: say something instead of silence.
      _say('مرحبا يا حبيبي، أنا أحبك كثيرا', onEnd: () => _finish(done));
      Timer(const Duration(seconds: 4), () => _finish(done));
      return done.future;
    }
    final a = _audio = web.HTMLAudioElement()..src = data;
    a.onended = ((web.Event _) => _finish(done)).toJS;
    a.onerror = ((web.Event _) => _finish(done)).toJS;
    try {
      await a.play().toDart;
    } catch (_) {
      _finish(done);
    }
    return done.future;
  }

  void _finish(Completer<void> c) {
    if (!c.isCompleted) c.complete();
  }

  @override
  Future<void> stopPlayback() async {
    web.window.speechSynthesis.cancel();
    _audio?.pause();
    _audio = null;
    if (_playing != null) _finish(_playing!);
  }

  @override
  Future<void> deleteFile(String path) async => web.window.localStorage.removeItem(path);

  // ---- instant feedback ----
  @override
  Future<void> speak(String text) async => _say(text);

  void _say(String text, {void Function()? onEnd}) {
    final synth = web.window.speechSynthesis;
    synth.cancel();
    final u = web.SpeechSynthesisUtterance(text)
      ..lang = 'ar-SA'
      ..rate = 0.9;
    for (final v in synth.getVoices().toDart) {
      if (v.lang.startsWith('ar')) {
        u.voice = v;
        break;
      }
    }
    if (onEnd != null) u.onend = ((web.Event _) => onEnd()).toJS;
    synth.speak(u);
  }

  @override
  Future<bool> dndOn() async => false;
  @override
  Future<void> openDndSettings() async {}

  @override
  Future<void> tone(double hz, int ms, {double? toHz, bool noise = false}) async {
    final ctx = _ctx ??= web.AudioContext();
    final t = ctx.currentTime;
    final end = t + ms / 1000;
    final gain = ctx.createGain();
    gain.gain.setValueAtTime(0.0001, t);
    gain.gain.exponentialRampToValueAtTime(0.3, t + 0.01);
    gain.gain.exponentialRampToValueAtTime(0.0001, end);
    gain.connect(ctx.destination);
    if (noise) {
      final n = (ctx.sampleRate * ms / 1000).ceil();
      final buf = ctx.createBuffer(1, n, ctx.sampleRate);
      final data = buf.getChannelData(0).toDart;
      var seed = 12345;
      for (var i = 0; i < n; i++) {
        seed = (seed * 1103515245 + 12345) & 0x7fffffff;
        data[i] = seed / 0x3fffffff - 1;
      }
      buf.copyToChannel(data.toJS, 0);
      final src = ctx.createBufferSource()..buffer = buf;
      src.connect(gain);
      src.start(t);
      return;
    }
    final osc = ctx.createOscillator();
    osc.type = 'sine';
    osc.frequency.setValueAtTime(hz, t);
    if (toHz != null && toHz != hz) osc.frequency.exponentialRampToValueAtTime(toHz, end);
    osc.connect(gain);
    osc.start(t);
    osc.stop(end + 0.05);
  }
}
