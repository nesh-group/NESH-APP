import 'package:flutter/material.dart';
import 'app/routes.dart';
import 'app/theme.dart';
import 'core/firebase.dart';
import 'core/abroad.dart';
import 'core/lang.dart';
import 'core/location.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initFirebase();
  await Locations.restore();
  await Lang.load();
  runApp(const NeshApp());
  Abroad.check();
}

class NeshApp extends StatelessWidget {
  const NeshApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'NESH',
        debugShowCheckedModeBanner: false,
        theme: neshTheme(),
        initialRoute: Routes.home,
        routes: Routes.all,
      );
}
