import 'package:shared_preferences/shared_preferences.dart';

import '../game/defs.dart';
import 'tilt.dart';

enum ControlMode { tilt, touch }

/// Local persistence: progress, records, medals and settings.
class Store {
  static late SharedPreferences _p;

  static Future<void> init() async {
    _p = await SharedPreferences.getInstance();
  }

  // progress -------------------------------------------------------------
  static int stars(String levelId) => _p.getInt('stars_$levelId') ?? 0;
  static int best(String levelId) => _p.getInt('best_$levelId') ?? 0;

  static bool unlocked(int flatIndex) {
    if (flatIndex == 0) return true;
    return stars(kAllLevels[flatIndex - 1].$2.id) > 0;
  }

  static bool worldUnlocked(int world) {
    final first = kAllLevels.indexWhere((e) => e.$1.index == world);
    return unlocked(first);
  }

  /// Returns true when it's a new record.
  static Future<bool> saveLevel(String id, int stars, int score) async {
    if (stars > Store.stars(id)) await _p.setInt('stars_$id', stars);
    final rec = score > best(id);
    if (rec) await _p.setInt('best_$id', score);
    return rec;
  }

  static int get campaignTotal =>
      kAllLevels.fold(0, (sum, e) => sum + best(e.$2.id));
  static int get totalStars =>
      kAllLevels.fold(0, (sum, e) => sum + stars(e.$2.id));

  static int survivalBest(int world) => _p.getInt('surv_$world') ?? 0;
  static Future<bool> saveSurvival(int world, int score) async {
    if (score <= survivalBest(world)) return false;
    await _p.setInt('surv_$world', score);
    return true;
  }

  static int medal(String id) => _p.getInt('medal_$id') ?? 0;
  static Future<List<String>> addMedals(Set<String> ids) async {
    final fresh = <String>[];
    for (final id in ids) {
      final n = medal(id);
      if (n == 0) fresh.add(id);
      await _p.setInt('medal_$id', n + 1);
    }
    return fresh;
  }

  // settings -------------------------------------------------------------
  static Difficulty get difficulty =>
      Difficulty.values[_p.getInt('difficulty') ?? Difficulty.normal.index];
  static set difficulty(Difficulty d) => _p.setInt('difficulty', d.index);

  static ControlMode get control =>
      ControlMode.values[_p.getInt('control') ?? 0];
  static set control(ControlMode m) => _p.setInt('control', m.index);

  static double get sensitivity => _p.getDouble('sensitivity') ?? 1.0;
  static set sensitivity(double v) => _p.setDouble('sensitivity', v);

  static bool get invertTilt => _p.getBool('invertTilt') ?? false;
  static set invertTilt(bool v) => _p.setBool('invertTilt', v);

  static double get tiltOffset => _p.getDouble('tiltOffset') ?? 0;
  static set tiltOffset(double v) => _p.setDouble('tiltOffset', v);

  static double get tiltOffsetLand => _p.getDouble('tiltOffsetLand') ?? 0;
  static set tiltOffsetLand(double v) => _p.setDouble('tiltOffsetLand', v);

  static OrientationPref get orientation =>
      OrientationPref.values[_p.getInt('orientation') ?? OrientationPref.landscape.index];
  static set orientation(OrientationPref o) => _p.setInt('orientation', o.index);

  static bool get vibration => _p.getBool('vibration') ?? true;
  static set vibration(bool v) => _p.setBool('vibration', v);

  static bool get music => _p.getBool('music') ?? true;
  static set music(bool v) => _p.setBool('music', v);

  static double get musicVolume => _p.getDouble('musicVolume') ?? 0.6;
  static set musicVolume(double v) => _p.setDouble('musicVolume', v);

  static String get playerName => _p.getString('name') ?? 'Astronauta';
  static set playerName(String v) => _p.setString('name', v);

  static Future<void> resetProgress() async {
    final keys = _p.getKeys().where((k) =>
        k.startsWith('stars_') ||
        k.startsWith('best_') ||
        k.startsWith('surv_') ||
        k.startsWith('medal_'));
    for (final k in keys.toList()) {
      await _p.remove(k);
    }
  }
}
