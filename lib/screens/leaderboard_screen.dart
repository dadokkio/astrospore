import 'package:flutter/material.dart';

import '../services/leaderboard.dart';
import '../ui/widgets.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Leaderboard.available) {
      return const ScreenScaffold(
        title: 'Classifica',
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'La classifica online non è attiva in questa build.\n\n'
            'Serve configurare Firebase (vedi README del progetto): '
            'i record locali restano comunque salvati sul telefono.',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
        ),
      );
    }
    return DefaultTabController(
      length: 2,
      child: ScreenScaffold(
        title: 'Classifica mondiale',
        child: Column(children: [
          const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            tabs: [Tab(text: 'Campagna'), Tab(text: 'Sopravvivenza')],
          ),
          const Expanded(
            child: TabBarView(children: [_Board('campaign'), _Board('survival')]),
          ),
        ]),
      ),
    );
  }
}

class _Board extends StatelessWidget {
  final String board;
  const _Board(this.board);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<ScoreEntry>>(
      future: Leaderboard.top(board),
      builder: (context, snap) {
        if (snap.hasError) {
          return const Center(child: Text('Errore di rete', style: TextStyle(color: Colors.white70)));
        }
        if (!snap.hasData) return const Center(child: CircularProgressIndicator());
        final list = snap.data!;
        if (list.isEmpty) {
          return const Center(child: Text('Ancora nessun punteggio', style: TextStyle(color: Colors.white70)));
        }
        return ListView.builder(
          itemCount: list.length,
          itemBuilder: (_, i) => ListTile(
            leading: Text('${i + 1}',
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
            title: Text(list[i].name, style: const TextStyle(color: Colors.white)),
            subtitle: Text(list[i].detail, style: const TextStyle(color: Colors.white54)),
            trailing: Text('${list[i].score}',
                style: const TextStyle(color: Color(0xFFFFD84D), fontSize: 16, fontWeight: FontWeight.w700)),
          ),
        );
      },
    );
  }
}
