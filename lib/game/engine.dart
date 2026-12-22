import 'dart:math';
import 'dart:ui';

import 'defs.dart';

class Spore {
  double x, y, vx, vy;
  int size;
  SporeKind kind;
  final double seed;
  double floorT = 0; // >0 right after touching the floor (red mutants vulnerable)
  double phaseT; // cyan phasing timer
  bool solid = true;
  double spawnT = 0.6; // spawn-in animation
  Spore(this.x, this.y, this.vx, this.vy, this.size, this.kind, this.seed)
      : phaseT = 2 + seed * 2;
  double get r => kSporeRadius[size];
}

enum OrbState { flying, rolling, loose, stuck }

class Orb {
  double x, y, vx, vy;
  OrbState state = OrbState.flying;
  bool sticky;
  bool fire = false; // reflected by a red mutant
  bool landed = false;
  bool braveGiven = false;
  int hits = 0;
  double stuckT = 0;
  final Set<Spore> hitSet = {};
  Orb(this.x, this.y, this.vx, this.vy, this.sticky);
  static const double r = 6;
}

class PowerUp {
  double x, y, vy = 140, vx = 0;
  final PowerKind kind;
  bool onFloor = false;
  double ttl = 7;
  PowerUp(this.x, this.y, this.kind);
}

class Phantom {
  double x, y;
  final double seed;
  Phantom(this.x, this.y, this.seed);
}

class Mine {
  double x, y, vy = 80;
  Mine(this.x, this.y);
}

class Icicle {
  double x, y = kCeil, vy = 0, warn = 1.0;
  Icicle(this.x);
}

class Tank {
  double x;
  double ttl = 9;
  Tank(this.x);
}

class Particle {
  double x, y, vx, vy, life, maxLife, size;
  Color color;
  Particle(this.x, this.y, this.vx, this.vy, this.life, this.color, this.size)
      : maxLife = life;
}

class FloatText {
  double x, y, life = 1.2;
  final String text;
  final Color color;
  FloatText(this.x, this.y, this.text, this.color);
}

class Beacon {
  final double x;
  double lit = 0, cooldown = 0;
  Beacon(this.x);
}

class Cloud {
  double phase;
  final double baseX, y, radius, speed;
  Cloud(this.phase, this.baseX, this.y, this.radius, this.speed);
}

enum GameStatus { intro, playing, won, lost }

enum GameMode { campaign, survival }

/// Medal identifiers used for persistence.
class Medals {
  static const combo = 'combo';
  static const brave = 'brave';
  static const accuracy = 'accuracy';
}

class GameResult {
  final int baseScore, accuracyBonus, healthBonus, timeBonus;
  final double accuracy;
  final int stars;
  final Set<String> medals;
  GameResult(this.baseScore, this.accuracyBonus, this.healthBonus,
      this.timeBonus, this.accuracy, this.stars, this.medals);
  int get total => baseScore + accuracyBonus + healthBonus + timeBonus;
}

class GameSession {
  final WorldDef world;
  final LevelDef? level; // null in survival
  final GameMode mode;
  final Difficulty difficulty;
  final Random rng;

  /// World width: 360 in portrait, wider in landscape. Height is always [kH].
  final double w;

  void Function()? onHurt;
  void Function()? onHit;

  GameStatus status = GameStatus.intro;
  int score = 0;
  late int hp;
  late int maxHp;
  int ammo = 3;
  static const int maxAmmo = 5;

  // player
  double px = 0, pvx = 0;

  /// Current tilt (-1..1, after inversion): sets how far the next orb flies.
  double aim = 0;
  static const double launchVy = -720;
  double get launchVx => aim * w * 0.42;
  int facing = 1;
  double walkPhase = 0;
  static const double pw = 26, ph = 42;

  // timers
  double furyT = 0, invertT = 0, stasisT = 0, stickyT = 0, quakeT = 0;
  double invulnT = 0, quakePulseCd = 0, shakeFx = 0, flashFx = 0;
  double emergencyT = 0;

  // stats
  int shots = 0, misses = 0, kills = 0;
  final Set<String> medalsEarned = {};
  double elapsed = 0, spawnClock = 0;
  int nextEvent = 0;
  double endDelay = 0;
  GameResult? result;

  // survival
  int wave = 0;
  double waveT = 2;

  final List<Spore> spores = [];
  final List<Orb> orbs = [];
  final List<PowerUp> powers = [];
  final List<Phantom> phantoms = [];
  final List<Mine> mines = [];
  final List<Icicle> icicles = [];
  final List<Tank> tanks = [];
  final List<Particle> particles = [];
  final List<FloatText> texts = [];

  // hazards
  final List<(double, double)> heatZones = [];
  final List<(double, double)> gaps = [];
  final List<Beacon> beacons = [];
  final List<Cloud> clouds = [];
  double heatClock = 0, heatAccum = 0;
  int windDir = 0, windNext = 0;
  double windT = 4;
  double o2 = 100, o2DamageT = 0;
  double mineT = 5, icicleT = 3, tankT = 4;

  GameSession({
    required this.world,
    required this.level,
    required this.mode,
    required this.difficulty,
    int? seed,
    this.w = kW,
  }) : rng = Random(seed) {
    px = w / 2;
    maxHp = kDifficultyHp[difficulty]!;
    hp = maxHp;
    switch (world.hazard) {
      case Hazard.heat:
        heatZones.addAll([(w * 0.083, w * 0.305), (w * 0.694, w * 0.916)]);
      case Hazard.gaps:
        gaps.addAll([
          for (final c in [0.272, 0.722]) (w * c - 20, w * c + 20),
          if (w > 600) (w * 0.5 + 90, w * 0.5 + 130),
        ]);
      case Hazard.dark:
        beacons.addAll([Beacon(22), Beacon(w - 22)]);
      case Hazard.fog:
        clouds.addAll([
          Cloud(0, w * 0.28, 250, 95, 0.35),
          Cloud(2, w * 0.72, 380, 110, 0.27),
          Cloud(4, w * 0.5, 150, 80, 0.42),
        ]);
      default:
        break;
    }
  }

  Hazard get hazard => world.hazard;
  bool get heatActive => (heatClock % 7) < 4;
  bool get heatWarning => (heatClock % 7) > 6;
  double get accuracy => shots == 0 ? 1 : (shots - misses) / shots;
  bool get frozen => stasisT > 0 || quakeT > 0;

  bool overGap(double x) => gaps.any((g) => x > g.$1 && x < g.$2);

  void start() {
    if (status == GameStatus.intro) status = GameStatus.playing;
  }

  // ---------------------------------------------------------------- update
  void update(double dt, {double input = 0, bool fire = false, bool shake = false}) {
    // Effects run even when not playing so the end screen stays alive.
    _updateFx(dt);
    if (status != GameStatus.playing) return;
    elapsed += dt;

    _updateTimers(dt);
    _updateSpawns(dt);
    _updatePlayer(dt, input);
    if (quakeT > 0 && (fire || shake)) {
      _quakePulse();
    } else if (fire) {
      _fire();
    }
    _updateHazards(dt);
    _updateOrbs(dt);
    _updateSpores(dt);
    _updatePowers(dt);
    _updatePhantoms(dt);
    _checkEmergencyAmmo(dt);
    _checkEnd(dt);
  }

  void _updateTimers(double dt) {
    furyT = max(0, furyT - dt);
    invertT = max(0, invertT - dt);
    stasisT = max(0, stasisT - dt);
    stickyT = max(0, stickyT - dt);
    quakeT = max(0, quakeT - dt);
    invulnT = max(0, invulnT - dt);
    quakePulseCd = max(0, quakePulseCd - dt);
    if (quakeT > 0) shakeFx = max(shakeFx, 0.3);
  }

  void _updateFx(double dt) {
    shakeFx = max(0, shakeFx - dt);
    flashFx = max(0, flashFx - dt * 2);
    for (final p in particles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.vy += 200 * dt;
      p.life -= dt;
    }
    particles.removeWhere((p) => p.life <= 0);
    for (final t in texts) {
      t.y -= 30 * dt;
      t.life -= dt;
    }
    texts.removeWhere((t) => t.life <= 0);
    for (final c in clouds) {
      c.phase += dt * c.speed;
    }
  }

  // ---------------------------------------------------------------- spawns
  void _updateSpawns(double dt) {
    if (mode == GameMode.survival) {
      waveT -= dt;
      if (waveT <= 0 || (spores.isEmpty && waveT > 1.5)) {
        wave++;
        final maxSize = min(4, 1 + wave ~/ 3);
        final size = rng.nextInt(maxSize) + (wave > 6 ? 1 : 0);
        _spawnSpore(min(size, 4), 0.1 + rng.nextDouble() * 0.8, _randomKind());
        waveT = max(4.0, 12.0 - wave * 0.4) * kDifficultyDelay[difficulty]!;
      }
      return;
    }
    final events = level!.events;
    if (nextEvent >= events.length) return;
    // Fast-forward when the field is clear.
    if (spores.isEmpty && events[nextEvent].t > spawnClock + 1) {
      spawnClock = events[nextEvent].t - 1;
    }
    spawnClock += dt / kDifficultyDelay[difficulty]!;
    while (nextEvent < events.length && events[nextEvent].t <= spawnClock) {
      final e = events[nextEvent++];
      _spawnSpore(e.size, e.x, e.kind);
    }
  }

  SporeKind _randomKind() {
    if (hazard != Hazard.mutants) return SporeKind.normal;
    return SporeKind.values[rng.nextInt(SporeKind.values.length)];
  }

  void _spawnSpore(int size, double fx, SporeKind kind) {
    final r = kSporeRadius[size];
    final x = r + fx * (w - 2 * r);
    final s = Spore(x, kCeil + 30 + r, fx < 0.5 ? 70 : -70, 0, size, kind,
        rng.nextDouble());
    spores.add(s);
    _burst(x, s.y, kSporeColor[size], 14, 120);
  }

  // ---------------------------------------------------------------- player
  void _updatePlayer(double dt, double input) {
    var target = input.clamp(-1.0, 1.0) * 230 * (0.6 + 0.4 * w / kW);
    if (invertT > 0) target = -target;
    aim = frozen ? 0 : target / (230 * (0.6 + 0.4 * w / kW));
    if (frozen) {
      target = 0;
      pvx = 0;
    }
    final k = hazard == Hazard.ice ? 1.6 : 14.0;
    pvx += (target - pvx) * min(1, dt * k);
    if (hazard == Hazard.wind && !frozen) pvx += windDir * 160 * dt * 0.5;
    px += pvx * dt;
    if (hazard == Hazard.wind && !frozen) px += windDir * 55 * dt;
    if (px < pw / 2) {
      px = pw / 2;
      if (hazard == Hazard.ice) pvx = -pvx * 0.3;
    }
    if (px > w - pw / 2) {
      px = w - pw / 2;
      if (hazard == Hazard.ice) pvx = -pvx * 0.3;
    }
    if (pvx.abs() > 8) {
      facing = pvx > 0 ? 1 : -1;
      walkPhase += dt * pvx.abs() / 14;
    }
    if (gaps.isNotEmpty && overGap(px)) {
      _burst(px, kFloor, const Color(0xFFFFFFFF), 20, 160);
      _hurt(force: true);
      px = w / 2;
      pvx = 0;
    }
  }

  Rect get playerRect => Rect.fromLTWH(px - pw / 2, kFloor - ph, pw, ph);

  void _fire() {
    if (ammo <= 0) {
      texts.add(FloatText(px, kFloor - 60, 'Nessun colpo!', const Color(0xFFFF8080)));
      return;
    }
    ammo--;
    shots++;
    orbs.add(Orb(px, kFloor - ph - 4, launchVx, launchVy, stickyT > 0));
  }

  void _quakePulse() {
    if (quakePulseCd > 0) return;
    quakePulseCd = 0.35;
    shakeFx = 0.5;
    for (final s in List.of(spores)) {
      if (s.y + s.r > kFloor - 130 && s.solid) _hitSpore(s, null);
    }
  }

  // ---------------------------------------------------------------- orbs
  void _updateOrbs(double dt) {
    final remove = <Orb>[];
    for (final o in orbs) {
      switch (o.state) {
        case OrbState.stuck:
          o.stuckT -= dt;
          if (o.stuckT <= 0) {
            o.state = OrbState.flying;
            o.sticky = false;
            o.vy = 0;
          }
        case OrbState.flying:
          o.vy += kGravity * dt;
          if (hazard == Hazard.wind) o.vx += windDir * 110 * dt;
          o.x += o.vx * dt;
          o.y += o.vy * dt;
          if (o.x < Orb.r || o.x > w - Orb.r) {
            o.x = o.x.clamp(Orb.r, w - Orb.r);
            if (o.sticky) {
              _stick(o);
            } else {
              o.vx = -o.vx * 0.6;
            }
          }
          if (o.y - Orb.r < kCeil) {
            o.y = kCeil + Orb.r;
            if (o.sticky) {
              _stick(o);
            } else {
              o.vy = o.vy.abs() * 0.3;
            }
          }
          if (o.y + Orb.r >= kFloor) {
            if (overGap(o.x)) {
              _landMiss(o);
              remove.add(o);
              _burst(o.x, kFloor, const Color(0xFF80E8FF), 6, 60);
              continue;
            }
            o.y = kFloor - Orb.r;
            _landMiss(o);
            o.fire = false;
            o.vy = -o.vy * 0.35;
            o.vx *= 0.7;
            if (o.vy.abs() < 60) {
              o.vy = 0;
              o.state = OrbState.rolling;
            }
          }
        case OrbState.rolling:
          final friction = hazard == Hazard.ice ? 0.6 : 0.05;
          o.vx *= pow(friction, dt).toDouble();
          if (hazard == Hazard.wind) o.vx += windDir * 60 * dt;
          o.x += o.vx * dt;
          if (o.x < Orb.r || o.x > w - Orb.r) {
            o.x = o.x.clamp(Orb.r, w - Orb.r);
            o.vx = -o.vx * 0.5;
          }
          if (overGap(o.x)) {
            remove.add(o);
            continue;
          }
          if (o.vx.abs() < 4) o.state = OrbState.loose;
        case OrbState.loose:
          if (hazard == Hazard.wind && windDir != 0) {
            o.vx = windDir * 25;
            o.state = OrbState.rolling;
          }
      }

      // hits
      if (o.state == OrbState.flying || o.state == OrbState.stuck) {
        for (final s in List.of(spores)) {
          if (!s.solid || o.hitSet.contains(s)) continue;
          final d = (s.x - o.x) * (s.x - o.x) + (s.y - o.y) * (s.y - o.y);
          final rr = s.r + Orb.r;
          if (d < rr * rr) {
            o.hitSet.add(s);
            _hitSpore(s, o);
          }
        }
      }
      // fireball hurts the player
      if (o.fire && playerRect.inflate(2).contains(Offset(o.x, o.y))) {
        _hurt();
        o.fire = false;
      }
      // collect
      final collectable = o.state == OrbState.rolling ||
          o.state == OrbState.loose ||
          (o.state == OrbState.flying && o.vy > 0 && !o.fire);
      if (collectable && playerRect.inflate(6).contains(Offset(o.x, o.y))) {
        _landMiss(o);
        remove.add(o);
        ammo = min(maxAmmo, ammo + 1);
      }
    }
    orbs.removeWhere(remove.contains);
  }

  void _stick(Orb o) {
    o.state = OrbState.stuck;
    o.stuckT = 10;
    o.vx = 0;
    o.vy = 0;
  }

  void _landMiss(Orb o) {
    if (!o.landed) {
      o.landed = true;
      if (o.hits == 0) misses++;
    }
  }

  // ---------------------------------------------------------------- spores
  void _updateSpores(double dt) {
    final remove = <Spore>[];
    for (final s in List.of(spores)) {
      if (!spores.contains(s)) continue;
      s.spawnT = max(0, s.spawnT - dt);
      s.floorT = max(0, s.floorT - dt);
      if (s.kind == SporeKind.cyan) {
        s.phaseT -= dt;
        if (s.phaseT <= 0) {
          s.solid = !s.solid;
          s.phaseT = s.solid ? 2.5 + rng.nextDouble() * 1.5 : 1.4;
        }
      }
      if (s.kind == SporeKind.purple && rng.nextDouble() < dt * 0.6) {
        s.vx = -s.vx * (0.8 + rng.nextDouble() * 0.6);
        s.vx = s.vx.clamp(-140.0, 140.0);
      }
      s.vy += kGravity * dt;
      s.x += s.vx * dt;
      if (hazard == Hazard.wind) s.x += windDir * 35 * dt;
      s.y += s.vy * dt;
      if (s.x - s.r < 0) {
        s.x = s.r;
        s.vx = s.vx.abs();
      } else if (s.x + s.r > w) {
        s.x = w - s.r;
        s.vx = -s.vx.abs();
      }
      if (s.y - s.r < kCeil) {
        s.y = kCeil + s.r;
        s.vy = s.vy.abs();
      }
      if (s.y + s.r >= kFloor) {
        if (overGap(s.x) && s.r < 30) {
          remove.add(s);
          _burst(s.x, kFloor, kSporeColor[s.size], 12, 80);
          continue;
        }
        s.y = kFloor - s.r;
        var h = kSporeBounce[s.size];
        if (hazard == Hazard.heat &&
            heatActive &&
            heatZones.any((z) => s.x > z.$1 && s.x < z.$2)) {
          h *= 1.3;
        }
        if (s.kind == SporeKind.purple) h *= 0.75 + rng.nextDouble() * 0.5;
        s.vy = -sqrt(2 * kGravity * h);
        s.floorT = 0.35;
        if (s.vx.abs() < 1) s.vx = 70;
      }
      // player contact
      if (s.solid && s.spawnT <= 0 && _circleRect(s.x, s.y, s.r * 0.85, playerRect)) {
        if (furyT > 0) {
          _hitSpore(s, null, destroy: true);
        } else if (stasisT > 0 && s.kind != SporeKind.red) {
          _hitSpore(s, null, destroy: true);
        } else {
          _hurt();
        }
      }
    }
    spores.removeWhere(remove.contains);
  }

  bool _circleRect(double cx, double cy, double r, Rect rc) {
    final nx = cx.clamp(rc.left, rc.right);
    final ny = cy.clamp(rc.top, rc.bottom);
    return (cx - nx) * (cx - nx) + (cy - ny) * (cy - ny) < r * r;
  }

  void _hitSpore(Spore s, Orb? o, {bool destroy = false}) {
    if (!spores.contains(s)) return;
    if (s.kind == SporeKind.red && !destroy && s.floorT <= 0 && o != null) {
      // reflected into a fireball
      o.fire = true;
      o.vy = o.vy.abs() + 120;
      o.vx = (rng.nextDouble() - 0.5) * 120;
      _burst(o.x, o.y, const Color(0xFFFF6030), 10, 140);
      return;
    }
    spores.remove(s);
    kills++;
    onHit?.call();
    _burst(s.x, s.y, kSporeColor[s.size], 18 + s.size * 4, 180);

    var pts = destroy ? 30 : (s.size == 0 ? 50 : 20 * s.size);
    if (o != null) {
      o.hits++;
      if (o.hits >= 2) {
        pts *= o.hits;
        texts.add(FloatText(s.x, s.y - 20, 'COMBO x${o.hits}', const Color(0xFFFFE066)));
        if (o.hits >= 3) medalsEarned.add(Medals.combo);
      }
      if (!o.braveGiven &&
          s.y > kFloor - 170 &&
          (s.x - px).abs() < 42 &&
          o.state == OrbState.flying) {
        o.braveGiven = true;
        pts += 100;
        medalsEarned.add(Medals.brave);
        texts.add(FloatText(s.x, s.y - 40, 'CORAGGIO +100', const Color(0xFFFF9F43)));
      }
    }
    score += pts;
    texts.add(FloatText(s.x, s.y, '+$pts', const Color(0xFFFFFFFF)));

    if (!destroy && s.size > 0) {
      final ns = s.size - 1;
      for (final dir in [-1, 1]) {
        final c = Spore(s.x + dir * 4, s.y, dir * 78.0, -300, ns, s.kind,
            rng.nextDouble())
          ..spawnT = 0;
        spores.add(c);
        o?.hitSet.add(c);
      }
    } else if (s.size == 0 && hazard == Hazard.dark && !destroy) {
      if (rng.nextDouble() < 0.6) phantoms.add(Phantom(s.x, s.y, rng.nextDouble()));
    }

    final dropChance = mode == GameMode.survival ? 0.12 : 0.16;
    if (rng.nextDouble() < dropChance) {
      final kind = PowerKind.values[rng.nextInt(PowerKind.values.length)];
      powers.add(PowerUp(s.x, s.y, kind));
    }
  }

  // ---------------------------------------------------------------- powers
  void _updatePowers(double dt) {
    final remove = <PowerUp>[];
    for (final p in powers) {
      if (!p.onFloor) {
        p.y += p.vy * dt;
        if (p.y + 8 >= kFloor) {
          if (overGap(p.x)) {
            remove.add(p);
            continue;
          }
          p.y = kFloor - 8;
          p.onFloor = true;
        }
      } else {
        p.ttl -= dt;
        if (p.kind == PowerKind.voidEater) _voidEat(p, dt);
        if (p.ttl <= 0) {
          remove.add(p);
          continue;
        }
      }
      if (playerRect.inflate(4).contains(Offset(p.x, p.y))) {
        remove.add(p);
        _applyPower(p);
      }
    }
    powers.removeWhere(remove.contains);
  }

  void _voidEat(PowerUp p, double dt) {
    final targets = orbs
        .where((o) => o.state == OrbState.loose || o.state == OrbState.rolling)
        .toList();
    if (targets.isEmpty) return;
    targets.sort((a, b) => (a.x - p.x).abs().compareTo((b.x - p.x).abs()));
    final t = targets.first;
    p.x += (t.x > p.x ? 1 : -1) * 75 * dt;
    if ((t.x - p.x).abs() < 8) {
      orbs.remove(t);
      texts.add(FloatText(t.x, kFloor - 20, '-1 colpo', const Color(0xFFB04DFF)));
      _burst(t.x, kFloor - 6, const Color(0xFFB04DFF), 10, 80);
    }
  }

  void _applyPower(PowerUp p) {
    final info = kPowers[p.kind]!;
    texts.add(FloatText(px, kFloor - 70, info.name, info.color));
    _burst(p.x, p.y, info.color, 16, 120);
    switch (p.kind) {
      case PowerKind.fury:
        furyT = 6;
      case PowerKind.plus:
        if (ammo < maxAmmo) {
          ammo++;
        } else if (hp < maxHp + 1) {
          hp++;
        }
      case PowerKind.invert:
        invertT = 7;
      case PowerKind.voidEater:
        score += 20;
      case PowerKind.nova:
        flashFx = 1;
        for (final s in List.of(spores)) {
          _hitSpore(s, null, destroy: true);
        }
        for (final ph in phantoms) {
          _burst(ph.x, ph.y, const Color(0xFFDDEEFF), 8, 60);
        }
        phantoms.clear();
        orbs.removeWhere((o) => o.state != OrbState.flying);
      case PowerKind.stasis:
        stasisT = 5;
      case PowerKind.sticky:
        stickyT = 12;
      case PowerKind.quake:
        quakeT = 4;
    }
  }

  // ---------------------------------------------------------------- phantoms
  void _updatePhantoms(double dt) {
    for (final b in beacons) {
      b.lit = max(0, b.lit - dt);
      b.cooldown = max(0, b.cooldown - dt);
      if (b.cooldown <= 0 && (px - b.x).abs() < 24) {
        b.lit = 4;
        b.cooldown = 8;
      }
    }
    final remove = <Phantom>[];
    for (final p in phantoms) {
      final dx = px - p.x, dy = (kFloor - ph / 2) - p.y;
      final d = max(1.0, sqrt(dx * dx + dy * dy));
      p.x += dx / d * 32 * dt;
      p.y += dy / d * 32 * dt + sin(elapsed * 3 + p.seed * 6) * 20 * dt;
      for (final b in beacons) {
        if (b.lit > 0) {
          final bx = b.x - p.x, by = (kFloor - 30) - p.y;
          if (bx * bx + by * by < 160 * 160) {
            remove.add(p);
            score += 40;
            texts.add(FloatText(p.x, p.y, '+40', const Color(0xFFDDEEFF)));
            _burst(p.x, p.y, const Color(0xFFDDEEFF), 12, 80);
          }
        }
      }
      if (!remove.contains(p) && playerRect.inflate(-4).contains(Offset(p.x, p.y))) {
        remove.add(p);
        _hurt();
      }
    }
    phantoms.removeWhere(remove.contains);
  }

  // ---------------------------------------------------------------- hazards
  void _updateHazards(double dt) {
    switch (hazard) {
      case Hazard.heat:
        heatClock += dt;
        final inZone = heatZones.any((z) => px > z.$1 && px < z.$2);
        if (heatActive && inZone) {
          heatAccum += dt;
          if (heatAccum > 0.9) {
            heatAccum = 0;
            _hurt();
          }
        } else {
          heatAccum = max(0, heatAccum - dt);
        }
      case Hazard.wind:
        windT -= dt;
        if (windT < 1.5 && windNext == windDir) {
          final opts = [-1, 0, 1]..remove(windDir);
          windNext = opts[rng.nextInt(opts.length)];
        }
        if (windT <= 0) {
          windDir = windNext;
          windT = 5 + rng.nextDouble() * 3;
        }
        if (windDir != 0 && rng.nextDouble() < dt * 30) {
          particles.add(Particle(windDir > 0 ? 0 : w, kCeil + rng.nextDouble() * (kFloor - kCeil),
              windDir * 380.0, -100, 1.0, const Color(0x55FFFFFF), 1.5));
        }
      case Hazard.oxygen:
        o2 -= dt * 4;
        if (o2 <= 0) {
          o2 = 0;
          o2DamageT += dt;
          if (o2DamageT > 2.5) {
            o2DamageT = 0;
            _hurt();
          }
        }
        tankT -= dt;
        if (tankT <= 0 && tanks.isEmpty) {
          tanks.add(Tank(20 + rng.nextDouble() * (w - 40)));
          tankT = 9;
        }
        for (final t in tanks) {
          t.ttl -= dt;
        }
        tanks.removeWhere((t) {
          if ((t.x - px).abs() < 20) {
            o2 = 100;
            texts.add(FloatText(t.x, kFloor - 50, 'O₂ 100%', const Color(0xFF6FD0FF)));
            return true;
          }
          return t.ttl <= 0;
        });
        mineT -= dt;
        if (mineT <= 0) {
          mines.add(Mine(20 + rng.nextDouble() * (w - 40), kCeil));
          mineT = 5 + rng.nextDouble() * 3;
        }
        for (final m in List.of(mines)) {
          m.y += m.vy * dt;
          if (m.y >= kFloor - 8) {
            mines.remove(m);
            _explode(m.x, kFloor - 10, 75);
          }
        }
      case Hazard.ice:
        icicleT -= dt;
        if (icicleT <= 0) {
          icicles.add(Icicle(16 + rng.nextDouble() * (w - 32)));
          icicleT = 3 + rng.nextDouble() * 2;
        }
        for (final ic in List.of(icicles)) {
          if (ic.warn > 0) {
            ic.warn -= dt;
            continue;
          }
          ic.vy += kGravity * 1.2 * dt;
          ic.y += ic.vy * dt;
          if (playerRect.contains(Offset(ic.x, ic.y + 18))) {
            icicles.remove(ic);
            _hurt();
            _burst(ic.x, ic.y, const Color(0xFFE0F8FF), 12, 120);
            continue;
          }
          for (final s in List.of(spores)) {
            if (s.solid && (s.x - ic.x).abs() < s.r && (s.y - ic.y - 10).abs() < s.r) {
              _hitSpore(s, null);
              icicles.remove(ic);
              break;
            }
          }
          if (ic.y > kFloor - 10) {
            icicles.remove(ic);
            _burst(ic.x, kFloor, const Color(0xFFE0F8FF), 10, 100);
          }
        }
      default:
        break;
    }
  }

  void _explode(double x, double y, double radius) {
    shakeFx = 0.4;
    _burst(x, y, const Color(0xFFFFA040), 30, 260);
    for (final s in List.of(spores)) {
      final dx = s.x - x, dy = s.y - y;
      if (dx * dx + dy * dy < (radius + s.r) * (radius + s.r)) _hitSpore(s, null);
    }
    final dx = px - x;
    if (dx.abs() < radius) _hurt();
  }

  // ---------------------------------------------------------------- misc
  void _hurt({bool force = false}) {
    if (!force && (invulnT > 0 || furyT > 0 || stasisT > 0)) return;
    if (invulnT > 0 && force) {
      // falling in a gap while invulnerable still costs nothing extra
      return;
    }
    hp--;
    invulnT = 1.6;
    shakeFx = 0.35;
    onHurt?.call();
    _burst(px, kFloor - ph / 2, const Color(0xFFFF5050), 16, 160);
    if (hp <= 0) {
      hp = 0;
      status = GameStatus.lost;
      _finish(false);
    }
  }

  void _checkEmergencyAmmo(double dt) {
    final active = orbs.where((o) => o.state != OrbState.stuck).length;
    if (ammo == 0 && active == 0) {
      emergencyT += dt;
      if (emergencyT > 3) {
        emergencyT = 0;
        ammo = 1;
        texts.add(FloatText(px, kFloor - 70, 'Ricarica d\'emergenza', const Color(0xFF80E8FF)));
      }
    } else {
      emergencyT = 0;
    }
  }

  void _checkEnd(double dt) {
    if (mode == GameMode.survival) return;
    if (nextEvent >= level!.events.length && spores.isEmpty && phantoms.isEmpty) {
      endDelay += dt;
      if (endDelay > 1.0) {
        status = GameStatus.won;
        _finish(true);
      }
    } else {
      endDelay = 0;
    }
  }

  void _finish(bool won) {
    if (!won || mode == GameMode.survival) {
      result = GameResult(score, 0, 0, 0, accuracy, 0, medalsEarned);
      return;
    }
    final acc = accuracy;
    final accBonus = (acc * 500).round();
    final hpBonus = hp * 100;
    var par = 30.0;
    for (final e in level!.events) {
      par += 12.0 * (e.size + 1);
    }
    final timeBonus = max(0, ((par - elapsed) * 5).round());
    if (shots >= 4 && misses == 0) medalsEarned.add(Medals.accuracy);
    final stars = 1 + (acc >= 0.7 ? 1 : 0) + (hp >= maxHp ? 1 : 0);
    result = GameResult(score, accBonus, hpBonus, timeBonus, acc, stars, medalsEarned);
  }

  void _burst(double x, double y, Color c, int n, double speed) {
    for (var i = 0; i < n; i++) {
      final a = rng.nextDouble() * pi * 2;
      final v = speed * (0.3 + rng.nextDouble() * 0.7);
      particles.add(Particle(x, y, cos(a) * v, sin(a) * v, 0.4 + rng.nextDouble() * 0.5, c,
          1.5 + rng.nextDouble() * 2.5));
    }
  }
}
