import 'package:flutter/material.dart';

import '../art.dart';
import '../parent/parent_gate.dart';
import '../platform/device.dart';
import '../session.dart';
import 'bouncy.dart';

/// Shown when the timer runs out. The phone says goodbye, not the parent.
class GoodbyeScreen extends StatefulWidget {
  const GoodbyeScreen({super.key});
  @override
  State<GoodbyeScreen> createState() => _GoodbyeScreenState();
}

class _GoodbyeScreenState extends State<GoodbyeScreen> with SingleTickerProviderStateMixin {
  late final _sink = AnimationController(vsync: this, duration: const Duration(seconds: 4))..forward();

  @override
  void initState() {
    super.initState();
    melody([4, 3, 2, 1, 0], gap: 220);
    Future.delayed(
      const Duration(milliseconds: 1200),
      () => Device.instance.speak('انتهى وقتُ اللَّعِب. مع السلامة! أعِد الهاتف لماما أو بابا'),
    );
  }

  @override
  void dispose() {
    _sink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: AnimatedBuilder(
          animation: _sink,
          builder: (_, _) => Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(const Color(0xFF8EC5FC), const Color(0xFF1A237E), _sink.value)!,
                  Color.lerp(const Color(0xFFFFCC80), const Color(0xFF4A148C), _sink.value)!,
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment(0, -0.4 + _sink.value * 0.9), // the sun sets
                      child: const SizedBox(width: 180, height: 180, child: TileArt('sun')),
                    ),
                  ),
                  const Text(
                    'مع السلامة!',
                    style: TextStyle(fontSize: 48, fontWeight: FontWeight.w900, color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  const Text('انتهى وقت اللعب', style: TextStyle(fontSize: 26, color: Colors.white70)),
                  const SizedBox(height: 40),
                  TextButton(
                    onPressed: () async {
                      if (Session.I.holdingPin) return showUnpinHelp(context);
                      if (await showParentGate(context) && context.mounted) {
                        Navigator.of(context).popUntil((r) => r.isFirst);
                      }
                    },
                    child: const Text('للوالدين', style: TextStyle(color: Colors.white54, fontSize: 16)),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
