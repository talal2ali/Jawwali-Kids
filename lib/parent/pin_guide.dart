import 'dart:async';

import 'package:flutter/material.dart';

import '../platform/device.dart';
import '../store.dart';

enum _Vendor { samsung, other }

/// Walks the parent through turning on Android screen pinning, one tap at a
/// time, with an animated picture of exactly where to press. Pinning is off by
/// default on stock Android and Samsung, so this is the make-or-break screen.
/// Skipping is always allowed: the app still works, just unpinned.
class PinGuide extends StatefulWidget {
  const PinGuide({super.key});
  @override
  State<PinGuide> createState() => _PinGuideState();
}

class _PinGuideState extends State<PinGuide> {
  final _pages = PageController();
  int _step = 0;
  _Vendor _vendor = _Vendor.other;

  @override
  void initState() {
    super.initState();
    Device.instance.manufacturer().then((m) {
      if (m.contains('samsung') && mounted) setState(() => _vendor = _Vendor.samsung);
    });
  }

  void _next() => _pages.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);

  void _skip() {
    Store.I.pinningReady = false;
    Navigator.of(context).pop();
  }

  void _done() {
    Store.I.pinningReady = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = _vendor == _Vendor.samsung;
    final steps = <Widget>[
      _intro(),
      _StepPage(
        number: 1,
        title: 'افتح إعدادات الأمان',
        body: s
            ? 'الإعدادات ← الأمان والخصوصية ← إعدادات أمان أخرى ← تثبيت التطبيق.\n'
                  'أسرع طريقة: اكتب «تثبيت» في بحث الإعدادات.'
            : 'الإعدادات ← الأمان والخصوصية ← المزيد من إعدادات الأمان ← تثبيت التطبيقات.\n'
                  'أسرع طريقة: اكتب «تثبيت» في بحث الإعدادات.',
        mock: _MockSettings(
          search: 'تثبيت',
          rows: [
            _Row(s ? 'تثبيت التطبيق' : 'تثبيت التطبيقات', s ? 'Pin app' : 'App pinning', highlight: true),
            const _Row('تثبيت الشاشة الرئيسية', 'Lock home screen layout'),
          ],
        ),
        action: FilledButton.icon(
          onPressed: Device.instance.openSecuritySettings,
          icon: const Icon(Icons.settings),
          label: const Text('افتح الإعدادات'),
        ),
        onNext: _next,
      ),
      _StepPage(
        number: 2,
        title: 'شغّل التثبيت',
        body: 'اضغط المفتاح في أعلى الصفحة حتى يصبح ملوّناً.',
        mock: _MockSettings(
          heading: s ? 'تثبيت التطبيق' : 'تثبيت التطبيقات',
          rows: [
            _Row('تشغيل', s ? 'On' : 'Use app pinning', toggle: true, highlight: true),
            const _Row('طلب رقم PIN قبل إلغاء التثبيت', 'Ask for PIN before unpinning', toggle: false, dim: true),
          ],
        ),
        onNext: _next,
      ),
      _StepPage(
        number: 3,
        title: 'اطلب رمز PIN عند الخروج',
        body:
            'شغّل المفتاح الثاني. هكذا يصبح رمز قفل هاتفك هو كلمة السر للخروج من التطبيق — '
            'لا كلمة سر جديدة تتذكّرها.',
        mock: _MockSettings(
          heading: s ? 'تثبيت التطبيق' : 'تثبيت التطبيقات',
          rows: [
            const _Row('تشغيل', 'On', toggle: true, staticOn: true),
            _Row('طلب رقم PIN قبل إلغاء التثبيت', 'Ask for PIN before unpinning', toggle: true, highlight: true),
          ],
        ),
        onNext: _next,
      ),
      _TestPage(
        onDone: _done,
        onSkip: _skip,
        backToPinStep: () =>
            _pages.animateToPage(3, duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('تثبيت الشاشة'),
        actions: [TextButton(onPressed: _skip, child: const Text('تخطَّ الآن'))],
      ),
      body: Column(
        children: [
          if (_step > 0 && _step < steps.length - 1)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<_Vendor>(
                segments: const [
                  ButtonSegment(value: _Vendor.samsung, label: Text('سامسونج')),
                  ButtonSegment(value: _Vendor.other, label: Text('بكسل وغيرها')),
                ],
                selected: {_vendor},
                onSelectionChanged: (v) => setState(() => _vendor = v.first),
              ),
            ),
          Expanded(
            child: PageView(controller: _pages, onPageChanged: (i) => setState(() => _step = i), children: steps),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < steps.length; i++)
                  Container(
                    margin: const EdgeInsets.all(4),
                    width: i == _step ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _step ? Colors.deepPurple : Colors.deepPurple.shade100,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _intro() => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      const Icon(Icons.lock_rounded, size: 80, color: Colors.deepPurple),
      const SizedBox(height: 16),
      const Text(
        'اجعل طفلك داخل التطبيق فقط',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 16),
      const Text(
        'أندرويد فيه ميزة اسمها «تثبيت الشاشة». عند تشغيلها لا يستطيع طفلك الخروج إلى تطبيقاتك أو '
        'رسائلك أو صورك. للخروج تحتاج رمز قفل هاتفك فقط.\n\n'
        'الميزة مطفأة في المصنع، وتشغيلها يأخذ دقيقة واحدة وثلاث ضغطات. نريك أين تضغط بالضبط.\n\n'
        'وعند انتهاء الوقت يُلغي التطبيق التثبيت بنفسه.',
        style: TextStyle(fontSize: 17, height: 1.6),
      ),
      const SizedBox(height: 24),
      FilledButton(
        style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
        onPressed: _next,
        child: const Text('لنبدأ', style: TextStyle(fontSize: 20)),
      ),
      const SizedBox(height: 8),
      TextButton(onPressed: _skip, child: const Text('ليس الآن — استخدم التطبيق بدون تثبيت')),
    ],
  );
}

class _StepPage extends StatelessWidget {
  const _StepPage({
    required this.number,
    required this.title,
    required this.body,
    required this.mock,
    required this.onNext,
    this.action,
  });
  final int number;
  final String title, body;
  final Widget mock;
  final Widget? action;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      Text(
        'الخطوة $number من ٣',
        style: const TextStyle(color: Colors.deepPurple, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 4),
      Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Text(body, style: const TextStyle(fontSize: 16, height: 1.6)),
      const SizedBox(height: 16),
      Center(child: mock),
      const SizedBox(height: 16),
      if (action != null) ...[action!, const SizedBox(height: 8)],
      OutlinedButton(onPressed: onNext, child: const Text('فعلت هذا ← التالي')),
    ],
  );
}

// ------------------------------------------------------------- the live test
enum _TestState { idle, waiting, pinned, askPin, failed, noPin }

/// Two checks, because pinning without the PIN option is no lock at all:
/// 1. the app can pin itself; 2. leaving asks for the phone's PIN.
class _TestPage extends StatefulWidget {
  const _TestPage({required this.onDone, required this.onSkip, required this.backToPinStep});
  final VoidCallback onDone, onSkip, backToPinStep;
  @override
  State<_TestPage> createState() => _TestPageState();
}

class _TestPageState extends State<_TestPage> {
  var _state = _TestState.idle;
  Timer? _poll;

  Future<void> _test() async {
    setState(() => _state = _TestState.waiting);
    await Device.instance.startPin();
    var tries = 0;
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(milliseconds: 500), (t) async {
      tries++;
      final pinned = await Device.instance.pinState() != PinState.none;
      if (!mounted) return t.cancel();
      if (_state == _TestState.waiting && pinned) {
        setState(() => _state = _TestState.pinned); // now ask the parent to try leaving
      } else if (_state == _TestState.pinned && !pinned) {
        t.cancel();
        setState(() => _state = _TestState.askPin);
      } else if (_state == _TestState.waiting && tries > 24) {
        t.cancel();
        setState(() => _state = _TestState.failed);
      }
    });
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      const Text('آخر شيء: جرّبه', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      if (_state == _TestState.idle || _state == _TestState.waiting) ...[
        const Text(
          'اضغط «جرّب». سيظهر سؤال من النظام «تثبيت التطبيق؟» — اضغط «تثبيت» أو «حسناً». '
          'سيظهر هذا السؤال في بداية كل جلسة، وهو من أندرويد وليس منّا.',
          style: TextStyle(fontSize: 16, height: 1.6),
        ),
        const SizedBox(height: 16),
        const Center(child: _MockDialog()),
        const SizedBox(height: 20),
      ],
      switch (_state) {
        _TestState.idle => FilledButton(
          onPressed: _test,
          child: const Text('جرّب', style: TextStyle(fontSize: 18)),
        ),
        _TestState.waiting => const Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 8),
            Text('بانتظار تأكيدك في نافذة النظام...', textAlign: TextAlign.center),
          ],
        ),
        _TestState.pinned => const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.lock_rounded, color: Colors.green, size: 56),
            Text(
              'التطبيق مثبّت الآن. جرّب الخروج كما سيحاول طفلك:',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 10),
            Text(
              '• بالأزرار: اضغط مطوّلاً على زرّي الرجوع والتطبيقات الأخيرة معاً.\n'
              '• بالإيماءات: اسحب من أسفل الشاشة للأعلى وأبقِ إصبعك.',
              style: TextStyle(fontSize: 16, height: 1.7),
            ),
          ],
        ),
        _TestState.askPin => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'هل طلب منك الهاتف رمز القفل عندما خرجت؟',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: widget.onDone, child: const Text('نعم، طلب الرمز — جاهز')),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => setState(() => _state = _TestState.noPin),
              child: const Text('لا، خرجت بدون رمز'),
            ),
          ],
        ),
        _TestState.noPin => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'إذن يستطيع طفلك الخروج بنفس الحركة. شغّل «طلب رقم PIN قبل إلغاء التثبيت» (الخطوة ٣)، ثم جرّب مرة أخرى.',
              style: TextStyle(fontSize: 16, color: Colors.deepOrange, height: 1.6),
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: widget.backToPinStep, child: const Text('ارجع للخطوة ٣')),
            TextButton(onPressed: () => setState(() => _state = _TestState.idle), child: const Text('جرّب مرة أخرى')),
          ],
        ),
        _TestState.failed => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'لم يتم التثبيت. غالباً مفتاح «تثبيت التطبيق» ما زال مطفأً (الخطوة ٢)، '
              'أو لم تضغط «تثبيت» في نافذة النظام.',
              style: TextStyle(fontSize: 16, color: Colors.deepOrange, height: 1.5),
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: _test, child: const Text('حاول مرة أخرى')),
            TextButton(onPressed: widget.onSkip, child: const Text('استخدم التطبيق بدون تثبيت')),
          ],
        ),
      },
    ],
  );
}

// ------------------------------------------------------------- mock pictures
/// A drawn picture of a settings screen with a pulsing hand on the row to press.
/// Drawn rather than screenshotted: one picture works for any phone language
/// and doesn't go stale with each Android release. Labels show Arabic + English.
class _Row {
  const _Row(this.ar, this.en, {this.toggle, this.highlight = false, this.dim = false, this.staticOn = false});
  final String ar, en;
  final bool? toggle; // null = plain row, otherwise a switch row
  final bool highlight, dim, staticOn;
}

class _MockSettings extends StatefulWidget {
  const _MockSettings({required this.rows, this.search, this.heading});
  final List<_Row> rows;
  final String? search;
  final String? heading;
  @override
  State<_MockSettings> createState() => _MockSettingsState();
}

class _MockSettingsState extends State<_MockSettings> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _PhoneFrame(
    child: AnimatedBuilder(
      animation: _a,
      builder: (_, _) {
        final t = _a.value;
        final pressed = t > 0.45; // the hand "taps" half-way through the loop
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.search != null)
              Container(
                margin: const EdgeInsets.all(10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(20)),
                child: Row(
                  children: [
                    const Icon(Icons.search, size: 18),
                    const SizedBox(width: 6),
                    // typed out letter by letter
                    Text(
                      widget.search!.substring(
                        0,
                        (widget.search!.length * (t / 0.35)).clamp(0, widget.search!.length).floor(),
                      ),
                    ),
                  ],
                ),
              ),
            if (widget.heading != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(widget.heading!, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            for (final r in widget.rows) _row(r, pressed, t),
          ],
        );
      },
    ),
  );

  Widget _row(_Row r, bool pressed, double t) {
    final on = r.staticOn || (r.highlight && pressed);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: r.highlight ? Colors.amber.withValues(alpha: 0.25 + 0.2 * (1 - t)) : Colors.transparent,
            border: r.highlight ? Border.all(color: Colors.amber.shade700, width: 2) : null,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Opacity(
            opacity: r.dim ? 0.45 : 1,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.ar, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                      Text(
                        r.en,
                        textDirection: TextDirection.ltr,
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                if (r.toggle != null) Switch(value: on, onChanged: null),
              ],
            ),
          ),
        ),
        if (r.highlight)
          PositionedDirectional(
            end: r.toggle != null ? 14 : 60,
            top: 22 + (pressed ? 0 : 10 * (1 - t / 0.45)),
            child: Icon(
              Icons.touch_app_rounded,
              size: 40,
              color: Colors.deepPurple.withValues(alpha: 0.9),
              shadows: const [Shadow(color: Colors.white, blurRadius: 6)],
            ),
          ),
      ],
    );
  }
}

class _MockDialog extends StatelessWidget {
  const _MockDialog();
  @override
  Widget build(BuildContext context) => _PhoneFrame(
    dark: true,
    child: Center(
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('تثبيت التطبيق؟', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            Text(
              'Pin app?',
              textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 6),
            Text('...', style: TextStyle(color: Colors.grey.shade500)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('إلغاء', style: TextStyle(color: Colors.grey.shade600)),
                const SizedBox(width: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.amber.shade700, width: 2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'تثبيت / Pin',
                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child, this.dark = false});
  final Widget child;
  final bool dark;
  @override
  Widget build(BuildContext context) => Container(
    width: 260,
    height: 230,
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(26)),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: ColoredBox(color: dark ? Colors.black54 : Colors.white, child: child),
    ),
  );
}
