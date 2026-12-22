import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../game/defs.dart';
import '../game/painter.dart';

/// Animated starry background used by every menu screen.
class SpaceBackground extends StatefulWidget {
  final Widget child;
  final WorldDef? world;
  const SpaceBackground({super.key, required this.child, this.world});

  @override
  State<SpaceBackground> createState() => _SpaceBackgroundState();
}

class _SpaceBackgroundState extends State<SpaceBackground>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _time = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((d) => _time.value = d.inMicroseconds / 1e6)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _time.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      Positioned.fill(
        child: CustomPaint(
          painter: _SkyPainter(widget.world ?? kWorlds.first, _time),
        ),
      ),
      Positioned.fill(child: SafeArea(child: widget.child)),
    ]);
  }
}

class _SkyPainter extends CustomPainter {
  final WorldDef world;
  final ValueNotifier<double> time;
  _SkyPainter(this.world, this.time) : super(repaint: time);

  @override
  void paint(Canvas canvas, Size size) => paintSky(canvas, world, time.value, size: size);

  @override
  bool shouldRepaint(covariant _SkyPainter old) => old.world != world;
}

class MenuButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final Color color;
  const MenuButton(this.label, this.icon, this.onTap,
      {super.key, this.color = const Color(0xFF3FB6FF)});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: SizedBox(
        width: 260,
        height: 52,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: color.withValues(alpha: 0.22),
            foregroundColor: Colors.white,
            iconColor: Colors.white,
            side: BorderSide(color: color.withValues(alpha: 0.8), width: 1.5),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          onPressed: onTap,
          icon: Icon(icon),
          label: Text(label),
        ),
      ),
    );
  }
}

class ScreenScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  final WorldDef? world;
  const ScreenScaffold({super.key, required this.title, required this.child, this.world});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SpaceBackground(
        world: world,
        child: Column(children: [
          Row(children: [
            IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
            ),
          ]),
          Expanded(child: child),
        ]),
      ),
    );
  }
}

class Stars extends StatelessWidget {
  final int count;
  final double size;
  const Stars(this.count, {super.key, this.size = 14});
  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Icon(i < count ? Icons.star_rounded : Icons.star_outline_rounded,
                size: size, color: i < count ? const Color(0xFFFFD84D) : Colors.white38),
        ],
      );
}

const kMedalInfo = {
  'combo': ('Medaglia della Destrezza', 'Colpisci 3 o più spore con un solo colpo.', Icons.auto_awesome),
  'brave': ('Medaglia del Coraggio', 'Colpisci una spora quando è proprio sopra di te.', Icons.shield_moon),
  'accuracy': ('Medaglia della Precisione', 'Completa un livello senza mancare un colpo (min. 4).', Icons.gps_fixed),
};
