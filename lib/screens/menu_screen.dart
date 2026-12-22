import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/defs.dart';
import '../game/painter.dart';
import '../services/audio.dart';
import '../ui/widgets.dart';
import 'help_screen.dart';
import 'leaderboard_screen.dart';
import 'levels_screen.dart';
import 'medals_screen.dart';
import 'settings_screen.dart';
import 'survival_screen.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  void _go(BuildContext context, Widget w) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SpaceBackground(
        child: LayoutBuilder(builder: (context, c) {
          final title = Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 120, width: 260, child: _TitleArt()),
            const FittedBox(
              child: Text('ASTROSPORE',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 4,
                      shadows: [Shadow(blurRadius: 16, color: Color(0xFF3FB6FF))])),
            ),
            const Text('Inclina. Spara. Sopravvivi.',
                style: TextStyle(color: Colors.white60, fontSize: 15)),
          ]);
          final buttons = Column(mainAxisSize: MainAxisSize.min, children: [
            MenuButton('Campagna', Icons.rocket_launch, () => _go(context, const LevelsScreen())),
            MenuButton('Sopravvivenza', Icons.all_inclusive, () => _go(context, const SurvivalScreen()),
                color: const Color(0xFFFF6BD5)),
            MenuButton('Medaglie', Icons.military_tech, () => _go(context, const MedalsScreen()),
                color: const Color(0xFFFFD84D)),
            MenuButton('Classifica', Icons.leaderboard, () => _go(context, const LeaderboardScreen()),
                color: const Color(0xFF5BE35B)),
            MenuButton('Impostazioni', Icons.tune, () => _go(context, const SettingsScreen()),
                color: Colors.white54),
            MenuButton('Come si gioca', Icons.help_outline, () => _go(context, const HelpScreen()),
                color: Colors.white54),
          ]);
          if (c.maxWidth > c.maxHeight) {
            return Row(children: [
              Expanded(child: Center(child: title)),
              Expanded(child: Center(child: SingleChildScrollView(child: buttons))),
            ]);
          }
          return Center(
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                title,
                const SizedBox(height: 24),
                buttons,
              ]),
            ),
          );
        }),
      ),
    );
  }
}

class _TitleArt extends StatefulWidget {
  const _TitleArt();
  @override
  State<_TitleArt> createState() => _TitleArtState();
}

class _TitleArtState extends State<_TitleArt> with SingleTickerProviderStateMixin {
  late final Ticker _t;
  final _time = ValueNotifier(0.0);
  @override
  void initState() {
    super.initState();
    Music.instance.play(Track.menu);
    _t = createTicker((d) => _time.value = d.inMicroseconds / 1e6)..start();
  }

  @override
  void dispose() {
    _t.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _ArtPainter(_time));
}

class _ArtPainter extends CustomPainter {
  final ValueNotifier<double> time;
  _ArtPainter(this.time) : super(repaint: time);
  @override
  void paint(Canvas c, Size s) {
    final t = time.value;
    paintAstronaut(c, s.width * 0.25, s.height - 4, 1, t * 6);
    for (var i = 0; i < 3; i++) {
      final x = s.width * (0.5 + i * 0.17);
      final y = s.height * 0.55 - (sin(t * 2.2 + i * 1.3)).abs() * 40;
      paintSpore(c, x, y, 14.0 + i * 5, kSporeColor[i + 1], t, i * 0.3,
          lookAt: Offset(s.width * 0.25, s.height));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
