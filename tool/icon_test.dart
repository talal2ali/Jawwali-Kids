// Renders the app icon from the in-app art. Not a real test; run with:
//   flutter test tool/icon_test.dart
// then: python3 tool/make_icons.py
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jawwali_kids/art.dart';

Future<void> _render(String path, double size, {required bool background, double artScale = 0.62}) async {
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  if (background) {
    c.drawRect(Rect.fromLTWH(0, 0, size, size), Paint()..color = tiles['call']!.bg);
  }
  final art = size * artScale;
  c.save();
  c.translate((size - art) / 2, (size - art) / 2);
  TileIconPainter('call').paint(c, Size(art, art));
  c.restore();
  final img = await rec.endRecording().toImage(size.toInt(), size.toInt());
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test('render icon', () async {
    Directory('build/icon').createSync(recursive: true);
    await _render('build/icon/full.png', 1024, background: true);
    // Adaptive-icon foreground: art inside the 66% safe zone of a 108dp canvas.
    await _render('build/icon/foreground.png', 1024, background: false, artScale: 0.5);
  });
}
