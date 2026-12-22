import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../game/defs.dart';
import '../services/audio.dart';
import '../services/storage.dart';
import '../services/tilt.dart';
import '../ui/widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  StreamSubscription? _sub;
  double _tilt = 0, _tiltY = 0;
  bool _hasSensor = false;
  late final TextEditingController _name = TextEditingController(text: Store.playerName);

  @override
  void initState() {
    super.initState();
    _sub = accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval).listen(
      (e) => setState(() {
        _tilt = e.x;
        _tiltY = e.y;
        _hasSensor = true;
      }),
      onError: (_) {},
      cancelOnError: true,
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _name.dispose();
    super.dispose();
  }

  static const _label = TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600);
  static const _hint = TextStyle(color: Colors.white54, fontSize: 13);

  @override
  Widget build(BuildContext context) {
    final landscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    final preview = Tilt.input(_tilt, _tiltY, landscape: landscape);
    return ScreenScaffold(
      title: 'Impostazioni',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          const Text('Nome in classifica', style: _label),
          TextField(
            controller: _name,
            maxLength: 16,
            style: const TextStyle(color: Colors.white),
            onChanged: (v) => Store.playerName = v.trim().isEmpty ? 'Astronauta' : v.trim(),
          ),
          const SizedBox(height: 8),
          const Text('Difficoltà', style: _label),
          const SizedBox(height: 6),
          SegmentedButton<Difficulty>(
            segments: [
              for (final d in Difficulty.values)
                ButtonSegment(value: d, label: Text(kDifficultyName[d]!)),
            ],
            selected: {Store.difficulty},
            onSelectionChanged: (s) => setState(() => Store.difficulty = s.first),
          ),
          Text('Scudi: ${kDifficultyHp[Store.difficulty]}', style: _hint),
          const SizedBox(height: 18),
          const Text('Orientamento schermo', style: _label),
          const SizedBox(height: 6),
          SegmentedButton<OrientationPref>(
            segments: [
              for (final o in OrientationPref.values)
                ButtonSegment(value: o, label: Text(kOrientationName[o]!)),
            ],
            selected: {Store.orientation},
            onSelectionChanged: (s) => setState(() {
              Store.orientation = s.first;
              applyOrientation(s.first);
            }),
          ),
          const SizedBox(height: 18),
          const Text('Controlli', style: _label),
          const SizedBox(height: 6),
          SegmentedButton<ControlMode>(
            segments: const [
              ButtonSegment(value: ControlMode.tilt, label: Text('Inclinazione'), icon: Icon(Icons.screen_rotation)),
              ButtonSegment(value: ControlMode.touch, label: Text('Touch'), icon: Icon(Icons.touch_app)),
            ],
            selected: {Store.control},
            onSelectionChanged: (s) => setState(() => Store.control = s.first),
          ),
          if (Store.control == ControlMode.tilt) ...[
            const SizedBox(height: 14),
            Text('Sensibilità: ${Store.sensitivity.toStringAsFixed(1)}', style: _label),
            Slider(
              min: 0.4,
              max: 2.5,
              value: Store.sensitivity,
              onChanged: (v) => setState(() => Store.sensitivity = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Inverti inclinazione', style: _label),
              value: Store.invertTilt,
              onChanged: (v) => setState(() => Store.invertTilt = v),
            ),
            const SizedBox(height: 6),
            Text(_hasSensor ? 'Anteprima: inclina il telefono' : 'Sensore non disponibile su questo dispositivo',
                style: _hint),
            const SizedBox(height: 6),
            SizedBox(
              height: 28,
              child: LayoutBuilder(
                builder: (_, c) => Stack(children: [
                  Container(
                    decoration: BoxDecoration(
                        color: Colors.white10, borderRadius: BorderRadius.circular(14)),
                  ),
                  Positioned(
                    left: (c.maxWidth - 28) * (preview + 1) / 2,
                    child: const CircleAvatar(radius: 14, backgroundColor: Color(0xFF3FB6FF)),
                  ),
                ]),
              ),
            ),
            TextButton.icon(
              onPressed: () => setState(() => Tilt.calibrate(_tilt, _tiltY, landscape: landscape)),
              icon: const Icon(Icons.center_focus_strong),
              label: const Text('Calibra: questa è la posizione "ferma"'),
            ),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Musica', style: _label),
            value: Store.music,
            onChanged: (v) {
              setState(() => Store.music = v);
              Music.instance.refresh();
            },
          ),
          if (Store.music)
            Slider(
              value: Store.musicVolume,
              min: 0.1,
              max: 1,
              label: 'Volume',
              onChanged: (v) => setState(() => Store.musicVolume = v),
              onChangeEnd: (_) => Music.instance.refresh(),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Vibrazione', style: _label),
            value: Store.vibration,
            onChanged: (v) => setState(() => Store.vibration = v),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
            icon: const Icon(Icons.delete_forever),
            label: const Text('Azzera progressi'),
            onPressed: () async {
              final ok = await showDialog<bool>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Azzerare i progressi?'),
                  content: const Text('Stelle, record e medaglie verranno cancellati.'),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annulla')),
                    TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Azzera')),
                  ],
                ),
              );
              if (ok == true) {
                await Store.resetProgress();
                if (mounted) setState(() {});
              }
            },
          ),
        ],
      ),
    );
  }
}
