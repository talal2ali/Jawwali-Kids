// One full-screen cause-and-effect toy behind each of the eight picture tiles.
// Rule for every toy: the first touch anywhere does something, no reading,
// no failing, and a big home button is always in the same corner.
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../art.dart';
import '../platform/device.dart';
import 'bouncy.dart';
import 'sfx.dart';

Widget toyFor(String id) => switch (id) {
  'star' => const StarToy(),
  'car' => const CarToy(),
  'cat' => const CatToy(),
  'drum' => const DrumToy(),
  'balloon' => const BalloonToy(),
  'sun' => const SunToy(),
  'fish' => const FishToy(),
  _ => const BallToy(),
};

/// Full-bleed play area with the home button floating in the top corner.
class ToyShell extends StatefulWidget {
  const ToyShell({super.key, required this.id, required this.background, required this.child});
  final String id;
  final Decoration background;
  final Widget child;
  @override
  State<ToyShell> createState() => _ToyShellState();
}

class _ToyShellState extends State<ToyShell> {
  @override
  void initState() {
    super.initState();
    Device.instance.speak(tiles[widget.id]!.word!); // name the toy as it opens
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: DecoratedBox(
      decoration: widget.background,
      child: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(child: widget.child),
            PositionedDirectional(
              top: 12,
              start: 12,
              child: Bouncy(
                onDown: () => blip(0, ms: 80),
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6)],
                  ),
                  child: const Icon(Icons.home_rounded, size: 40, color: ink),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

BoxDecoration _sky(List<Color> c) => BoxDecoration(
  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: c),
);

/// Mixin for toys that animate every frame (physics, swimming, floating).
mixin _Frames<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  Size area = Size.zero;

  void frame(double dt);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.1);
      _last = elapsed;
      if (area != Size.zero) setState(() => frame(dt));
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }
}

// ---------------------------------------------------------------- star
/// A night sky: every touch leaves a twinkling star where the finger was.
class StarToy extends StatefulWidget {
  const StarToy({super.key});
  @override
  State<StarToy> createState() => _StarToyState();
}

class _StarToyState extends State<StarToy> {
  final _stars = <(Offset, double, int)>[];
  int _n = 0;

  void _add(Offset p) {
    Sfx.sparkle(_n);
    setState(() {
      _stars.add((p, 50 + Random().nextDouble() * 60, _n++));
      if (_stars.length > 30) _stars.removeAt(0);
    });
  }

  @override
  Widget build(BuildContext context) => ToyShell(
    id: 'star',
    background: _sky(const [Color(0xFF0D1B4C), Color(0xFF3B2A7A)]),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (d) => _add(d.localPosition),
      onPanUpdate: (d) {
        if (d.delta.distance > 6 && Random().nextInt(3) == 0) _add(d.localPosition);
      },
      child: Stack(
        children: [
          for (final (p, size, k) in _stars)
            Positioned(
              key: ValueKey(k),
              left: p.dx - size / 2,
              top: p.dy - size / 2,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 700),
                curve: Curves.elasticOut,
                builder: (_, v, c) => Transform.rotate(
                  angle: (1 - v) * pi,
                  child: Transform.scale(scale: v, child: c),
                ),
                child: SizedBox(width: size, height: size, child: const TileArt('star')),
              ),
            ),
          if (_stars.isEmpty)
            const Center(
              child: SizedBox(width: 160, height: 160, child: _Pulse(child: TileArt('star'))),
            ),
        ],
      ),
    ),
  );
}

/// Gently breathes in and out: "touch me" without words.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});
  final Widget child;
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
    scale: _c.drive(Tween(begin: 0.9, end: 1.1).chain(CurveTween(curve: Curves.easeInOut))),
    child: widget.child,
  );
}

// ---------------------------------------------------------------- car
/// A road: tap anywhere and the car drives there; tap the car and it honks.
class CarToy extends StatefulWidget {
  const CarToy({super.key});
  @override
  State<CarToy> createState() => _CarToyState();
}

class _CarToyState extends State<CarToy> {
  double _x = 0.5; // 0..1 across the road
  bool _facingRight = true;
  int _honks = 0;

  void _driveTo(double x) {
    if ((x - _x).abs() < 0.05) return;
    Sfx.vroom();
    setState(() {
      _facingRight = x > _x;
      _x = x.clamp(0.12, 0.88);
    });
  }

  @override
  Widget build(BuildContext context) => ToyShell(
    id: 'car',
    background: _sky(const [Color(0xFF81D4FA), Color(0xFFE1F5FE)]),
    child: LayoutBuilder(
      builder: (context, box) {
        const carW = 170.0;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _driveTo(d.localPosition.dx / box.maxWidth),
          child: Stack(
            children: [
              // hills and road
              Positioned(
                left: -60,
                right: -60,
                bottom: 120,
                height: 180,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0xFF9CCC65),
                    borderRadius: BorderRadius.vertical(top: Radius.elliptical(400, 160)),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 150,
                child: Container(
                  color: const Color(0xFF546E7A),
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [for (var i = 0; i < 6; i++) Container(width: 34, height: 8, color: Colors.white70)],
                  ),
                ),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeInOutCubic,
                left: (_x * box.maxWidth - carW / 2).clamp(4, box.maxWidth - carW - 4), // never off-screen
                bottom: 70,
                child: Bouncy(
                  onDown: () {
                    Sfx.honk();
                    setState(() => _honks++);
                  },
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(_honks),
                    tween: Tween(begin: 0, end: 1),
                    duration: const Duration(milliseconds: 500),
                    builder: (_, v, c) => Transform.translate(offset: Offset(0, -sin(v * pi) * 30), child: c),
                    child: Transform.flip(
                      flipX: !_facingRight,
                      child: const SizedBox(width: carW, height: carW, child: TileArt('car')),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

// ---------------------------------------------------------------- cat
/// Tap the cat and it meows and jumps; stroke it and hearts float up.
class CatToy extends StatefulWidget {
  const CatToy({super.key});
  @override
  State<CatToy> createState() => _CatToyState();
}

class _CatToyState extends State<CatToy> {
  final _hearts = <(Offset, int)>[];
  int _n = 0, _jumps = 0;
  DateTime _lastPurr = DateTime(0);

  void _stroke(Offset p) {
    final now = DateTime.now();
    if (now.difference(_lastPurr).inMilliseconds < 260) return;
    _lastPurr = now;
    Sfx.purr();
    setState(() {
      _hearts.add((p, _n++));
      if (_hearts.length > 12) _hearts.removeAt(0);
    });
  }

  @override
  Widget build(BuildContext context) => ToyShell(
    id: 'cat',
    background: _sky(const [Color(0xFFFFF3E0), Color(0xFFFFCC80)]),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        Sfx.meow();
        setState(() => _jumps++);
      },
      onPanUpdate: (d) => _stroke(d.localPosition),
      child: Stack(
        children: [
          Center(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(_jumps),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 600),
              builder: (_, v, c) => Transform.translate(
                offset: Offset(0, -sin(v * pi) * 60),
                child: Transform.scale(scale: 1 + 0.1 * sin(v * pi), child: c),
              ),
              child: const SizedBox(width: 260, height: 260, child: TileArt('cat')),
            ),
          ),
          for (final (p, k) in _hearts)
            TweenAnimationBuilder<double>(
              key: ValueKey(k),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 1400),
              builder: (_, v, c) => Positioned(
                left: p.dx - 20,
                top: p.dy - 20 - v * 160,
                child: Opacity(opacity: 1 - v, child: c),
              ),
              child: const Icon(Icons.favorite_rounded, color: Color(0xFFE91E63), size: 40),
            ),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------- drum
/// Four big pads: big drum, small drum, cymbal, bell.
class DrumToy extends StatelessWidget {
  const DrumToy({super.key});
  static const _colors = [Color(0xFFE53935), Color(0xFF1E88E5), Color(0xFFFDD835), Color(0xFF43A047)];

  @override
  Widget build(BuildContext context) => ToyShell(
    id: 'drum',
    background: _sky(const [Color(0xFFFFF8E1), Color(0xFFFFE082)]),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 90, 16, 24),
      child: Column(
        children: [
          for (var r = 0; r < 2; r++)
            Expanded(
              child: Row(
                children: [
                  for (var c = 0; c < 2; c++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: _Pad(index: r * 2 + c, color: _colors[r * 2 + c]),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class _Pad extends StatefulWidget {
  const _Pad({required this.index, required this.color});
  final int index;
  final Color color;
  @override
  State<_Pad> createState() => _PadState();
}

class _PadState extends State<_Pad> with SingleTickerProviderStateMixin {
  late final _hit = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
  @override
  void dispose() {
    _hit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    // Listener, not a tap: fires on touch-down and lets two fingers drum at once.
    onPointerDown: (_) {
      Sfx.drum(widget.index);
      _hit.forward(from: 0);
    },
    child: AnimatedBuilder(
      animation: _hit,
      builder: (_, c) {
        final v = 1 - _hit.value;
        return Transform.scale(
          scale: 1 - 0.08 * v,
          child: Transform.rotate(angle: sin(_hit.value * pi * 6) * 0.05 * v, child: c),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          border: Border.all(color: ink, width: 5),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8, offset: Offset(0, 6))],
        ),
        padding: const EdgeInsets.all(28),
        child: widget.index < 2
            ? const TileArt('drum')
            : Icon(
                widget.index == 2 ? Icons.blur_circular_rounded : Icons.notifications_rounded,
                size: 80,
                color: Colors.white,
              ),
      ),
    ),
  );
}

// ---------------------------------------------------------------- balloons
/// Balloons float up from the bottom; tap one and it pops into confetti.
class BalloonToy extends StatefulWidget {
  const BalloonToy({super.key});
  @override
  State<BalloonToy> createState() => _BalloonToyState();
}

class _Balloon {
  _Balloon(this.x, this.y, this.color, this.speed, this.id);
  double x, y;
  final Color color;
  final double speed;
  final int id;
}

class _BalloonToyState extends State<BalloonToy> with SingleTickerProviderStateMixin, _Frames {
  static const _cols = [
    Color(0xFFE53935),
    Color(0xFF1E88E5),
    Color(0xFFFDD835),
    Color(0xFF43A047),
    Color(0xFF8E24AA),
    Color(0xFFFB8C00),
  ];
  final _rnd = Random();
  final _balloons = <_Balloon>[];
  final _bursts = <(Offset, Color, int)>[];
  double _spawn = 0;
  int _n = 0;

  @override
  void frame(double dt) {
    if (_n == 0) {
      // Open on a sky that already has balloons: nothing to wait for.
      for (var i = 0; i < 4; i++) {
        _balloons.add(
          _Balloon(
            50 + (i * 0.27 + 0.05) * (area.width - 100),
            area.height * (0.3 + 0.18 * i),
            _cols[i],
            60 + _rnd.nextDouble() * 50,
            _n++,
          ),
        );
      }
    }
    _spawn -= dt;
    if (_spawn <= 0 && _balloons.length < 7) {
      _spawn = 0.9 + _rnd.nextDouble() * 0.6;
      _balloons.add(
        _Balloon(
          40 + _rnd.nextDouble() * (area.width - 80),
          area.height + 60,
          _cols[_rnd.nextInt(_cols.length)],
          60 + _rnd.nextDouble() * 50,
          _n++,
        ),
      );
    }
    for (final b in _balloons) {
      b.y -= b.speed * dt;
    }
    _balloons.removeWhere((b) => b.y < -140);
  }

  void _tap(Offset p) {
    for (final b in _balloons.reversed) {
      if ((Offset(b.x, b.y) - p).distance < 70) {
        Sfx.pop();
        _balloons.remove(b);
        _bursts.add((Offset(b.x, b.y), b.color, _n++));
        if (_bursts.length > 6) _bursts.removeAt(0);
        return;
      }
    }
    blip(_rnd.nextInt(5), ms: 90); // missed: still a sound
  }

  @override
  Widget build(BuildContext context) => ToyShell(
    id: 'balloon',
    background: _sky(const [Color(0xFF4FC3F7), Color(0xFFB3E5FC)]),
    child: LayoutBuilder(
      builder: (context, box) {
        area = box.biggest;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _tap(d.localPosition),
          child: Stack(
            children: [
              for (final b in _balloons)
                Positioned(
                  left: b.x - 55,
                  top: b.y - 70,
                  child: CustomPaint(size: const Size(110, 190), painter: _BalloonPainter(b.color)),
                ),
              for (final (p, c, k) in _bursts) _Confetti(key: ValueKey(k), at: p, color: c),
            ],
          ),
        );
      },
    ),
  );
}

class _BalloonPainter extends CustomPainter {
  _BalloonPainter(this.color);
  final Color color;
  @override
  void paint(Canvas c, Size s) {
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    c.drawPath(
      Path()
        ..moveTo(55, 138)
        ..quadraticBezierTo(40, 160, 58, 188),
      line..strokeWidth = 2.5,
    );
    line.strokeWidth = 4;
    final body = Rect.fromLTWH(5, 0, 100, 130);
    c.drawOval(body, Paint()..color = color);
    c.drawOval(body, line);
    c.drawPath(
      Path()
        ..moveTo(47, 140)
        ..lineTo(63, 140)
        ..lineTo(55, 128)
        ..close(),
      Paint()..color = color,
    );
    c.drawOval(const Rect.fromLTWH(24, 18, 18, 30), Paint()..color = const Color(0x88FFFFFF));
  }

  @override
  bool shouldRepaint(_BalloonPainter o) => o.color != color;
}

class _Confetti extends StatelessWidget {
  const _Confetti({super.key, required this.at, required this.color});
  final Offset at;
  final Color color;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: const Duration(milliseconds: 700),
    builder: (_, v, _) => Stack(
      children: [
        for (var i = 0; i < 10; i++)
          Positioned(
            left: at.dx + cos(i * pi / 5) * 90 * v - 7,
            top: at.dy + sin(i * pi / 5) * 90 * v + 60 * v * v - 7,
            child: Opacity(
              opacity: 1 - v,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(color: i.isEven ? color : Colors.white, shape: BoxShape.circle),
              ),
            ),
          ),
      ],
    ),
  );
}

// ---------------------------------------------------------------- sun
/// Day and night: tap and the sun sets, the moon and stars come out.
class SunToy extends StatefulWidget {
  const SunToy({super.key});
  @override
  State<SunToy> createState() => _SunToyState();
}

class _SunToyState extends State<SunToy> {
  bool _night = false;

  void _toggle() {
    setState(() => _night = !_night);
    Sfx.whoosh(!_night);
    Future.delayed(const Duration(milliseconds: 700), () => Device.instance.speak(_night ? 'لَيْل' : 'نَهار'));
  }

  @override
  Widget build(BuildContext context) {
    const d = Duration(milliseconds: 1200);
    return ToyShell(
      id: 'sun',
      background: const BoxDecoration(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _toggle(),
        child: AnimatedContainer(
          duration: d,
          decoration: _sky(
            _night ? const [Color(0xFF0D1B4C), Color(0xFF283593)] : const [Color(0xFF4FC3F7), Color(0xFFFFF59D)],
          ),
          child: Stack(
            children: [
              // stars fade in at night
              AnimatedOpacity(
                duration: d,
                opacity: _night ? 1 : 0,
                child: Stack(
                  children: [
                    for (var i = 0; i < 14; i++)
                      Align(
                        alignment: _starSpots[i],
                        child: SizedBox(
                          width: 22.0 + (i % 3) * 8,
                          height: 22.0 + (i % 3) * 8,
                          child: const TileArt('star'),
                        ),
                      ),
                  ],
                ),
              ),
              AnimatedAlign(
                duration: d,
                curve: Curves.easeInOutCubic,
                alignment: _night ? const Alignment(0, 1.6) : const Alignment(0, -0.35),
                child: const SizedBox(width: 220, height: 220, child: TileArt('sun')),
              ),
              AnimatedAlign(
                duration: d,
                curve: Curves.easeInOutCubic,
                alignment: _night ? const Alignment(0, -0.35) : const Alignment(0, -1.8),
                child: const SizedBox(width: 160, height: 160, child: CustomPaint(painter: _MoonPainter())),
              ),
              Positioned(
                left: -40,
                right: -40,
                bottom: -20,
                height: 140,
                child: AnimatedContainer(
                  duration: d,
                  decoration: BoxDecoration(
                    color: _night ? const Color(0xFF33691E) : const Color(0xFF8BC34A),
                    borderRadius: const BorderRadius.vertical(top: Radius.elliptical(300, 120)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _starSpots = [
  Alignment(-0.85, -0.9),
  Alignment(-0.3, -0.75),
  Alignment(0.4, -0.92),
  Alignment(0.85, -0.6),
  Alignment(-0.6, -0.45),
  Alignment(0.65, -0.2),
  Alignment(-0.9, -0.1),
  Alignment(0.1, -0.55),
  Alignment(-0.45, 0.15),
  Alignment(0.9, 0.2),
  Alignment(-0.15, -0.95),
  Alignment(0.35, 0.3),
  Alignment(-0.75, 0.4),
  Alignment(0.6, -0.8),
];

class _MoonPainter extends CustomPainter {
  const _MoonPainter();
  @override
  void paint(Canvas c, Size s) {
    final r = s.width / 2;
    final moon = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: Offset(r, r), radius: r * 0.9)),
      Path()..addOval(Rect.fromCircle(center: Offset(r * 1.45, r * 0.75), radius: r * 0.75)),
    );
    c.drawPath(moon, Paint()..color = const Color(0xFFFFF59D));
    c.drawPath(
      moon,
      Paint()
        ..color = ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    c.drawCircle(Offset(r * 0.55, r * 0.9), 4, Paint()..color = ink); // sleepy eye
  }

  @override
  bool shouldRepaint(_) => false;
}

// ---------------------------------------------------------------- fish
/// An aquarium: fish wander; tap the water and they all swim to your finger.
class FishToy extends StatefulWidget {
  const FishToy({super.key});
  @override
  State<FishToy> createState() => _FishToyState();
}

class _Fish {
  _Fish(this.pos, this.target, this.size, this.color);
  Offset pos, target;
  Offset vel = Offset.zero;
  final double size;
  final Color color;
  double flip = 0; // >0 while doing a jump
}

const _fishColors = [Color(0xFFFF8A65), Color(0xFFFFD54F), Color(0xFFF06292), Color(0xFFBA68C8), Color(0xFFFFFFFF)];

class _FishToyState extends State<FishToy> with SingleTickerProviderStateMixin, _Frames {
  final _rnd = Random();
  final _fish = <_Fish>[];
  final _ripples = <(Offset, int)>[];
  int _n = 0;

  Offset _randomSpot() =>
      Offset(60 + _rnd.nextDouble() * (area.width - 120), 120 + _rnd.nextDouble() * (area.height - 220));

  @override
  void frame(double dt) {
    if (_fish.isEmpty) {
      for (var i = 0; i < 5; i++) {
        _fish.add(_Fish(_randomSpot(), _randomSpot(), 70.0 + _rnd.nextInt(50), _fishColors[i]));
      }
    }
    for (final f in _fish) {
      final to = f.target - f.pos;
      if (to.distance < 20) f.target = _randomSpot();
      final want = to / max(to.distance, 1) * 140;
      f.vel = Offset.lerp(f.vel, want, min(1, dt * 2.5))!;
      f.pos += f.vel * dt;
      f.flip = max(0, f.flip - dt * 2);
    }
  }

  void _tap(Offset p) {
    for (final f in _fish) {
      if ((f.pos - p).distance < f.size * 0.6) {
        Sfx.boing(_n++);
        f.flip = 1;
        return;
      }
    }
    Sfx.splash();
    setState(() {
      _ripples.add((p, _n++));
      if (_ripples.length > 5) _ripples.removeAt(0);
    });
    for (final f in _fish) {
      f.target = p + Offset(_rnd.nextDouble() * 60 - 30, _rnd.nextDouble() * 60 - 30);
    }
  }

  @override
  Widget build(BuildContext context) => ToyShell(
    id: 'fish',
    background: _sky(const [Color(0xFF4DD0E1), Color(0xFF006064)]),
    child: LayoutBuilder(
      builder: (context, box) {
        area = box.biggest;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _tap(d.localPosition),
          child: Stack(
            children: [
              for (final (p, k) in _ripples)
                TweenAnimationBuilder<double>(
                  key: ValueKey(k),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 900),
                  builder: (_, v, _) => Positioned(
                    left: p.dx - 80 * v,
                    top: p.dy - 80 * v,
                    child: Container(
                      width: 160 * v,
                      height: 160 * v,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 1 - v), width: 5),
                      ),
                    ),
                  ),
                ),
              for (final f in _fish)
                Positioned(
                  left: f.pos.dx - f.size / 2,
                  top: f.pos.dy - f.size / 2 - sin(f.flip * pi) * 50,
                  child: Transform.rotate(
                    angle: f.flip * 2 * pi,
                    child: Transform.flip(
                      flipX: f.vel.dx > 0, // the drawing faces left
                      child: SizedBox(
                        width: f.size,
                        height: f.size,
                        child: TileArt('fish', tint: f.color),
                      ),
                    ),
                  ),
                ),
              // bubbles from the bottom
              for (var i = 0; i < 6; i++)
                Positioned(
                  left: (i * 0.17 + 0.05) * area.width,
                  bottom: ((_last.inMilliseconds / 12 + i * 97) % (area.height + 40)) - 20,
                  child: Container(
                    width: 10.0 + (i % 3) * 6,
                    height: 10.0 + (i % 3) * 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white54, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

// ---------------------------------------------------------------- ball
/// A bouncing ball with gravity: tap anywhere to kick it, flick to throw it.
class BallToy extends StatefulWidget {
  const BallToy({super.key});
  @override
  State<BallToy> createState() => _BallToyState();
}

class _BallToyState extends State<BallToy> with SingleTickerProviderStateMixin, _Frames {
  static const r = 70.0;
  Offset _p = const Offset(200, 200), _v = const Offset(120, 0);
  double _spin = 0;
  int _bounces = 0;

  @override
  void frame(double dt) {
    _v += Offset(0, 1400 * dt);
    _p += _v * dt;
    _spin += _v.dx * dt / r;
    void bounce(double speed) {
      if (speed > 250) Sfx.boing(_bounces++);
    }

    if (_p.dy > area.height - r) {
      bounce(_v.dy.abs());
      _p = Offset(_p.dx, area.height - r);
      _v = Offset(_v.dx * 0.92, -_v.dy * 0.78);
    }
    if (_p.dx < r || _p.dx > area.width - r) {
      bounce(_v.dx.abs());
      _p = Offset(_p.dx.clamp(r, area.width - r), _p.dy);
      _v = Offset(-_v.dx * 0.8, _v.dy);
    }
    if (_p.dy < r) {
      _p = Offset(_p.dx, r);
      _v = Offset(_v.dx, _v.dy.abs());
    }
  }

  void _kick(Offset from) {
    final away = _p - from;
    final dir = away.distance < 1 ? const Offset(0, -1) : away / away.distance;
    _v = Offset(dir.dx * 700, -900 - 300 * Random().nextDouble());
    blip(_bounces++ % 5, ms: 90);
  }

  @override
  Widget build(BuildContext context) => ToyShell(
    id: 'ball',
    background: _sky(const [Color(0xFFFCE4EC), Color(0xFFF8BBD0)]),
    child: LayoutBuilder(
      builder: (context, box) {
        area = box.biggest;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _kick(d.localPosition),
          onPanEnd: (d) => _v = d.velocity.pixelsPerSecond,
          child: Stack(
            children: [
              Positioned(
                left: _p.dx - r,
                top: _p.dy - r,
                child: Transform.rotate(
                  angle: _spin,
                  child: const SizedBox(width: r * 2, height: r * 2, child: TileArt('ball')),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
