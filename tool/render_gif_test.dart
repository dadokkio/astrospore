// Renders the README gameplay GIF frames with a simple bot player.
// Run: flutter test tool/render_gif_test.dart --dart-define=LEVEL=2-3
// then tool/make_gif.sh. Not part of the regular test suite (lives in tool/).
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:astrospore/game/defs.dart';
import 'package:astrospore/game/engine.dart';
import 'package:astrospore/game/painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _level = String.fromEnvironment('LEVEL', defaultValue: '2-3');
const _width = int.fromEnvironment('WIDTH', defaultValue: 1280);
const _height = int.fromEnvironment('HEIGHT', defaultValue: 720);
const _fps = 20, _seconds = 10.0, _skip = 1.0;

Future<void> _loadFont() async {
  final bytes = File('/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf').readAsBytesSync();
  final bold = File('/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf');
  for (final family in ['NotoSans']) {
    final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(bytes)));
    if (bold.existsSync()) loader.addFont(Future.value(ByteData.sublistView(bold.readAsBytesSync())));
    await loader.load();
  }
}

/// Simple player: dodge low spores, keep ammo up, walk under a spore and throw.
(double, bool) _bot(GameSession g, double t, double lastShot) {
  double? target;
  var fire = false;
  final low = g.spores.where((s) => s.y > kFloor - 140 && (s.x - g.px).abs() < 90).toList();
  final loose = g.orbs.where((o) => o.state != OrbState.flying).toList()
    ..sort((a, b) => (a.x - g.px).abs().compareTo((b.x - g.px).abs()));
  if (low.isNotEmpty) {
    final s = low.first;
    target = g.px + (g.px < s.x ? -160 : 160);
    if (target < 30 || target > g.w - 30) target = s.x + (g.px < s.x ? 160 : -160);
  } else if (loose.isNotEmpty && (g.ammo == 0 || (g.ammo < 3 && (loose.first.x - g.px).abs() < 220))) {
    target = loose.first.x;
  } else if (g.spores.isNotEmpty) {
    final s = List.of(g.spores)..sort((a, b) => (a.x - g.px).abs().compareTo((b.x - g.px).abs()));
    final sp = s.first;
    target = sp.x + sp.vx * ((kFloor - sp.y) / 560);
    if ((target - g.px).abs() < 30) {
      // throw straight up: standing still means no sideways arc
      return (0, g.ammo > 0 && t - lastShot > 0.5);
    }
  }
  if (target == null) return (0, false);
  final dx = target - g.px;
  return ((dx / 40).clamp(-1.0, 1.0), fire);
}

void main() {
  testWidgets('render gif frames', (tester) async {
    await tester.runAsync(() async {
      await _loadFont();
      painterFontFamily = 'NotoSans';
      final entry = kAllLevels.firstWhere((e) => e.$2.id == _level);
      final g = GameSession(
        w: max(kW, kH * _width / _height),
        world: entry.$1,
        level: entry.$2,
        mode: GameMode.campaign,
        difficulty: Difficulty.normal,
        seed: 3,
      )..start();
      final out = Directory('build/gif')..createSync(recursive: true);
      for (final f in out.listSync()) {
        f.deleteSync();
      }
      const dt = 1 / 120.0;
      var t = 0.0, lastShot = -1.0, frame = 0, nextFrame = _skip;
      final rnd = Random(1);
      while (t < _skip + _seconds) {
        final (input, fire) = _bot(g, t, lastShot);
        if (fire) lastShot = t + rnd.nextDouble() * 0.1;
        g.update(dt, input: input, fire: fire);
        t += dt;
        if (t >= nextFrame) {
          nextFrame += 1 / _fps;
          final rec = ui.PictureRecorder();
          GamePainter(g, t, ValueNotifier(0))
              .paint(Canvas(rec), Size(_width + 0.0, _height + 0.0));
          final img = await rec.endRecording().toImage(_width, _height);
          final png = await img.toByteData(format: ui.ImageByteFormat.png);
          File('${out.path}/f${frame.toString().padLeft(4, '0')}.png')
              .writeAsBytesSync(png!.buffer.asUint8List());
          frame++;
        }
        if (g.status != GameStatus.playing) break;
      }
      // ignore: avoid_print
      print('frames: $frame, status: ${g.status}, score: ${g.score}, hp: ${g.hp}');
    });
  });
}
