import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'parent/parent_home.dart';
import 'session.dart';
import 'store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.load();
  runApp(const JawwaliApp());
}

class JawwaliApp extends StatelessWidget {
  const JawwaliApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'جوّالي',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      // Arabic, right-to-left, everywhere.
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(colorSchemeSeed: Colors.deepPurple, useMaterial3: true, fontFamily: 'Tajawal'),
      home: const ParentHome(),
    );
  }
}
