import 'package:flutter/material.dart';

import '../art.dart';
import '../child/child_home.dart';
import '../platform/device.dart';
import '../session.dart';
import '../store.dart';
import 'contacts_screen.dart';
import 'pin_guide.dart';

/// What the parent sees when they open the app: one path of setup steps,
/// then a big start button. The child never lands here during a session.
class ParentHome extends StatefulWidget {
  const ParentHome({super.key});
  @override
  State<ParentHome> createState() => _ParentHomeState();
}

class _ParentHomeState extends State<ParentHome> with WidgetsBindingObserver {
  bool _dnd = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    // First launch: walk the parent through pinning before anything else.
    if (Store.I.pinningReady == null && Device.instance.isReal) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _open(const PinGuide()));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Coming back from Android Settings: re-check Do Not Disturb.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final dnd = await Device.instance.dndOn();
    if (mounted) setState(() => _dnd = dnd);
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    _refresh();
  }

  Future<void> _start() async {
    await Session.I.start();
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChildHome()));
  }

  @override
  Widget build(BuildContext context) {
    final contacts = Store.I.contacts;
    final real = Device.instance.isReal;
    final pinned = Store.I.pinningReady == true;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4FB),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          // ---- header ----
          Container(
            padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 24, 24, 28),
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFF8EC5FC), Color(0xFFE0C3FC)]),
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
            ),
            child: Row(
              children: [
                Container(
                  width: 72,
                  height: 72,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tiles['call']!.bg,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white, width: 3),
                  ),
                  child: const TileArt('call'),
                ),
                const SizedBox(width: 16),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'جوّالي',
                      style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white),
                    ),
                    Text('هاتف طفلك الأول', style: TextStyle(fontSize: 16, color: Colors.white)),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ---- setup, in order ----
                const Text('جهّز الهاتف', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Card(
                  child: Column(
                    children: [
                      _Step(
                        n: 1,
                        done: contacts.isNotEmpty,
                        title: 'سجّل صوتك',
                        subtitle: contacts.isEmpty
                            ? 'يسمعه طفلك عندما «يتصل» بك'
                            : contacts.map((c) => c.name).join('، '),
                        onTap: () => _open(const ContactsScreen()),
                      ),
                      if (real) ...[
                        const Divider(height: 1),
                        _Step(
                          n: 2,
                          done: pinned,
                          title: 'ثبّت الشاشة',
                          subtitle: pinned ? 'لا يخرج الطفل إلا برمز هاتفك' : 'دقيقة واحدة، ويبقى طفلك داخل التطبيق',
                          onTap: () => _open(const PinGuide()),
                        ),
                        const Divider(height: 1),
                        _Step(
                          n: 3,
                          done: _dnd,
                          title: 'شغّل «عدم الإزعاج»',
                          subtitle: _dnd ? 'لن تقاطع مكالمة أو إشعار حقيقي اللعب' : 'حتى لا تقاطع مكالمة حقيقية اللعب',
                          onTap: Device.instance.openDndSettings,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // ---- start ----
                const Text('مدة اللعب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in [5, 10, 15, 20, 30])
                      ChoiceChip(
                        label: Text('$m دقيقة'),
                        selected: Store.I.minutes == m,
                        onSelected: (_) => setState(() => Store.I.minutes = m),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                  onPressed: _start,
                  icon: const Icon(Icons.child_care_rounded, size: 30),
                  label: const Text('ابدأ وأعطِ الهاتف لطفلك'),
                ),
                const SizedBox(height: 10),
                Text(
                  !real
                      ? 'يفتح بملء الشاشة. تنتهي الجلسة وحدها بعد ${Store.I.minutes} دقيقة.'
                      : pinned
                      ? 'سيسألك أندرويد «تثبيت التطبيق؟» فاضغط «تثبيت». بعد ${Store.I.minutes} دقيقة تنتهي الجلسة وحدها، '
                            'ويبقى الهاتف مثبّتاً حتى تدخل رمزك.'
                      : 'بدون تثبيت يستطيع الطفل الخروج بزر الرئيسية. تنتهي الجلسة وحدها بعد ${Store.I.minutes} دقيقة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey.shade700, height: 1.5),
                ),
                const SizedBox(height: 24),
                TextButton.icon(
                  onPressed: () {
                    Store.I.layout = List.of(Store.defaultLayout);
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(const SnackBar(content: Text('عادت الأيقونات إلى ترتيبها الأصلي')));
                  },
                  icon: const Icon(Icons.grid_view_rounded),
                  label: const Text('أعِد ترتيب الأيقونات الأصلي'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.n, required this.done, required this.title, required this.subtitle, required this.onTap});
  final int n;
  final bool done;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    leading: CircleAvatar(
      backgroundColor: done ? const Color(0xFF43A047) : Colors.deepPurple.shade50,
      child: done
          ? const Icon(Icons.check_rounded, color: Colors.white)
          : Text(
              '$n',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepPurple),
            ),
    ),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_left),
    onTap: onTap,
  );
}
