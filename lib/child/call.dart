import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../art.dart';
import '../platform/device.dart';
import '../store.dart';
import 'activities.dart';
import 'bouncy.dart';

/// The child picks who to call: big faces, no numbers, no keypad.
class CallPicker extends StatelessWidget {
  const CallPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final contacts = Store.I.contacts;
    return ActivityShell(
      bg: const Color(0xFFE8F5E9),
      child: contacts.length <= 1
          // One card, centred and big. With nothing recorded yet the cat answers
          // instead, so the tile is never dead.
          ? Center(
              child: SizedBox(
                width: 280,
                height: 340,
                child: contacts.isEmpty
                    ? _ContactCard(name: 'القطة', avatar: const TileArt('cat'), onTap: () => _call(context, null))
                    : _ContactCard(
                        name: contacts.first.name,
                        avatar: FaceArt(contacts.first.face),
                        onTap: () => _call(context, contacts.first),
                      ),
              ),
            )
          : GridView.count(
              crossAxisCount: 2,
              padding: const EdgeInsets.all(16),
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.85,
              children: [
                for (final c in contacts)
                  _ContactCard(name: c.name, avatar: FaceArt(c.face), onTap: () => _call(context, c)),
              ],
            ),
    );
  }

  void _call(BuildContext context, Contact? c) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => CallScreen(contact: c)));
}

class _ContactCard extends StatelessWidget {
  const _ContactCard({required this.name, required this.avatar, required this.onTap});
  final String name;
  final Widget avatar;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Bouncy(
    onDown: () => blip(3, ms: 100),
    onTap: onTap,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(child: AspectRatio(aspectRatio: 1, child: avatar)),
        const SizedBox(height: 8),
        Text(
          name,
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: ink),
        ),
      ],
    ),
  );
}

enum _Phase { ringing, talking, ended }

/// Rings, then plays the parent's recorded voice while the cartoon face talks.
class CallScreen extends StatefulWidget {
  const CallScreen({super.key, this.contact});
  final Contact? contact; // null = the built-in cat
  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> with TickerProviderStateMixin {
  var _phase = _Phase.ringing;
  Timer? _ringer;
  int _rings = 0;
  late final _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  late final _mouth = AnimationController(vsync: this, duration: const Duration(milliseconds: 180));
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void initState() {
    super.initState();
    _startRinging();
  }

  /// Which clip each contact plays next: they take turns.
  static final _nextClip = <String, int>{};

  void _startRinging() {
    _rings = 0;
    _phase = _Phase.ringing;
    _ring();
    _ringer = Timer.periodic(const Duration(milliseconds: 1500), (_) => _ring());
  }

  void _ring() {
    if (_phase != _Phase.ringing) return;
    if (++_rings > 2) {
      _answer(); // toddlers won't wait: answers by itself after two rings
      return;
    }
    _shake.forward(from: 0);
    // A cheerful little ring tune rather than a bare beep.
    melody([5, 7, 5, 7, 4, 6], gap: 100);
  }

  Future<void> _answer() async {
    if (_phase != _Phase.ringing) return;
    _ringer?.cancel();
    setState(() => _phase = _Phase.talking);
    _mouth.repeat(reverse: true);
    final c = widget.contact;
    if (c == null) {
      Device.instance.speak('مِياو! مَرحَبا يا صَديقي! أنا أُحِبُّك');
      await Future.delayed(const Duration(seconds: 4));
    } else {
      final i = _nextClip[c.id] ?? 0;
      _nextClip[c.id] = (i + 1) % c.audios.length;
      await Device.instance.play(c.audios[i % c.audios.length]);
    }
    if (!mounted || _phase != _Phase.talking) return;
    _hangUp();
  }

  Future<void> _hangUp() async {
    if (_phase == _Phase.ended) return;
    _ringer?.cancel();
    _mouth.stop();
    _mouth.value = 0;
    Device.instance.stopPlayback();
    setState(() => _phase = _Phase.ended);
    melody([4, 2, 0], gap: 140); // "bye-bye" chime
  }

  void _callAgain() => setState(_startRinging);

  @override
  void dispose() {
    _ringer?.cancel();
    Device.instance.stopPlayback();
    _shake.dispose();
    _mouth.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.contact;
    final name = c?.name ?? 'القطة';
    return PopScope(
      onPopInvokedWithResult: (_, _) => Device.instance.stopPlayback(),
      child: Scaffold(
        backgroundColor: const Color(0xFF263238),
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 30),
              Text(
                name,
                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: Colors.white),
              ),
              Text(switch (_phase) {
                _Phase.ringing => 'يرنّ...',
                _Phase.talking => 'يتكلّم',
                _Phase.ended => 'باي باي!',
              }, style: const TextStyle(fontSize: 22, color: Colors.white70)),
              Expanded(child: Center(child: _avatar(c))),
              Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    if (_phase == _Phase.ended) ...[
                      // After the call: go home, or ring Mama again.
                      _roundButton(Colors.white, Icons.home_rounded, () => Navigator.of(context).pop(), iconColor: ink),
                      _roundButton(const Color(0xFF43A047), Icons.replay_rounded, _callAgain),
                    ] else
                      _roundButton(const Color(0xFFE53935), Icons.call_end_rounded, _hangUp),
                    if (_phase == _Phase.ringing)
                      ScaleTransition(
                        scale: _pulse.drive(
                          TweenSequence([
                            TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.15), weight: 1),
                            TweenSequenceItem(tween: Tween(begin: 1.15, end: 1.0), weight: 1),
                          ]),
                        ),
                        child: _roundButton(const Color(0xFF43A047), Icons.call_rounded, _answer),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatar(Contact? c) {
    return SizedBox(
      width: 260,
      height: 260,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Sound rings while talking.
          if (_phase == _Phase.talking)
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) => Container(
                width: 200 + 60 * _pulse.value,
                height: 200 + 60 * _pulse.value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 1 - _pulse.value), width: 6),
                ),
              ),
            ),
          AnimatedBuilder(
            animation: Listenable.merge([_shake, _mouth]),
            builder: (_, _) => Transform.rotate(
              angle: sin(_shake.value * pi * 8) * 0.12 * (1 - _shake.value),
              child: SizedBox(
                width: 200,
                height: 200,
                child: c == null
                    ? Transform.scale(scale: 1 + 0.06 * _mouth.value, child: const TileArt('cat'))
                    : FaceArt(c.face, talk: _mouth.value),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roundButton(Color col, IconData icon, VoidCallback onTap, {Color iconColor = Colors.white}) => Bouncy(
    onDown: () => blip(1, ms: 80),
    onTap: onTap,
    child: Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(color: col, shape: BoxShape.circle),
      child: Icon(icon, color: iconColor, size: 52),
    ),
  );
}
