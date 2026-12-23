import 'package:flutter/material.dart';

import '../game/defs.dart';
import '../services/storage.dart';
import '../ui/widgets.dart';
import 'game_screen.dart';

class LevelsScreen extends StatefulWidget {
  const LevelsScreen({super.key});
  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  Future<void> _play(int index) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => GameScreen.campaign(index)));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      title: 'Campagna  ·  ${Store.totalStars}/${kAllLevels.length * 3} stelle',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          for (final w in kWorlds) _worldCard(w),
        ],
      ),
    );
  }

  Widget _worldCard(WorldDef w) {
    final open = Store.worldUnlocked(w.index);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(colors: [
          w.sky.last.withValues(alpha: open ? 0.85 : 0.35),
          w.sky.first.withValues(alpha: open ? 0.85 : 0.35),
        ]),
        border: Border.all(color: w.planet.withValues(alpha: open ? 0.8 : 0.2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(radius: 10, backgroundColor: w.planet),
          const SizedBox(width: 10),
          Text('${w.index + 1}. ${w.name}',
              style: TextStyle(
                  color: open ? Colors.white : Colors.white38,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          if (!open) ...[const Spacer(), const Icon(Icons.lock, color: Colors.white38, size: 18)],
        ]),
        const SizedBox(height: 10),
        Row(children: [
          for (final l in w.levels) Expanded(child: _levelButton(l)),
        ]),
      ]),
    );
  }

  Widget _levelButton(LevelDef l) {
    final index = kAllLevels.indexWhere((e) => e.$2.id == l.id);
    final open = Store.unlocked(index);
    final stars = Store.stars(l.id);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Material(
        color: Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: open ? () => _play(index) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            child: Column(children: [
              Text(l.id,
                  style: TextStyle(
                      color: open ? Colors.white : Colors.white24,
                      fontWeight: FontWeight.w800,
                      fontSize: 16)),
              const SizedBox(height: 2),
              Text(l.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: open ? Colors.white60 : Colors.white24, fontSize: 10)),
              const SizedBox(height: 4),
              open ? Stars(stars, size: 13) : const Icon(Icons.lock, size: 13, color: Colors.white24),
            ]),
          ),
        ),
      ),
    );
  }
}
