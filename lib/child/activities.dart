import 'dart:math';

import 'package:flutter/material.dart';

import '../art.dart';
import '../platform/device.dart';
import 'bouncy.dart';

/// Shared frame for an activity: coloured background and a big "home" button.
class ActivityShell extends StatelessWidget {
  const ActivityShell({super.key, required this.bg, required this.child});
  final Color bg;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: bg,
    body: SafeArea(
      child: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Bouncy(
                onDown: () => blip(0, ms: 80),
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.home_rounded, size: 40, color: ink),
                ),
              ),
            ),
          ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}

/// A big "stage" that pops whatever it is given each time [token] changes.
class _Stage extends StatelessWidget {
  const _Stage({required this.token, required this.child});
  final int token;
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    key: ValueKey(token),
    tween: Tween(begin: 0.3, end: 1),
    duration: const Duration(milliseconds: 450),
    curve: Curves.elasticOut,
    builder: (_, v, c) => Transform.scale(scale: v, child: c),
    child: child,
  );
}

// ---------------------------------------------------------------- letters
const _letters = [
  ('ا', 'أَلِف'),
  ('ب', 'باء'),
  ('ت', 'تاء'),
  ('ث', 'ثاء'),
  ('ج', 'جيم'),
  ('ح', 'حاء'),
  ('خ', 'خاء'),
  ('د', 'دال'),
  ('ذ', 'ذال'),
  ('ر', 'راء'),
  ('ز', 'زاي'),
  ('س', 'سين'),
  ('ش', 'شين'),
  ('ص', 'صاد'),
  ('ض', 'ضاد'),
  ('ط', 'طاء'),
  ('ظ', 'ظاء'),
  ('ع', 'عَين'),
  ('غ', 'غَين'),
  ('ف', 'فاء'),
  ('ق', 'قاف'),
  ('ك', 'كاف'),
  ('ل', 'لام'),
  ('م', 'ميم'),
  ('ن', 'نون'),
  ('ه', 'هاء'),
  ('و', 'واو'),
  ('ي', 'ياء'),
];
const _bright = [
  Color(0xFFE53935),
  Color(0xFFFB8C00),
  Color(0xFFFDD835),
  Color(0xFF43A047),
  Color(0xFF1E88E5),
  Color(0xFF8E24AA),
  Color(0xFFD81B60),
];

class LettersScreen extends StatefulWidget {
  const LettersScreen({super.key});
  @override
  State<LettersScreen> createState() => _LettersScreenState();
}

class _LettersScreenState extends State<LettersScreen> {
  int _last = 0;
  int _taps = 0;

  void _hit(int i) {
    blip(i); // instant
    setState(() {
      _last = i;
      _taps++;
    });
    Device.instance.speak(_letters[i].$2);
  }

  @override
  Widget build(BuildContext context) {
    return ActivityShell(
      bg: const Color(0xFFFFF3E0),
      child: Column(
        children: [
          SizedBox(
            height: 150,
            child: _Stage(
              token: _taps,
              child: Text(
                _letters[_last].$1,
                style: TextStyle(fontSize: 120, height: 1.1, fontWeight: FontWeight.w900, color: _bright[_last % 7]),
              ),
            ),
          ),
          Expanded(
            child: GridView.count(
              crossAxisCount: 3, // ~2 cm targets: small fingers, not 28 tiny buttons
              padding: const EdgeInsets.all(12),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              children: [
                for (var i = 0; i < _letters.length; i++)
                  Bouncy(
                    onDown: () => _hit(i),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _bright[i % 7],
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: Text(
                        _letters[i].$1,
                        style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w900, color: Colors.white),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- numbers
const _digits = ['١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩', '١٠'];
const _numberWords = ['واحِد', 'اِثنان', 'ثَلاثة', 'أربَعة', 'خَمسة', 'سِتّة', 'سَبعة', 'ثَمانية', 'تِسعة', 'عَشَرة'];

class NumbersScreen extends StatefulWidget {
  const NumbersScreen({super.key});
  @override
  State<NumbersScreen> createState() => _NumbersScreenState();
}

class _NumbersScreenState extends State<NumbersScreen> {
  int _n = 0; // 0 = nothing chosen yet
  int _taps = 0;

  void _hit(int n) {
    blip(n - 1);
    setState(() {
      _n = n;
      _taps++;
    });
    Device.instance.speak(_numberWords[n - 1]);
  }

  @override
  Widget build(BuildContext context) {
    return ActivityShell(
      bg: const Color(0xFFE3F2FD),
      child: Column(
        children: [
          Text(
            _n == 0 ? '' : _digits[_n - 1],
            style: const TextStyle(fontSize: 72, fontWeight: FontWeight.w900, color: Color(0xFF1565C0)),
          ),
          // n stars pop in one after another, so counting is something you can see.
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                key: ValueKey(_taps),
                alignment: WrapAlignment.center,
                runAlignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var k = 0; k < _n; k++)
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: Duration(milliseconds: 300 + 120 * k),
                      curve: Interval(k / (_n + 1), 1, curve: Curves.elasticOut),
                      builder: (_, v, c) => Transform.scale(scale: v, child: c),
                      child: const SizedBox(width: 64, height: 64, child: TileArt('star')),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
            child: Column(
              children: [
                for (var row = 0; row < 2; row++)
                  Row(
                    children: [
                      for (var c = 1; c <= 5; c++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(5),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: Bouncy(
                                onDown: () => _hit(row * 5 + c),
                                child: Container(
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _bright[(row * 5 + c) % 7],
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 3),
                                  ),
                                  child: Text(
                                    _digits[row * 5 + c - 1],
                                    style: const TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- colours
const _colours = [
  (Color(0xFFE53935), 'أحمَر'),
  (Color(0xFF1E88E5), 'أزرَق'),
  (Color(0xFFFDD835), 'أصفَر'),
  (Color(0xFF43A047), 'أخضَر'),
  (Color(0xFFFB8C00), 'بُرتُقالي'),
  (Color(0xFF8E24AA), 'بَنَفسَجي'),
  (Color(0xFFF06292), 'وَردي'),
  (Color(0xFF6D4C41), 'بُنّي'),
  (Color(0xFF212121), 'أسوَد'),
  (Color(0xFFFFFFFF), 'أبيَض'),
];

class ColoursScreen extends StatefulWidget {
  const ColoursScreen({super.key});
  @override
  State<ColoursScreen> createState() => _ColoursScreenState();
}

class _ColoursScreenState extends State<ColoursScreen> {
  int? _sel;
  int _taps = 0;
  final _rnd = Random();
  Offset _splashAt = const Offset(0.5, 0.5);

  void _hit(int i) {
    blip(i, ms: 260); // each colour has its own note
    setState(() {
      _sel = i;
      _taps++;
      _splashAt = Offset(0.2 + _rnd.nextDouble() * 0.6, 0.2 + _rnd.nextDouble() * 0.5);
    });
    Device.instance.speak(_colours[i].$2);
  }

  @override
  Widget build(BuildContext context) {
    final bg = _sel == null ? const Color(0xFFF3E5F5) : Color.lerp(_colours[_sel!].$1, Colors.white, 0.6)!;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      color: bg,
      child: ActivityShell(
        bg: Colors.transparent,
        child: Column(
          children: [
            // A splash of the chosen colour that bursts out from somewhere new each time.
            SizedBox(
              height: 160,
              child: LayoutBuilder(
                builder: (context, box) => Stack(
                  children: [
                    if (_sel != null)
                      Positioned(
                        left: _splashAt.dx * box.maxWidth - 70,
                        top: 10,
                        child: _Stage(
                          token: _taps,
                          child: Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              color: _colours[_sel!].$1,
                              shape: BoxShape.circle,
                              border: Border.all(color: ink, width: 4),
                            ),
                            alignment: Alignment.center,
                            child: const SizedBox(width: 100, height: 100, child: _Smile()),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                padding: const EdgeInsets.all(14),
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 1.6,
                children: [
                  for (var i = 0; i < _colours.length; i++)
                    Bouncy(
                      onDown: () => _hit(i),
                      child: Container(
                        decoration: BoxDecoration(
                          color: _colours[i].$1,
                          borderRadius: BorderRadius.circular(40),
                          border: Border.all(color: ink, width: 4),
                        ),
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
}

class _Smile extends StatelessWidget {
  const _Smile();
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _SmilePainter());
}

class _SmilePainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = ink;
    c.drawCircle(Offset(s.width * 0.35, s.height * 0.4), s.width * 0.07, p);
    c.drawCircle(Offset(s.width * 0.65, s.height * 0.4), s.width * 0.07, p);
    c.drawArc(
      Rect.fromLTWH(s.width * 0.3, s.height * 0.4, s.width * 0.4, s.height * 0.3),
      0.2,
      pi - 0.4,
      false,
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_) => false;
}
