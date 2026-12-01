import 'dart:math';

import 'package:flutter/material.dart';

/// A small sum written in words: trivial for an adult, a wall for a toddler.
/// Used only where pinning is not active; when pinned, the device PIN is the gate.
Future<bool> showParentGate(BuildContext context) async {
  const words = ['', 'واحد', 'اثنان', 'ثلاثة', 'أربعة', 'خمسة', 'ستة', 'سبعة', 'ثمانية', 'تسعة'];
  final r = Random();
  final a = 2 + r.nextInt(5), b = 2 + r.nextInt(4);
  final answer = a + b;
  final options = {answer, answer + 1 + r.nextInt(2), answer - 1 - r.nextInt(2)}.toList()..shuffle(r);
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('للوالدين فقط'),
      content: Text('كم يساوي ${words[a]} زائد ${words[b]}؟', style: const TextStyle(fontSize: 20)),
      actions: [
        for (final o in options)
          FilledButton(
            onPressed: () => Navigator.pop(ctx, o == answer),
            child: Text('$o', style: const TextStyle(fontSize: 20)),
          ),
      ],
    ),
  );
  return ok ?? false;
}

/// While pinned, the device PIN is the only way out. Explain the gesture.
Future<void> showUnpinHelp(BuildContext context) => showDialog(
  context: context,
  builder: (_) => const AlertDialog(
    title: Text('للخروج'),
    content: Text(
      'الهاتف مثبّت على التطبيق. لإلغاء التثبيت:\n'
      '• بالأزرار: اضغط مطوّلاً على زرّي الرجوع والتطبيقات الأخيرة معاً.\n'
      '• بالإيماءات: اسحب من أسفل الشاشة للأعلى وأبقِ إصبعك.\n'
      'ثم أدخل رمز قفل هاتفك.',
      style: TextStyle(height: 1.6),
    ),
  ),
);
