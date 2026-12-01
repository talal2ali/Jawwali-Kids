import 'package:flutter/services.dart';

import 'device.dart';

Device create() => _AndroidDevice();

class _AndroidDevice implements Device {
  static const _ch = MethodChannel('jawwali/device');

  @override
  bool get isReal => true;

  @override
  Future<String> manufacturer() async => (await _ch.invokeMethod<String>('manufacturer') ?? '').toLowerCase();

  @override
  Future<void> startPin() => _ch.invokeMethod('startPin');
  @override
  Future<void> stopPin() => _ch.invokeMethod('stopPin');
  @override
  Future<PinState> pinState() async {
    final s = await _ch.invokeMethod<int>('pinState') ?? 0;
    return switch (s) {
      1 => PinState.locked,
      2 => PinState.pinned,
      _ => PinState.none,
    };
  }

  @override
  Future<void> openSecuritySettings() => _ch.invokeMethod('openSecuritySettings');
  @override
  Future<void> keepScreenOn(bool on) => _ch.invokeMethod('keepScreenOn', on);

  @override
  Future<bool> ensureMicPermission() async => await _ch.invokeMethod<bool>('ensureMicPermission') ?? false;
  @override
  Future<String> startRecording(String name) async => (await _ch.invokeMethod<String>('startRecording', name))!;
  @override
  Future<void> stopRecording() => _ch.invokeMethod('stopRecording');
  @override
  Future<void> play(String path) => _ch.invokeMethod('play', path);
  @override
  Future<void> stopPlayback() => _ch.invokeMethod('stopPlayback');
  @override
  Future<void> deleteFile(String path) => _ch.invokeMethod('deleteFile', path);

  @override
  Future<void> speak(String text) => _ch.invokeMethod('speak', text);
  @override
  Future<void> tone(double hz, int ms, {double? toHz, bool noise = false}) =>
      _ch.invokeMethod('tone', {'hz': hz, 'ms': ms, 'toHz': toHz ?? hz, 'noise': noise});

  @override
  Future<bool> dndOn() async => await _ch.invokeMethod<bool>('dndOn') ?? false;
  @override
  Future<void> openDndSettings() => _ch.invokeMethod('openDndSettings');
}
