import '../platform/device.dart';

/// Synthesised sound effects. Placeholders until recorded clips are bundled;
/// every toy goes through here so swapping in real audio is one file.
abstract final class Sfx {
  static final _d = Device.instance;

  static void pop() => _d.tone(900, 90, toHz: 1800);
  static void boing(int k) => _d.tone(220 + 40.0 * (k % 5), 260, toHz: 520 + 60.0 * (k % 5));
  static void honk() {
    _d.tone(392, 180, toHz: 370);
    Future.delayed(const Duration(milliseconds: 220), () => _d.tone(392, 260, toHz: 360));
  }

  static void vroom() => _d.tone(90, 700, toHz: 240);
  static void meow() => _d.tone(700, 450, toHz: 420);
  static void purr() => _d.tone(55, 300, toHz: 60);
  static void splash() => _d.tone(0, 220, noise: true);
  static void sparkle(int k) => _d.tone(1568 + 200.0 * (k % 4), 120, toHz: 2400);
  static void whoosh(bool up) => _d.tone(up ? 300 : 900, 600, toHz: up ? 900 : 300);

  /// Four drum pads: big drum, small drum, cymbal, bell.
  static void drum(int pad) {
    switch (pad) {
      case 0:
        _d.tone(140, 260, toHz: 50);
        _d.tone(0, 60, noise: true);
      case 1:
        _d.tone(260, 140, toHz: 160);
        _d.tone(0, 110, noise: true);
      case 2:
        _d.tone(0, 500, noise: true);
      default:
        _d.tone(1318, 500);
        _d.tone(1975, 300);
    }
  }
}
