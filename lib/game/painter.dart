import 'dart:math';

import 'package:flutter/material.dart';

import 'defs.dart';
import 'engine.dart';

/// Precomputed star positions shared by every painter.
final List<(double, double, double)> kStars = () {
  final r = Random(7);
  return [
    for (var i = 0; i < 90; i++)
      (r.nextDouble() * kW, r.nextDouble() * kH, 0.4 + r.nextDouble() * 1.4),
  ];
}();

void paintSky(Canvas c, WorldDef w, double t, {Size size = const Size(kW, kH)}) {
  final rect = Offset.zero & size;
  c.drawRect(
    rect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: w.sky,
      ).createShader(rect),
  );
  final sx = size.width / kW, sy = size.height / kH;
  final star = Paint();
  for (final (x, y, s) in kStars) {
    final tw = 0.55 + 0.45 * sin(t * 2 + x * 0.13 + y);
    star.color = Colors.white.withValues(alpha: 0.35 + 0.5 * tw);
    c.drawCircle(Offset(x * sx, y * sy), s, star);
  }
  // distant planet
  final pc = Offset(size.width * 0.78, size.height * 0.2);
  final pr = size.shortestSide * 0.16;
  c.drawCircle(
    pc,
    pr,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.4, -0.4),
        colors: [Color.lerp(w.planet, Colors.white, 0.35)!, w.planet, Color.lerp(w.planet, Colors.black, 0.6)!],
        stops: const [0, 0.55, 1],
      ).createShader(Rect.fromCircle(center: pc, radius: pr)),
  );
  c.drawOval(
    Rect.fromCenter(center: pc, width: pr * 3.0, height: pr * 0.5),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white.withValues(alpha: 0.18),
  );
}

void paintSpore(Canvas c, double x, double y, double r, Color color, double t,
    double seed, {double opacity = 1, Offset? lookAt, SporeKind kind = SporeKind.normal}) {
  final path = Path();
  const n = 18;
  for (var i = 0; i <= n; i++) {
    final a = i / n * pi * 2;
    final wob = 1 + 0.07 * sin(t * 5 + a * 3 + seed * 10) + 0.04 * sin(t * 3 - a * 5);
    final px = x + cos(a) * r * wob, py = y + sin(a) * r * wob * 0.94;
    if (i == 0) {
      path.moveTo(px, py);
    } else {
      path.lineTo(px, py);
    }
  }
  path.close();
  final rect = Rect.fromCircle(center: Offset(x, y), radius: r);
  c.drawPath(
    path,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.35, -0.45),
        colors: [
          Color.lerp(color, Colors.white, 0.45)!.withValues(alpha: opacity),
          color.withValues(alpha: opacity),
          Color.lerp(color, Colors.black, 0.45)!.withValues(alpha: opacity),
        ],
        stops: const [0, 0.6, 1],
      ).createShader(rect),
  );
  c.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = Color.lerp(color, Colors.black, 0.6)!.withValues(alpha: opacity),
  );
  // spots
  final spot = Paint()..color = Color.lerp(color, Colors.black, 0.25)!.withValues(alpha: 0.6 * opacity);
  c.drawCircle(Offset(x + r * 0.45, y + r * 0.35), r * 0.13, spot);
  c.drawCircle(Offset(x - r * 0.5, y + r * 0.45), r * 0.09, spot);
  if (kind == SporeKind.red) {
    c.drawCircle(Offset(x, y), r * 1.08,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.orangeAccent.withValues(alpha: 0.6 * opacity));
  }
  // eyes
  final look = lookAt == null
      ? Offset.zero
      : Offset((lookAt.dx - x).clamp(-1.0, 1.0), (lookAt.dy - y).sign * 0.6) * (r * 0.08);
  for (final ex in [-0.33, 0.33]) {
    final e = Offset(x + ex * r, y - r * 0.15);
    c.drawCircle(e, r * 0.24, Paint()..color = Colors.white.withValues(alpha: opacity));
    c.drawCircle(e + look, r * 0.12, Paint()..color = Colors.black.withValues(alpha: opacity));
  }
}

void paintAstronaut(Canvas c, double x, double floor, int facing, double walk,
    {Color suit = const Color(0xFFEDEFF5), Color visor = const Color(0xFF3FB6FF), double glow = 0}) {
  final base = floor;
  if (glow > 0) {
    c.drawCircle(Offset(x, base - 22), 34,
        Paint()
          ..color = Colors.redAccent.withValues(alpha: 0.35 * glow)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
  }
  final legSwing = sin(walk) * 4;
  final dark = Color.lerp(suit, Colors.black, 0.35)!;
  final suitP = Paint()..color = suit;
  // legs
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 9 + legSwing, base - 13, 7, 13), const Radius.circular(3)), Paint()..color = dark);
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 2 - legSwing, base - 13, 7, 13), const Radius.circular(3)), Paint()..color = dark);
  // backpack
  c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(x - facing * 13 - 5, base - 33, 10, 17), const Radius.circular(3)),
      Paint()..color = dark);
  // body
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 11, base - 32, 22, 21), const Radius.circular(7)), suitP);
  c.drawRect(Rect.fromLTWH(x - 5, base - 26, 10, 5), Paint()..color = const Color(0xFFFF7A3D));
  // helmet
  final hc = Offset(x, base - 37);
  c.drawCircle(hc, 11, suitP);
  final visorRect = Rect.fromCenter(center: hc + Offset(facing * 3.0, 0), width: 15, height: 11);
  c.drawRRect(
      RRect.fromRectAndRadius(visorRect, const Radius.circular(6)),
      Paint()
        ..shader = LinearGradient(colors: [visor, Color.lerp(visor, Colors.black, 0.5)!]).createShader(visorRect));
  c.drawCircle(hc + Offset(facing * 0.5 - 1, -2.5), 2, Paint()..color = Colors.white.withValues(alpha: 0.8));
  // antenna
  c.drawLine(hc + const Offset(0, -11), hc + Offset(-facing * 4.0, -17), Paint()..color = dark..strokeWidth = 1.5);
  c.drawCircle(hc + Offset(-facing * 4.0, -17), 2, Paint()..color = const Color(0xFFFF7A3D));
}

void paintCrystal(Canvas c, double x, double y, Color color, double t, {double alpha = 1}) {
  final bob = sin(t * 4) * 1.5;
  c.drawCircle(Offset(x, y + bob), 12,
      Paint()
        ..color = color.withValues(alpha: 0.35 * alpha)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
  final p = Path()
    ..moveTo(x, y - 10 + bob)
    ..lineTo(x + 7, y + bob)
    ..lineTo(x, y + 9 + bob)
    ..lineTo(x - 7, y + bob)
    ..close();
  c.drawPath(p, Paint()..color = color.withValues(alpha: alpha));
  c.drawPath(
      Path()
        ..moveTo(x, y - 10 + bob)
        ..lineTo(x + 7, y + bob)
        ..lineTo(x, y + bob)
        ..close(),
      Paint()..color = Colors.white.withValues(alpha: 0.45 * alpha));
}

/// Font for canvas text; null uses the platform default (set by tool scripts).
String? painterFontFamily;

class GamePainter extends CustomPainter {
  final GameSession g;
  final double time;
  GamePainter(this.g, this.time, Listenable repaint) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = min(size.width / g.w, size.height / kH);
    final ox = (size.width - g.w * scale) / 2, oy = (size.height - kH * scale) / 2;
    canvas.drawRect(Offset.zero & size, Paint()..color = g.world.sky.first);
    canvas.save();
    var sx = 0.0, sy = 0.0;
    if (g.shakeFx > 0) {
      final r = Random((time * 1000).toInt());
      sx = (r.nextDouble() - 0.5) * 8 * g.shakeFx;
      sy = (r.nextDouble() - 0.5) * 8 * g.shakeFx;
    }
    canvas.translate(ox + sx * scale, oy + sy * scale);
    canvas.scale(scale);
    canvas.clipRect(Rect.fromLTWH(0, 0, g.w, kH));

    paintSky(canvas, g.world, time, size: Size(g.w, kH));
    _paintGround(canvas);
    _paintHazardsBack(canvas);

    for (final t in g.tanks) {
      _paintTank(canvas, t);
    }
    for (final p in g.powers) {
      final info = kPowers[p.kind]!;
      final alpha = p.onFloor && p.ttl < 2 ? (sin(time * 20) > 0 ? 1.0 : 0.3) : 1.0;
      paintCrystal(canvas, p.x, p.y, info.color, time, alpha: alpha);
    }
    for (final o in g.orbs) {
      _paintOrb(canvas, o);
    }
    _paintPlayer(canvas);
    final look = Offset(g.px, kFloor - 30);
    for (final s in g.spores) {
      final color = switch (s.kind) {
        SporeKind.red => const Color(0xFFFF4A3A),
        SporeKind.cyan => const Color(0xFF3AF0FF),
        SporeKind.purple => const Color(0xFFC05BFF),
        SporeKind.normal => kSporeColor[s.size],
      };
      final scaleIn = 1 - s.spawnT / 0.6;
      final opacity = s.solid ? 1.0 : 0.25;
      paintSpore(canvas, s.x, s.y, s.r * (0.3 + 0.7 * scaleIn), color, time, s.seed,
          opacity: opacity, lookAt: look, kind: s.kind);
    }
    for (final p in g.phantoms) {
      _paintPhantom(canvas, p);
    }
    for (final m in g.mines) {
      _paintMine(canvas, m);
    }
    for (final ic in g.icicles) {
      _paintIcicle(canvas, ic);
    }
    final pp = Paint();
    for (final p in g.particles) {
      pp.color = p.color.withValues(alpha: (p.life / p.maxLife).clamp(0, 1) * p.color.a);
      canvas.drawCircle(Offset(p.x, p.y), p.size, pp);
    }
    _paintHazardsFront(canvas);
    for (final t in g.texts) {
      _text(canvas, t.text, Offset(t.x, t.y), 12, t.color.withValues(alpha: (t.life / 1.2).clamp(0, 1)),
          center: true, bold: true);
    }
    if (g.flashFx > 0) {
      canvas.drawRect(Rect.fromLTWH(0, 0, g.w, kH),
          Paint()..color = Colors.white.withValues(alpha: g.flashFx.clamp(0, 1) * 0.8));
    }
    _paintHud(canvas);
    canvas.restore();
  }

  void _paintGround(Canvas c) {
    final ground = g.world.ground;
    final rect = Rect.fromLTWH(0, kFloor, g.w, kH - kFloor);
    c.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(ground, Colors.white, 0.15)!, Color.lerp(ground, Colors.black, 0.55)!],
          ).createShader(rect));
    c.drawLine(const Offset(0, kFloor), Offset(g.w, kFloor),
        Paint()
          ..color = Color.lerp(ground, Colors.white, 0.4)!
          ..strokeWidth = 2);
    // craters / texture
    final tex = Paint()..color = Color.lerp(ground, Colors.black, 0.25)!;
    for (var i = 0; i < 9; i++) {
      c.drawOval(Rect.fromCenter(center: Offset(20 + i * 40.0, kFloor + 14 + (i % 3) * 7), width: 18, height: 5), tex);
    }
    for (final (a, b) in g.gaps) {
      c.drawRect(Rect.fromLTRB(a, kFloor - 1, b, kH), Paint()..color = Colors.black);
      final st = Paint()..color = Colors.white.withValues(alpha: 0.6);
      c.drawCircle(Offset((a + b) / 2, kFloor + 18), 1, st);
      c.drawCircle(Offset(a + 8, kFloor + 30), 0.8, st);
    }
    // ceiling bar
    c.drawRect(Rect.fromLTWH(0, 0, g.w, kCeil), Paint()..color = Colors.black.withValues(alpha: 0.45));
    c.drawLine(const Offset(0, kCeil), Offset(g.w, kCeil),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.15)
          ..strokeWidth = 1);
  }

  void _paintHazardsBack(Canvas c) {
    if (g.hazard == Hazard.heat) {
      for (final (a, b) in g.heatZones) {
        final active = g.heatActive;
        final warn = g.heatWarning && sin(time * 18) > 0;
        final col = active
            ? const Color(0xFFFF5A1F)
            : warn
                ? const Color(0xFFFFB347)
                : const Color(0xFF7A2A10);
        final rect = Rect.fromLTRB(a, kFloor - 2, b, kFloor + 8);
        c.drawRect(rect, Paint()..color = col);
        if (active) {
          c.drawRect(
              Rect.fromLTRB(a, kFloor - 40, b, kFloor),
              Paint()
                ..shader = LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [const Color(0x88FF5A1F), const Color(0x00FF5A1F)],
                ).createShader(Rect.fromLTRB(a, kFloor - 40, b, kFloor)));
        }
      }
    }
    if (g.hazard == Hazard.dark) {
      for (final b in g.beacons) {
        final lit = b.lit > 0;
        c.drawRect(Rect.fromLTWH(b.x - 4, kFloor - 50, 8, 50), Paint()..color = const Color(0xFF55556A));
        c.drawCircle(Offset(b.x, kFloor - 54), 7,
            Paint()..color = lit ? const Color(0xFFFFF4B0) : (b.cooldown > 0 ? const Color(0xFF3A3A44) : const Color(0xFF8C8CA8)));
      }
    }
  }

  void _paintHazardsFront(Canvas c) {
    switch (g.hazard) {
      case Hazard.fog:
        for (final cl in g.clouds) {
          final alpha = (0.5 + 0.5 * sin(cl.phase * 0.9)).clamp(0.0, 1.0) * 0.92;
          final cx = cl.baseX + sin(cl.phase) * g.w / 4;
          for (var i = 0; i < 4; i++) {
            final o = Offset(cx + cos(i * 1.7) * cl.radius * 0.45, cl.y + sin(i * 2.3) * cl.radius * 0.3);
            c.drawCircle(
                o,
                cl.radius * 0.7,
                Paint()
                  ..color = const Color(0xFFB58AD9).withValues(alpha: alpha * 0.55)
                  ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18));
          }
        }
      case Hazard.dark:
        c.saveLayer(Rect.fromLTWH(0, 0, g.w, kH), Paint());
        c.drawRect(Rect.fromLTWH(0, 0, g.w, kH), Paint()..color = Colors.black.withValues(alpha: 0.93));
        void hole(Offset o, double r) {
          c.drawCircle(
              o,
              r,
              Paint()
                ..blendMode = BlendMode.dstOut
                ..shader = RadialGradient(colors: const [Colors.black, Colors.transparent])
                    .createShader(Rect.fromCircle(center: o, radius: r)));
        }

        hole(Offset(g.px, kFloor - 25), 120);
        for (final b in g.beacons) {
          hole(Offset(b.x, kFloor - 54), b.lit > 0 ? 190 : 40);
        }
        for (final o in g.orbs) {
          hole(Offset(o.x, o.y), 30);
        }
        for (final s in g.spores) {
          hole(Offset(s.x, s.y), s.r * 1.1);
        }
        c.restore();
        for (final p in g.phantoms) {
          _paintPhantom(c, p);
        }
      default:
        break;
    }
  }

  /// Dotted preview of the first part of the next throw: longer arc with more tilt.
  void _paintAim(Canvas c) {
    if (g.status != GameStatus.playing || g.ammo <= 0) return;
    final paint = Paint()..color = const Color(0xFFFFFFFF);
    final x0 = g.px, y0 = kFloor - GameSession.ph - 4;
    final vx = g.launchVx, vy = GameSession.launchVy;
    for (var i = 1; i <= 7; i++) {
      final t = i * 0.07;
      final x = x0 + vx * t, y = y0 + vy * t + 0.5 * kGravity * t * t;
      if (x < 0 || x > g.w || y < kCeil) break;
      paint.color = Color.fromRGBO(140, 230, 255, 0.75 * (1 - i / 9));
      c.drawCircle(Offset(x, y), 3.0 - i * 0.2, paint);
    }
  }

  void _paintPlayer(Canvas c) {
    _paintAim(c);
    if (g.invulnT > 0 && sin(time * 30) > 0.3) return;
    var suit = const Color(0xFFEDEFF5);
    var visor = const Color(0xFF3FB6FF);
    if (g.stasisT > 0) {
      suit = const Color(0xFF9AA4B0);
      visor = const Color(0xFF6C747E);
    } else if (g.invertT > 0) {
      visor = const Color(0xFF5BE35B);
    }
    paintAstronaut(c, g.px, kFloor, g.facing, g.walkPhase,
        suit: suit, visor: visor, glow: g.furyT > 0 ? 1 : 0);
    if (g.quakeT > 0) {
      _text(c, 'SCUOTI!', Offset(g.px, kFloor - 70), 13, const Color(0xFF36E0E0), center: true, bold: true);
    }
  }

  void _paintOrb(Canvas c, Orb o) {
    final color = o.fire
        ? const Color(0xFFFF6A2A)
        : o.sticky
            ? const Color(0xFFE0A050)
            : const Color(0xFF80E8FF);
    final center = Offset(o.x, o.y);
    c.drawCircle(center, Orb.r * 2.2,
        Paint()
          ..color = color.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
    c.drawCircle(center, Orb.r, Paint()..color = color);
    c.drawCircle(center + const Offset(-2, -2), 2, Paint()..color = Colors.white);
  }

  void _paintPhantom(Canvas c, Phantom p) {
    final o = Offset(p.x, p.y);
    final alpha = 0.55 + 0.25 * sin(time * 5 + p.seed * 6);
    final path = Path()
      ..moveTo(p.x - 9, p.y + 10)
      ..lineTo(p.x - 9, p.y)
      ..arcToPoint(Offset(p.x + 9, p.y), radius: const Radius.circular(9))
      ..lineTo(p.x + 9, p.y + 10)
      ..lineTo(p.x + 4, p.y + 6)
      ..lineTo(p.x, p.y + 10)
      ..lineTo(p.x - 4, p.y + 6)
      ..close();
    c.drawPath(path, Paint()..color = const Color(0xFFDDEEFF).withValues(alpha: alpha));
    c.drawCircle(o + const Offset(-3, -1), 1.8, Paint()..color = Colors.black);
    c.drawCircle(o + const Offset(3, -1), 1.8, Paint()..color = Colors.black);
  }

  void _paintMine(Canvas c, Mine m) {
    final o = Offset(m.x, m.y);
    final spikes = Paint()
      ..color = const Color(0xFF555F66)
      ..strokeWidth = 2;
    for (var i = 0; i < 8; i++) {
      final a = i / 8 * pi * 2;
      c.drawLine(o, o + Offset(cos(a), sin(a)) * 11, spikes);
    }
    c.drawCircle(o, 7, Paint()..color = const Color(0xFF2A3036));
    c.drawCircle(o, 2.5, Paint()..color = sin(time * 12) > 0 ? Colors.redAccent : Colors.red.shade900);
  }

  void _paintIcicle(Canvas c, Icicle ic) {
    final jitter = ic.warn > 0 ? sin(time * 60) * 1.5 : 0.0;
    final path = Path()
      ..moveTo(ic.x - 6 + jitter, ic.y)
      ..lineTo(ic.x + 6 + jitter, ic.y)
      ..lineTo(ic.x + jitter, ic.y + 24)
      ..close();
    c.drawPath(path, Paint()..color = const Color(0xFFDDF6FF));
    c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0xFF7FC4E0));
  }

  void _paintTank(Canvas c, Tank t) {
    final r = Rect.fromLTWH(t.x - 6, kFloor - 22, 12, 22);
    c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(4)), Paint()..color = const Color(0xFF6FD0FF));
    c.drawRect(Rect.fromLTWH(t.x - 3, kFloor - 26, 6, 4), Paint()..color = const Color(0xFF9AA4B0));
    _text(c, 'O₂', Offset(t.x, kFloor - 15), 7, Colors.black, center: true, bold: true);
  }

  void _paintHud(Canvas c) {
    // shields (hp)
    for (var i = 0; i < max(g.hp, g.maxHp); i++) {
      final filled = i < g.hp;
      final o = Offset(14 + i * 16.0, 16);
      final path = Path()
        ..moveTo(o.dx, o.dy - 7)
        ..lineTo(o.dx + 6, o.dy - 4)
        ..lineTo(o.dx + 5, o.dy + 3)
        ..lineTo(o.dx, o.dy + 7)
        ..lineTo(o.dx - 5, o.dy + 3)
        ..lineTo(o.dx - 6, o.dy - 4)
        ..close();
      c.drawPath(path, Paint()..color = filled ? const Color(0xFF5CC8FF) : Colors.white24);
    }
    // ammo
    for (var i = 0; i < GameSession.maxAmmo; i++) {
      final o = Offset(14 + i * 13.0, 33);
      c.drawCircle(o, 4.5, Paint()..color = i < g.ammo ? const Color(0xFF80E8FF) : Colors.white12);
    }
    _text(c, '${g.score}', Offset(g.w / 2, 10), 18, Colors.white, center: true, bold: true);
    final label = g.mode == GameMode.survival ? 'Ondata ${g.wave}' : '${g.level!.id} ${g.level!.name}';
    _text(c, label, Offset(g.w - 52, 8), 9, Colors.white70, center: true);
    // active effects
    var ex = g.w - 90.0;
    void effect(double t, PowerKind k) {
      if (t <= 0) return;
      final info = kPowers[k]!;
      c.drawCircle(Offset(ex, 30), 5, Paint()..color = info.color);
      _text(c, t.ceil().toString(), Offset(ex + 9, 25), 9, Colors.white, bold: true);
      ex += 24;
    }

    effect(g.furyT, PowerKind.fury);
    effect(g.invertT, PowerKind.invert);
    effect(g.stasisT, PowerKind.stasis);
    effect(g.stickyT, PowerKind.sticky);
    effect(g.quakeT, PowerKind.quake);

    if (g.hazard == Hazard.oxygen) {
      final w = 120.0;
      final r = Rect.fromLTWH(g.w / 2 - w / 2, 30, w, 6);
      c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(3)), Paint()..color = Colors.white12);
      final low = g.o2 < 25;
      c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(r.left, r.top, w * g.o2 / 100, 6), const Radius.circular(3)),
          Paint()..color = low && sin(time * 10) > 0 ? Colors.redAccent : const Color(0xFF6FD0FF));
      _text(c, 'O₂', Offset(r.left - 12, 27), 9, Colors.white70);
    }
    if (g.hazard == Hazard.wind) {
      final show = g.windT < 1.5 ? g.windNext : g.windDir;
      final arrow = show == 0 ? '•' : (show > 0 ? '»»»' : '«««');
      final blink = g.windT < 1.5 && sin(time * 12) > 0;
      _text(c, arrow, Offset(g.w / 2, 28), 12, blink ? Colors.yellowAccent : Colors.white70,
          center: true, bold: true);
    }
  }

  void _text(Canvas c, String s, Offset o, double size, Color color,
      {bool center = false, bool bold = false}) {
    final tp = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: painterFontFamily,
          color: color,
          fontSize: size,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
          shadows: const [Shadow(blurRadius: 3, color: Colors.black)],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center ? o - Offset(tp.width / 2, 0) : o);
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => true;
}
