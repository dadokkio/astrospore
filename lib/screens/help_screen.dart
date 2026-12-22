import 'package:flutter/material.dart';

import '../game/defs.dart';
import '../ui/widgets.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _h = TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800);
  static const _b = TextStyle(color: Colors.white70, fontSize: 15, height: 1.4);

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      title: 'Come si gioca',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
        children: [
          const Text(
            'Spore aliene hanno invaso il sistema solare. Tu sei l\'ultimo astronauta rimasto: o le elimini, o ti assimilano.\n\n'
            '• Inclina il telefono a destra e sinistra per muoverti.\n'
            '• Tocca lo schermo per sparare un colpo di plasma verso l\'alto.\n'
            '• Hai al massimo 5 colpi: quando ricadono a terra passaci sopra per recuperarli (puoi anche prenderli al volo mentre scendono).\n'
            '• Le spore verdi più piccole muoiono subito; tutte le altre si dividono in due spore più piccole. Non dividerle tutte insieme!\n'
            '• Un colpo attraversa le spore: colpiscine più d\'una per la combo.',
            style: _b,
          ),
          const SizedBox(height: 18),
          const Text('Cristalli', style: _h),
          const SizedBox(height: 6),
          for (final p in kPowers.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.diamond, color: p.color),
              title: Text(p.name + (p.bad ? '  (malus)' : ''),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              subtitle: Text(p.desc, style: const TextStyle(color: Colors.white60)),
            ),
          const SizedBox(height: 12),
          const Text('Medaglie', style: _h),
          for (final m in kMedalInfo.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(m.$3, color: const Color(0xFFFFD84D)),
              title: Text(m.$1, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              subtitle: Text(m.$2, style: const TextStyle(color: Colors.white60)),
            ),
          const SizedBox(height: 12),
          const Text('Pianeti', style: _h),
          for (final w in kWorlds)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text.rich(TextSpan(children: [
                TextSpan(text: '${w.name}\n', style: TextStyle(color: w.planet, fontWeight: FontWeight.w800)),
                TextSpan(text: w.brief, style: const TextStyle(color: Colors.white60)),
              ])),
            ),
          const SizedBox(height: 16),
          const Text('Su PC: frecce/A-D per muoverti, spazio per sparare, S per scuotere, P per pausa.',
              style: TextStyle(color: Colors.white38)),
        ],
      ),
    );
  }
}
