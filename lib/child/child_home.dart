import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../art.dart';
import '../parent/parent_gate.dart';
import '../platform/device.dart';
import '../session.dart';
import '../store.dart';
import 'activities.dart';
import 'bouncy.dart';
import 'call.dart';

const perPage = 6; // 2 columns x 3 rows: big targets for small fingers

/// The child's own phone: two pages of cartoon tiles they can rearrange.
class ChildHome extends StatefulWidget {
  const ChildHome({super.key});
  @override
  State<ChildHome> createState() => _ChildHomeState();
}

class _ChildHomeState extends State<ChildHome> {
  final _pager = PageController();
  late final List<String> _layout = Store.I.layout;
  int _page = 0;
  bool _dragging = false;
  Timer? _edgeTimer;

  void _swap(int a, int b) {
    if (a == b) return;
    setState(() {
      final t = _layout[a];
      _layout[a] = _layout[b];
      _layout[b] = t;
    });
    Store.I.layout = _layout; // the layout belongs to the child and persists
    melody([2, 4]);
  }

  void _flipSoon() {
    _edgeTimer ??= Timer(const Duration(milliseconds: 450), () {
      _edgeTimer = null;
      _pager.animateToPage(1 - _page, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
    });
  }

  void _cancelFlip() {
    _edgeTimer?.cancel();
    _edgeTimer = null;
  }

  void _open(String id) {
    final Widget? screen = switch (id) {
      'call' => const CallPicker(),
      'letters' => const LettersScreen(),
      'numbers' => const NumbersScreen(),
      'colours' => const ColoursScreen(),
      _ => null,
    };
    if (screen != null) Navigator.of(context).push(_zoomRoute(screen));
  }

  @override
  void dispose() {
    _cancelFlip();
    _pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false, // back does nothing on the home screen
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF8EC5FC), Color(0xFFE0C3FC)],
            ),
          ),
          child: SafeArea(
            child: Stack(
              children: [
                Column(
                  children: [
                    const _TopBar(),
                    Expanded(
                      child: PageView(
                        controller: _pager,
                        onPageChanged: (p) {
                          setState(() => _page = p);
                          blip(p == 0 ? 0 : 4, ms: 90);
                        },
                        children: [for (var p = 0; p < 2; p++) _buildPage(p)],
                      ),
                    ),
                    _Dots(page: _page),
                    const SizedBox(height: 14),
                  ],
                ),
                // While a tile is being dragged, resting on either edge flips the page.
                if (_dragging) ...[
                  Positioned(left: 0, top: 60, bottom: 40, width: 36, child: _edge()),
                  Positioned(right: 0, top: 60, bottom: 40, width: 36, child: _edge()),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _edge() => DragTarget<int>(
    onWillAcceptWithDetails: (_) {
      _flipSoon();
      return false;
    },
    onLeave: (_) => _cancelFlip(),
    builder: (_, _, _) => Container(color: Colors.white.withValues(alpha: 0.15)),
  );

  Widget _buildPage(int p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Column(
        children: [
          for (var r = 0; r < 3; r++)
            Expanded(
              child: Row(
                children: [for (var col = 0; col < 2; col++) Expanded(child: _slot(p * perPage + r * 2 + col))],
              ),
            ),
        ],
      ),
    );
  }

  Widget _slot(int i) {
    final id = _layout[i];
    return DragTarget<int>(
      onAcceptWithDetails: (d) => _swap(d.data, i),
      builder: (context, candidates, _) {
        final hovering = candidates.isNotEmpty;
        return AnimatedScale(
          scale: hovering ? 1.08 : 1,
          duration: const Duration(milliseconds: 150),
          child: LayoutBuilder(
            builder: (context, box) {
              final tile = _Tile(id: id, onOpen: () => _open(id));
              return LongPressDraggable<int>(
                data: i,
                delay: const Duration(milliseconds: 300),
                onDragStarted: () {
                  setState(() => _dragging = true);
                  blip(6, ms: 80);
                },
                onDragEnd: (_) {
                  _cancelFlip();
                  setState(() => _dragging = false);
                },
                feedback: SizedBox(
                  width: box.maxWidth * 1.1,
                  height: box.maxHeight * 1.1,
                  child: Material(
                    color: Colors.transparent,
                    child: _Tile(id: id, lifted: true),
                  ),
                ),
                childWhenDragging: Opacity(opacity: 0.25, child: tile),
                child: tile,
              );
            },
          ),
        );
      },
    );
  }
}

/// One tile: a rounded square of cartoon art with its name underneath.
/// Activity tiles open; toy tiles wiggle, play a tune and say their name.
class _Tile extends StatefulWidget {
  const _Tile({required this.id, this.onOpen, this.lifted = false});
  final String id;
  final VoidCallback? onOpen;
  final bool lifted;
  @override
  State<_Tile> createState() => _TileState();
}

class _TileState extends State<_Tile> with SingleTickerProviderStateMixin {
  late final _wiggle = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  void _tap() {
    final info = tiles[widget.id]!;
    if (info.word == null) {
      widget.onOpen?.call();
      return;
    }
    _wiggle.forward(from: 0);
    final seed = widget.id.hashCode.abs();
    if (widget.id == 'drum') {
      for (var k = 0; k < 3; k++) {
        Future.delayed(Duration(milliseconds: 140 * k), () => Device.instance.tone(110 + 20.0 * k, 120));
      }
    } else {
      melody([seed % 5, seed % 5 + 2, seed % 5 + 4]);
    }
    Future.delayed(const Duration(milliseconds: 380), () => Device.instance.speak(info.word!));
  }

  @override
  void dispose() {
    _wiggle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final info = tiles[widget.id]!;
    final face = Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: info.bg,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: widget.lifted ? 0.35 : 0.18),
            blurRadius: widget.lifted ? 18 : 6,
            offset: Offset(0, widget.lifted ? 10 : 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(10),
      child: TileArt(widget.id),
    );
    final body = Column(
      children: [
        Expanded(
          child: AnimatedBuilder(
            animation: _wiggle,
            builder: (_, child) {
              final t = _wiggle.value;
              return Transform.rotate(
                angle: sin(t * pi * 6) * 0.18 * (1 - t),
                child: Transform.scale(scale: 1 + 0.25 * sin(t * pi), child: child),
              );
            },
            child: face,
          ),
        ),
        Text(
          info.label,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: Colors.white,
            shadows: [Shadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2))],
          ),
        ),
      ],
    );
    if (widget.lifted) return body;
    return Bouncy(onDown: () => blip(widget.id.length), onTap: _tap, child: body);
  }
}

/// Time left as a bar that drains. Holding it for 3 seconds is the parent's door.
class _TopBar extends StatefulWidget {
  const _TopBar();
  @override
  State<_TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<_TopBar> {
  Timer? _hold;

  void _parentDoor() {
    if (Session.I.pinned) {
      // Pinned: the device PIN is the password. Don't open a softer door here.
      showDialog(
        context: context,
        builder: (_) => const AlertDialog(
          title: Text('للخروج'),
          content: Text(
            'التطبيق مثبّت. اضغط مطوّلاً على زرّي الرجوع والتطبيقات الأخيرة معاً '
            '(أو اسحب للأعلى مع التثبيت في التنقل بالإيماءات)، ثم أدخل رمز PIN الخاص بهاتفك.',
          ),
        ),
      );
      return;
    }
    showParentGate(context).then((ok) {
      if (ok) Session.I.end(timeUp: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _hold = Timer(const Duration(seconds: 3), _parentDoor),
      onPointerUp: (_) => _hold?.cancel(),
      onPointerCancel: (_) => _hold?.cancel(),
      child: ListenableBuilder(
        listenable: Session.I,
        builder: (context, _) {
          final f = Session.I.fractionLeft.clamp(0.0, 1.0);
          final col = Color.lerp(const Color(0xFFFF7043), const Color(0xFF66BB6A), f)!;
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 10, 24, 6),
            child: Row(
              children: [
                const SizedBox(width: 30, height: 30, child: TileArt('sun')),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 18,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: AlignmentDirectional.centerStart,
                    child: FractionallySizedBox(
                      widthFactor: f,
                      child: Container(
                        decoration: BoxDecoration(color: col, borderRadius: BorderRadius.circular(9)),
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
}

class _Dots extends StatelessWidget {
  const _Dots({required this.page});
  final int page;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (var i = 0; i < 2; i++)
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 6),
          width: i == page ? 30 : 14,
          height: 14,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(7)),
        ),
    ],
  );
}

Route<void> _zoomRoute(Widget screen) => PageRouteBuilder(
  transitionDuration: const Duration(milliseconds: 280),
  pageBuilder: (_, _, _) => screen,
  transitionsBuilder: (_, a, _, child) => ScaleTransition(
    scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack).drive(Tween(begin: 0.6, end: 1.0)),
    child: FadeTransition(opacity: a, child: child),
  ),
);
