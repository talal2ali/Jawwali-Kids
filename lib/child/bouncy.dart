import 'package:flutter/material.dart';

import '../platform/device.dart';

/// Squashes the instant a finger lands and springs back on release.
/// [onDown] fires on touch-down (instant feedback); [onTap] on a completed tap.
class Bouncy extends StatefulWidget {
  const Bouncy({super.key, required this.child, this.onDown, this.onTap});
  final Widget child;
  final VoidCallback? onDown;
  final VoidCallback? onTap;

  @override
  State<Bouncy> createState() => _BouncyState();
}

class _BouncyState extends State<Bouncy> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 500), value: 1);

  void _down() {
    _c.value = 0; // jump straight to squashed: no delay at all
    widget.onDown?.call();
  }

  void _up() => _c.animateTo(1, curve: Curves.elasticOut);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _down(),
        onTapUp: (_) => _up(),
        onTapCancel: _up,
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, child) => Transform.scale(scale: 0.86 + 0.14 * _c.value, child: child),
          child: widget.child,
        ),
      );
}

/// A pentatonic scale: any sequence of taps sounds musical, never sour.
const notes = [523.3, 587.3, 659.3, 784.0, 880.0, 1046.5, 1174.7, 1318.5, 1568.0, 1760.0];

void blip(int i, {int ms = 160}) => Device.instance.tone(notes[i % notes.length], ms);

Future<void> melody(List<int> idx, {int gap = 110}) async {
  for (final i in idx) {
    blip(i, ms: gap + 40);
    await Future<void>.delayed(Duration(milliseconds: gap));
  }
}
