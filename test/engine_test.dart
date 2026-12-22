import 'package:astrospore/game/defs.dart';
import 'package:astrospore/game/engine.dart';
import 'package:flutter_test/flutter_test.dart';

GameSession _session(int level) => GameSession(
      world: kAllLevels[level].$1,
      level: kAllLevels[level].$2,
      mode: GameMode.campaign,
      difficulty: Difficulty.normal,
      seed: 1,
    )..start();

void main() {
  test('every level has spawns and unique id', () {
    final ids = kAllLevels.map((e) => e.$2.id).toSet();
    expect(ids.length, kAllLevels.length);
    for (final (_, l) in kAllLevels) {
      expect(l.events, isNotEmpty);
    }
  });

  test('first spawn appears immediately', () {
    final g = _session(0);
    g.update(0.016);
    expect(g.spores.length, 1);
    expect(g.spores.first.size, 1);
  });

  test('firing uses ammo and an orb splits a spore', () {
    final g = _session(0);
    g.update(0.016);
    final s = g.spores.first;
    g.px = s.x;
    final ammo = g.ammo;
    g.update(0.001, fire: true);
    expect(g.ammo, ammo - 1);
    // place the orb onto the spore
    g.orbs.first
      ..x = s.x
      ..y = s.y;
    g.update(0.001);
    expect(g.spores.where((e) => e.size == 0).length, 2);
    expect(g.score, greaterThan(0));
  });

  test('simulation stays stable for every world', () {
    for (var i = 0; i < kAllLevels.length; i += 4) {
      final g = _session(i);
      for (var f = 0; f < 60 * 30; f++) {
        g.update(1 / 60, input: (f ~/ 90).isEven ? 1 : -1, fire: f % 45 == 0);
        if (g.status != GameStatus.playing) break;
      }
      expect(g.hp, greaterThanOrEqualTo(0));
    }
  });

  test('throw arc gets longer with more tilt', () {
    double landingDx(double tilt) {
      final g = _session(0);
      g.spores.clear();
      g.update(0.016, input: tilt, fire: true);
      final o = g.orbs.single;
      final x0 = o.x;
      var t = 0.0;
      while (o.state == OrbState.flying && t < 5) {
        g.spores.clear();
        g.update(0.005, input: tilt);
        t += 0.005;
      }
      return o.x - x0;
    }

    final none = landingDx(0), half = landingDx(0.5), full = landingDx(1);
    expect(none.abs(), lessThan(1));
    expect(half, greaterThan(40));
    expect(full, greaterThan(half * 1.5));
    expect(landingDx(-1), lessThan(-half * 1.5));
  });
}
