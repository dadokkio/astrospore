import 'package:flutter/material.dart';

import '../game/defs.dart';
import '../services/storage.dart';
import '../ui/widgets.dart';
import 'game_screen.dart';

class SurvivalScreen extends StatefulWidget {
  const SurvivalScreen({super.key});
  @override
  State<SurvivalScreen> createState() => _SurvivalScreenState();
}

class _SurvivalScreenState extends State<SurvivalScreen> {
  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      title: 'Sopravvivenza',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('Ondate infinite su un pianeta a scelta. Sblocchi i pianeti avanzando nella campagna.',
                style: TextStyle(color: Colors.white60)),
          ),
          for (final w in kWorlds)
            Card(
              color: w.sky.last.withValues(alpha: Store.worldUnlocked(w.index) ? 0.8 : 0.3),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ListTile(
                enabled: Store.worldUnlocked(w.index),
                leading: CircleAvatar(backgroundColor: w.planet, radius: 14),
                title: Text(w.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                subtitle: Text('Record: ${Store.survivalBest(w.index)}',
                    style: const TextStyle(color: Colors.white60)),
                trailing: Icon(Store.worldUnlocked(w.index) ? Icons.play_arrow : Icons.lock,
                    color: Colors.white),
                onTap: () async {
                  await Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => GameScreen.survival(w.index)));
                  if (mounted) setState(() {});
                },
              ),
            ),
        ],
      ),
    );
  }
}
