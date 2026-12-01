import 'dart:async';

import 'package:flutter/material.dart';

import '../art.dart';
import '../platform/device.dart';
import '../store.dart';

const maxContacts = 6;
const maxSeconds = 10;

/// The parent records short voice messages that play when the child "calls".
class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});
  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  List<Contact> _contacts = Store.I.contacts;

  void _save(List<Contact> v) {
    Store.I.contacts = v;
    setState(() => _contacts = v);
  }

  Future<void> _add() async {
    final c = await showModalBottomSheet<Contact>(
      context: context,
      isScrollControlled: true,
      builder: (_) => RecordSheet(suggestedFace: _contacts.length % faceNames.length),
    );
    if (c != null) _save([..._contacts, c]);
  }

  Future<void> _delete(Contact c) async {
    await Device.instance.deleteFile(c.audioPath);
    _save(_contacts.where((x) => x.id != c.id).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('أصوات المكالمات')),
      floatingActionButton: _contacts.length < maxContacts
          ? FloatingActionButton.extended(onPressed: _add, icon: const Icon(Icons.mic), label: const Text('سجّل صوتاً'))
          : null,
      body: _contacts.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'سجّل عشر ثوانٍ بصوتك، مثلاً:\n«مرحبا يا حبيبي! ماما تحبك كثيراً!»\n\nعندما يضغط طفلك على «اتصال» يرنّ الهاتف ثم يسمع صوتك.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, height: 1.6),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                for (final c in _contacts)
                  Card(
                    child: ListTile(
                      leading: SizedBox(width: 52, height: 52, child: FaceArt(c.face)),
                      title: Text(c.name, style: const TextStyle(fontSize: 20)),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.play_arrow_rounded),
                            onPressed: () => Device.instance.play(c.audioPath),
                          ),
                          IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _delete(c)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Pick a name and face, record up to ten seconds, listen back, save.
class RecordSheet extends StatefulWidget {
  const RecordSheet({super.key, required this.suggestedFace});
  final int suggestedFace;
  @override
  State<RecordSheet> createState() => _RecordSheetState();
}

class _RecordSheetState extends State<RecordSheet> {
  late int _face = widget.suggestedFace;
  late final _name = TextEditingController(text: faceNames[widget.suggestedFace]);
  final _id = DateTime.now().millisecondsSinceEpoch.toString();
  String? _path;
  bool _recording = false;
  int _elapsed = 0;
  Timer? _timer;

  Future<void> _toggle() async {
    if (_recording) return _stop();
    if (!await Device.instance.ensureMicPermission()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('نحتاج إذن الميكروفون لتسجيل صوتك.')));
      }
      return;
    }
    final path = await Device.instance.startRecording(_id);
    setState(() {
      _path = path;
      _recording = true;
      _elapsed = 0;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _elapsed++);
      if (_elapsed >= maxSeconds) _stop();
    });
  }

  Future<void> _stop() async {
    _timer?.cancel();
    await Device.instance.stopRecording();
    setState(() => _recording = false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_recording) Device.instance.stopRecording();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = _path != null && !_recording;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var f = 0; f < faceNames.length; f++)
                GestureDetector(
                  onTap: () => setState(() {
                    if (_name.text == faceNames[_face]) _name.text = faceNames[f];
                    _face = f;
                  }),
                  child: Container(
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: f == _face ? Colors.deepPurple : Colors.transparent, width: 3),
                    ),
                    child: FaceArt(f),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'الاسم الذي يراه الطفل'),
          ),
          const SizedBox(height: 20),
          Center(
            child: GestureDetector(
              onTap: _toggle,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 110,
                    height: 110,
                    child: CircularProgressIndicator(value: _recording ? _elapsed / maxSeconds : 0, strokeWidth: 8),
                  ),
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: _recording ? Colors.red : Colors.deepPurple,
                    child: Icon(_recording ? Icons.stop_rounded : Icons.mic_rounded, size: 44, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _recording
                ? 'يسجّل... ${maxSeconds - _elapsed}'
                : (done ? 'تم. استمع ثم احفظ.' : 'اضغط وتكلّم (١٠ ثوانٍ كحد أقصى)'),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: done ? () => Device.instance.play(_path!) : null,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('استمع'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: done && _name.text.trim().isNotEmpty
                      ? () => Navigator.pop(
                          context,
                          Contact(id: _id, name: _name.text.trim(), face: _face, audioPath: _path!),
                        )
                      : null,
                  child: const Text('احفظ'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
