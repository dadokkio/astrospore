import 'package:flutter/material.dart';

import '../game/defs.dart';
import '../services/storage.dart';
import '../ui/widgets.dart';

class MedalsScreen extends StatelessWidget {
  const MedalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final completed = kAllLevels.where((e) => Store.stars(e.$2.id) > 0).length;
    return ScreenScaffold(
      title: 'Medaglie',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          for (final e in kMedalInfo.entries)
            Card(
              color: Colors.black45,
              child: ListTile(
                leading: Icon(e.value.$3,
                    size: 36, color: Store.medal(e.key) > 0 ? const Color(0xFFFFD84D) : Colors.white24),
                title: Text(e.value.$1, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                subtitle: Text(e.value.$2, style: const TextStyle(color: Colors.white60)),
                trailing: Text('×${Store.medal(e.key)}',
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
              ),
            ),
          const SizedBox(height: 16),
          Card(
            color: Colors.black45,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Livelli completati: $completed / ${kAllLevels.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 16)),
                Text('Stelle: ${Store.totalStars} / ${kAllLevels.length * 3}',
                    style: const TextStyle(color: Colors.white, fontSize: 16)),
                Text('Punteggio campagna: ${Store.campaignTotal}',
                    style: const TextStyle(color: Colors.white, fontSize: 16)),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
