// Everything that touches the real device goes through this one interface.
// Android: a small Kotlin method channel (android/.../MainActivity.kt).
// Browser: a stub so the UI can be iterated with `flutter run -d chrome`.
import 'device_stub.dart'
    if (dart.library.js_interop) 'device_web.dart'
    if (dart.library.io) 'device_android.dart'
    as impl;

/// Lock-task state as reported by ActivityManager.getLockTaskModeState().
enum PinState { none, locked, pinned }

abstract class Device {
  static final Device instance = impl.create();

  /// True only on a real Android device. The browser build fakes everything.
  bool get isReal;

  /// 'samsung', 'google', ... used to pick which onboarding pictures to show.
  Future<String> manufacturer();

  // ---- screen pinning ----
  Future<void> startPin();
  Future<void> stopPin();
  Future<PinState> pinState();
  Future<void> openSecuritySettings();
  Future<void> keepScreenOn(bool on);

  // ---- recording / playback of the parent's voice ----
  Future<bool> ensureMicPermission();

  /// Starts recording into a new file and returns its path. Hard-capped at 10 s.
  Future<String> startRecording(String name);
  Future<void> stopRecording();

  /// Completes when playback finishes or [stopPlayback] is called.
  Future<void> play(String path);
  Future<void> stopPlayback();
  Future<void> deleteFile(String path);

  // ---- instant feedback ----
  /// Arabic text-to-speech. Fire and forget.
  Future<void> speak(String text);

  /// A short sine tone, used so every tap makes a sound immediately,
  /// before any speech engine has had time to answer. [toHz] slides the pitch
  /// (honks, meows, pops); [noise] plays a burst of noise instead (drums).
  Future<void> tone(double hz, int ms, {double? toHz, bool noise = false});

  // ---- do not disturb (so a real call can't break into the session) ----
  Future<bool> dndOn();
  Future<void> openDndSettings();
}
