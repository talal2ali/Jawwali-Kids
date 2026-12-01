import 'package:flutter/material.dart';

import '../art.dart';
import '../platform/device.dart';
import '../child/child_home.dart';
import '../session.dart';
import '../store.dart';
import 'contacts_screen.dart';
import 'pin_guide.dart';

/// What the parent sees when they open the app. The child never lands here
/// during a session: the session ends on the goodbye screen behind a gate.
class ParentHome extends StatefulWidget {
  const ParentHome({super.key});
  @override
  State<ParentHome> createState() => _ParentHomeState();
}

class _ParentHomeState extends State<ParentHome> {
  @override
  void initState() {
    super.initState();
    // First launch: walk the parent through pinning before anything else.
    if (Store.I.pinningReady == null && Device.instance.isReal) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openGuide());
    }
  }

  Future<void> _openGuide() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PinGuide()));
    setState(() {});
  }

  Future<void> _start() async {
    await Session.I.start();
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChildHome()));
  }

  @override
  Widget build(BuildContext context) {
    final contacts = Store.I.contacts;
    final pinned = Store.I.pinningReady == true;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F4FB),
      appBar: AppBar(
        title: const Text('جوّالي', style: TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ---- start ----
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('مدة اللعب', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final m in [5, 10, 15, 20, 30])
                        ChoiceChip(
                          label: Text('$m دقيقة'),
                          selected: Store.I.minutes == m,
                          onSelected: (_) => setState(() => Store.I.minutes = m),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      textStyle: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    onPressed: _start,
                    icon: const Icon(Icons.child_care_rounded, size: 30),
                    label: const Text('ابدأ وأعطِ الهاتف لطفلك'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    !Device.instance.isReal
                        ? 'يفتح بملء الشاشة. تنتهي الجلسة وحدها بعد ${Store.I.minutes} دقيقة.'
                        : pinned
                        ? 'سيطلب النظام تأكيد التثبيت: اضغط «تثبيت». تنتهي الجلسة وحدها بعد ${Store.I.minutes} دقيقة.'
                        : 'التثبيت غير مفعّل: يستطيع الطفل الخروج بزر الرئيسية. تنتهي الجلسة وحدها بعد ${Store.I.minutes} دقيقة.',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          // ---- pinning (Android only; a browser has no such thing) ----
          if (Device.instance.isReal)
            Card(
              color: pinned ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: Icon(pinned ? Icons.lock_rounded : Icons.lock_open_rounded, size: 36),
                title: Text(pinned ? 'تثبيت الشاشة جاهز' : 'تثبيت الشاشة غير مفعّل'),
                subtitle: Text(
                  pinned
                      ? 'لن يخرج الطفل من التطبيق إلا برمز PIN هاتفك.'
                      : 'دقيقة واحدة تجعل الطفل لا يخرج من التطبيق. اضغط هنا.',
                ),
                trailing: const Icon(Icons.chevron_left),
                onTap: _openGuide,
              ),
            ),
          if (Device.instance.isReal) const SizedBox(height: 12),
          // ---- contacts ----
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: SizedBox(
                width: 48,
                height: 48,
                child: contacts.isEmpty ? const TileArt('call') : FaceArt(contacts.first.face),
              ),
              title: const Text('أصوات المكالمات'),
              subtitle: Text(
                contacts.isEmpty ? 'سجّل صوتك ليسمعه طفلك عندما «يتصل» بك.' : contacts.map((c) => c.name).join('، '),
              ),
              trailing: const Icon(Icons.chevron_left),
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ContactsScreen()));
                setState(() {});
              },
            ),
          ),
        ],
      ),
    );
  }
}
