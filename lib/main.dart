import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/menu_screen.dart';
import 'services/audio.dart';
import 'services/leaderboard.dart';
import 'services/storage.dart';
import 'services/tilt.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await Store.init();
  await applyOrientation();
  await Leaderboard.init();
  await Music.instance.init();
  runApp(const AstrosporeApp());
}

class AstrosporeApp extends StatelessWidget {
  const AstrosporeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Astrospore',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3FB6FF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      // Browsers allow audio only after a user gesture: retry music on every touch.
      builder: (context, child) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => Music.instance.retry(),
        child: child,
      ),
      home: const MenuScreen(),
    );
  }
}
