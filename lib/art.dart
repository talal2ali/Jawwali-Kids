// Original cartoon art, drawn in code. No bitmaps, no third-party icons,
// nothing that resembles a real app's logo.
import 'dart:math';

import 'package:flutter/material.dart';

const ink = Color(0xFF3B2A20); // the chunky outline colour

class TileInfo {
  const TileInfo(this.label, this.bg, {this.word});
  final String label; // shown under the tile
  final Color bg;
  final String? word; // spoken when a toy tile is tapped
}

const tiles = <String, TileInfo>{
  'call': TileInfo('اتصال', Color(0xFF5BC97B)),
  'letters': TileInfo('حروف', Color(0xFFFF8A65)),
  'numbers': TileInfo('أرقام', Color(0xFF64B5F6)),
  'colours': TileInfo('ألوان', Color(0xFFBA8CF0)),
  'star': TileInfo('نجمة', Color(0xFF3F51B5), word: 'نَجْمَة'),
  'car': TileInfo('سيارة', Color(0xFF4DD0E1), word: 'سَيَّارَة'),
  'cat': TileInfo('قطة', Color(0xFFAED581), word: 'قِطَّة، مِياو'),
  'drum': TileInfo('طبل', Color(0xFFFFD54F), word: 'طَبْل'),
  'balloon': TileInfo('بالون', Color(0xFF81D4FA), word: 'بالون'),
  'sun': TileInfo('شمس', Color(0xFF4FC3F7), word: 'شَمْس'),
  'fish': TileInfo('سمكة', Color(0xFF26A69A), word: 'سَمَكَة'),
  'ball': TileInfo('كرة', Color(0xFFF48FB1), word: 'كُرَة'),
};

class TileArt extends StatelessWidget {
  const TileArt(this.id, {super.key, this.tint});
  final String id;

  /// Recolours the drawing's main body (used for the fish tank).
  final Color? tint;
  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: TileIconPainter(id, tint: tint),
    size: Size.infinite,
  );
}

/// Public so the app-icon generator (tool/) can draw the same art.
class TileIconPainter extends CustomPainter {
  TileIconPainter(this.id, {this.tint});
  final String id;
  final Color? tint;

  @override
  void paint(Canvas c, Size size) {
    final s = min(size.width, size.height);
    c.save();
    c.translate((size.width - s) / 2, (size.height - s) / 2);
    c.scale(s / 100); // draw everything on a 100x100 grid
    switch (id) {
      case 'call':
        _call(c);
      case 'letters':
        _text(c, 'أ ب', const Color(0xFFFFF3E0), 44);
      case 'numbers':
        _text(c, '١٢٣', const Color(0xFFFFFDE7), 44);
      case 'colours':
        _palette(c);
      case 'star':
        _star(c);
      case 'car':
        _car(c);
      case 'cat':
        _cat(c);
      case 'drum':
        _drum(c);
      case 'balloon':
        _balloon(c);
      case 'sun':
        _sun(c);
      case 'fish':
        _fish(c, tint ?? const Color(0xFFFF8A65));
      case 'ball':
        _ball(c);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(TileIconPainter old) => old.id != id || old.tint != tint;
}

Paint _fill(Color col) => Paint()..color = col;
final _line = Paint()
  ..color = ink
  ..style = PaintingStyle.stroke
  ..strokeWidth = 4
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

void _both(Canvas c, Path p, Color col) => c
  ..drawPath(p, _fill(col))
  ..drawPath(p, _line);
void _circle(Canvas c, Offset o, double r, Color col) => c
  ..drawCircle(o, r, _fill(col))
  ..drawCircle(o, r, _line);

/// Two eyes and a smile: every object in a toddler's phone is friendly.
void _face(Canvas c, Offset o, double k) {
  c.drawCircle(o + Offset(-8 * k, -3 * k), 3.2 * k, _fill(ink));
  c.drawCircle(o + Offset(8 * k, -3 * k), 3.2 * k, _fill(ink));
  c.drawCircle(o + Offset(-7 * k, -4 * k), 1.1 * k, _fill(Colors.white));
  c.drawCircle(o + Offset(9 * k, -4 * k), 1.1 * k, _fill(Colors.white));
  c.drawArc(
    Rect.fromCenter(center: o + Offset(0, 4 * k), width: 14 * k, height: 10 * k),
    0.2,
    pi - 0.4,
    false,
    _line..strokeWidth = 3,
  );
  _line.strokeWidth = 4;
  c.drawCircle(o + Offset(-14 * k, 5 * k), 3 * k, _fill(const Color(0x55FF5252)));
  c.drawCircle(o + Offset(14 * k, 5 * k), 3 * k, _fill(const Color(0x55FF5252)));
}

void _text(Canvas c, String t, Color col, double size) {
  final tp = TextPainter(
    text: TextSpan(
      text: t,
      style: TextStyle(
        fontFamily: 'Tajawal',
        fontSize: size,
        fontWeight: FontWeight.w900,
        color: col,
        shadows: const [Shadow(color: ink, offset: Offset(2, 3))],
      ),
    ),
    textDirection: TextDirection.rtl,
  )..layout();
  tp.paint(c, Offset(50 - tp.width / 2, 50 - tp.height / 2));
}

void _call(Canvas c) {
  // A chunky cartoon handset: a thick curved bar with round ear and mouth pieces.
  final p = Path()
    ..moveTo(28, 26)
    ..quadraticBezierTo(22, 62, 70, 76);
  c.drawPath(
    p,
    Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.round,
  );
  c.drawPath(
    p,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 15
      ..strokeCap = StrokeCap.round,
  );
  // little sound waves
  for (final r in [12.0, 22.0]) {
    c.drawArc(
      Rect.fromCircle(center: const Offset(62, 36), radius: r),
      -pi / 2,
      pi / 2,
      false,
      _line
        ..color = Colors.white
        ..strokeWidth = 5,
    );
  }
  _line
    ..color = ink
    ..strokeWidth = 4;
}

void _palette(Canvas c) {
  final p = Path()..addOval(const Rect.fromLTWH(12, 20, 76, 60));
  final hole = Path()..addOval(const Rect.fromLTWH(56, 56, 14, 12));
  _both(c, Path.combine(PathOperation.difference, p, hole), const Color(0xFFFFE0B2));
  const dots = [Color(0xFFE53935), Color(0xFFFFEB3B), Color(0xFF43A047), Color(0xFF1E88E5), Color(0xFF8E24AA)];
  const pos = [Offset(30, 40), Offset(46, 32), Offset(64, 36), Offset(28, 60), Offset(42, 66)];
  for (var i = 0; i < 5; i++) {
    _circle(c, pos[i], 7, dots[i]);
  }
}

void _star(Canvas c) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final r = i.isEven ? 42.0 : 20.0;
    final a = -pi / 2 + i * pi / 5;
    final pt = Offset(50 + r * cos(a), 54 + r * sin(a));
    i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
  }
  p.close();
  _both(c, p, const Color(0xFFFFD54F));
  _face(c, const Offset(50, 56), 0.8);
}

void _car(Canvas c) {
  final body = Path()..addRRect(RRect.fromLTRBR(10, 46, 90, 72, const Radius.circular(10)));
  final cabin = Path()..addRRect(RRect.fromLTRBR(26, 26, 72, 52, const Radius.circular(12)));
  _both(c, cabin, const Color(0xFFE53935));
  _both(c, body, const Color(0xFFE53935));
  c.drawRRect(RRect.fromLTRBR(32, 31, 47, 46, const Radius.circular(4)), _fill(const Color(0xFFB3E5FC)));
  c.drawRRect(RRect.fromLTRBR(52, 31, 66, 46, const Radius.circular(4)), _fill(const Color(0xFFB3E5FC)));
  for (final x in [30.0, 70.0]) {
    _circle(c, Offset(x, 74), 11, ink);
    c.drawCircle(Offset(x, 74), 4, _fill(const Color(0xFFBDBDBD)));
  }
  c.drawCircle(const Offset(86, 55), 3.5, _fill(const Color(0xFFFFF59D)));
}

void _cat(Canvas c) {
  const fur = Color(0xFFFFA726);
  _both(
    c,
    Path()
      ..moveTo(20, 40)
      ..lineTo(24, 10)
      ..lineTo(44, 28)
      ..close(),
    fur,
  );
  _both(
    c,
    Path()
      ..moveTo(80, 40)
      ..lineTo(76, 10)
      ..lineTo(56, 28)
      ..close(),
    fur,
  );
  _circle(c, const Offset(50, 54), 34, fur);
  _face(c, const Offset(50, 54), 1);
  c.drawPath(
    Path()
      ..moveTo(46, 54)
      ..lineTo(54, 54)
      ..lineTo(50, 58)
      ..close(),
    _fill(const Color(0xFFE91E63)),
  );
  for (final dy in [-2.0, 4.0]) {
    c.drawLine(Offset(10, 58 + dy), const Offset(30, 60), _line..strokeWidth = 2);
    c.drawLine(Offset(90, 58 + dy), const Offset(70, 60), _line);
  }
  _line.strokeWidth = 4;
}

void _drum(Canvas c) {
  final body = Path()
    ..moveTo(18, 42)
    ..lineTo(18, 76)
    ..arcToPoint(const Offset(82, 76), radius: const Radius.elliptical(32, 10), clockwise: false)
    ..lineTo(82, 42)
    ..close();
  _both(c, body, const Color(0xFFE53935));
  final zig = Path()..moveTo(18, 50);
  for (var i = 0; i < 8; i++) {
    zig.lineTo(18 + 8 * (i + 0.5), i.isEven ? 76 : 50);
  }
  c.drawPath(
    zig,
    _line
      ..color = Colors.white
      ..strokeWidth = 3,
  );
  _line
    ..color = ink
    ..strokeWidth = 4;
  final top = Path()..addOval(Rect.fromCenter(center: const Offset(50, 42), width: 64, height: 20));
  _both(c, top, const Color(0xFFFFF8E1));
  c.drawLine(const Offset(30, 12), const Offset(46, 38), _line..strokeWidth = 5);
  c.drawLine(const Offset(72, 10), const Offset(58, 36), _line);
  _line.strokeWidth = 4;
  _circle(c, const Offset(30, 12), 5, const Color(0xFFFFCC80));
  _circle(c, const Offset(72, 10), 5, const Color(0xFFFFCC80));
}

void _balloon(Canvas c) {
  c.drawPath(
    Path()
      ..moveTo(50, 70)
      ..quadraticBezierTo(40, 82, 52, 96),
    _line..strokeWidth = 2.5,
  );
  _line.strokeWidth = 4;
  _both(
    c,
    Path()
      ..moveTo(45, 72)
      ..lineTo(55, 72)
      ..lineTo(50, 66)
      ..close(),
    const Color(0xFFE91E63),
  );
  _both(c, Path()..addOval(const Rect.fromLTWH(24, 8, 52, 62)), const Color(0xFFE91E63));
  c.drawOval(const Rect.fromLTWH(34, 18, 10, 16), _fill(const Color(0x88FFFFFF)));
}

void _sun(Canvas c) {
  for (var i = 0; i < 10; i++) {
    final a = i * pi / 5;
    c.drawLine(
      Offset(50 + 30 * cos(a), 50 + 30 * sin(a)),
      Offset(50 + 44 * cos(a), 50 + 44 * sin(a)),
      Paint()
        ..color = const Color(0xFFFFB300)
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );
  }
  _circle(c, const Offset(50, 50), 27, const Color(0xFFFFEB3B));
  _face(c, const Offset(50, 52), 0.85);
}

void _fish(Canvas c, Color body) {
  _both(
    c,
    Path()
      ..moveTo(70, 50)
      ..lineTo(94, 30)
      ..lineTo(94, 70)
      ..close(),
    Color.lerp(body, Colors.black, 0.15)!,
  );
  _both(c, Path()..addOval(const Rect.fromLTWH(8, 26, 70, 48)), body);
  c.drawArc(const Rect.fromLTWH(40, 34, 20, 32), -pi / 2, pi, false, _line);
  _circle(c, const Offset(26, 44), 6, Colors.white);
  c.drawCircle(const Offset(25, 44), 3, _fill(ink));
  for (final b in [const Offset(14, 14), const Offset(8, 4)]) {
    c.drawCircle(b, 4, _line..strokeWidth = 2);
  }
  _line.strokeWidth = 4;
}

void _ball(Canvas c) {
  const cols = [Color(0xFFE53935), Colors.white, Color(0xFF1E88E5), Colors.white, Color(0xFFFFEB3B), Colors.white];
  final r = Rect.fromCircle(center: const Offset(50, 52), radius: 38);
  for (var i = 0; i < 6; i++) {
    c.drawArc(r, -pi / 2 + i * pi / 3, pi / 3, true, _fill(cols[i]));
  }
  c.drawCircle(const Offset(50, 52), 38, _line);
  c.drawCircle(const Offset(50, 52), 7, _fill(Colors.white));
  c.drawCircle(const Offset(50, 52), 7, _line);
}

// ---------------------------------------------------------------- faces
/// Cartoon faces for recorded contacts. [talk] 0..1 opens the mouth.
const faceNames = ['ماما', 'بابا', 'جدة', 'جد'];
const faceBgs = [Color(0xFFF8BBD0), Color(0xFFBBDEFB), Color(0xFFE1BEE7), Color(0xFFC8E6C9)];

class FaceArt extends StatelessWidget {
  const FaceArt(this.face, {super.key, this.talk = 0});
  final int face;
  final double talk;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _FacePainter(face % faceNames.length, talk), size: Size.infinite);
}

class _FacePainter extends CustomPainter {
  _FacePainter(this.face, this.talk);
  final int face;
  final double talk;

  @override
  void paint(Canvas c, Size size) {
    final s = min(size.width, size.height);
    c.save();
    c.translate((size.width - s) / 2, (size.height - s) / 2);
    c.scale(s / 100);
    c.drawCircle(const Offset(50, 50), 50, _fill(faceBgs[face]));
    const skin = Color(0xFFFFCC9E);
    const hair = Color(0xFF5D4037);
    const grey = Color(0xFFBDBDBD);
    switch (face) {
      case 0: // headscarf
        _both(c, Path()..addOval(const Rect.fromLTWH(16, 14, 68, 80)), const Color(0xFFE91E63));
      case 2: // grandma: headscarf, lighter
        _both(c, Path()..addOval(const Rect.fromLTWH(16, 14, 68, 80)), const Color(0xFF9575CD));
      case 1:
      case 3:
        break;
    }
    _circle(c, const Offset(50, 54), 27, skin);
    if (face == 1 || face == 3) {
      final h = face == 1 ? hair : grey;
      // hair on top
      c.drawArc(const Rect.fromLTWH(22, 24, 56, 40), pi, pi, true, _fill(h));
      // beard
      final beard = Path()
        ..moveTo(26, 58)
        ..quadraticBezierTo(50, 96, 74, 58)
        ..quadraticBezierTo(50, 74, 26, 58);
      _both(c, beard, h);
    }
    c.drawCircle(const Offset(41, 50), 3.5, _fill(ink));
    c.drawCircle(const Offset(59, 50), 3.5, _fill(ink));
    if (face >= 2) {
      c.drawCircle(const Offset(41, 50), 7, _line..strokeWidth = 2);
      c.drawCircle(const Offset(59, 50), 7, _line);
      _line.strokeWidth = 4;
    }
    c.drawCircle(const Offset(34, 60), 4, _fill(const Color(0x55FF5252)));
    c.drawCircle(const Offset(66, 60), 4, _fill(const Color(0x55FF5252)));
    // mouth: a smile that opens into an oval while talking
    final mouth = Rect.fromCenter(center: const Offset(50, 64), width: 14, height: 4 + 10 * talk);
    if (talk > 0.05) {
      c.drawOval(mouth, _fill(const Color(0xFFC62828)));
    } else {
      c.drawArc(const Rect.fromLTWH(42, 56, 16, 10), 0.3, pi - 0.6, false, _line..strokeWidth = 3);
      _line.strokeWidth = 4;
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_FacePainter o) => o.face != face || o.talk != talk;
}
