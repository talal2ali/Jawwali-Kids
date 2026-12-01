import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A parent-recorded contact: a name, a cartoon face and a voice clip.
class Contact {
  Contact({required this.id, required this.name, required this.face, required this.audioPath});
  final String id;
  final String name;
  final int face; // index into faces in art.dart
  final String audioPath;

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'face': face, 'audio': audioPath};
  factory Contact.fromJson(Map<String, dynamic> j) =>
      Contact(id: j['id'], name: j['name'], face: j['face'], audioPath: j['audio']);
}

/// All app state that survives a restart. Kept local; nothing leaves the phone.
class Store {
  Store._(this._p);
  static late Store I;
  final SharedPreferences _p;

  static const defaultLayout = [
    'call', 'letters', 'numbers', 'colours', 'star', 'car', //  page 1
    'cat', 'drum', 'balloon', 'sun', 'fish', 'ball', //          page 2
  ];

  static Future<void> load() async => I = Store._(await SharedPreferences.getInstance());

  /// The child's own arrangement of tiles.
  List<String> get layout {
    final saved = _p.getStringList('layout');
    if (saved == null || saved.length != defaultLayout.length || !saved.toSet().containsAll(defaultLayout)) {
      return List.of(defaultLayout);
    }
    return saved;
  }

  set layout(List<String> v) => _p.setStringList('layout', v);

  int get minutes => _p.getInt('minutes') ?? 15;
  set minutes(int v) => _p.setInt('minutes', v);

  /// Parent has finished (true) or skipped (false) the pinning guide; null = never seen.
  bool? get pinningReady => _p.getBool('pinningReady');
  set pinningReady(bool? v) => v == null ? _p.remove('pinningReady') : _p.setBool('pinningReady', v);

  List<Contact> get contacts {
    final raw = _p.getString('contacts');
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => Contact.fromJson(e)).toList();
  }

  set contacts(List<Contact> v) => _p.setString('contacts', jsonEncode(v.map((c) => c.toJson()).toList()));
}
