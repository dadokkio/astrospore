import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../game/defs.dart';
import '../game/engine.dart';
import '../game/painter.dart';
import '../services/audio.dart';
import '../services/leaderboard.dart';
import '../services/storage.dart';
import '../services/tilt.dart';
import '../ui/widgets.dart';

class GameScreen extends StatefulWidget {
  /// Index in [kAllLevels] for the campaign, or null for survival.
  final int? levelIndex;
  final int world;
  const GameScreen.campaign(int this.levelIndex, {super.key})
      : world = 0;
  const GameScreen.survival(this.world, {super.key}) : levelIndex = null;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with SingleTickerProviderStateMixin {
  late GameSession g;
  bool _ready = false;
  bool _landscape = false;
  double _rawY = 0;
  late final Ticker _ticker;
  final _frame = ValueNotifier<int>(0);
  Duration _last = Duration.zero;
  double _time = 0;
  bool _paused = false;

  // input
  StreamSubscription? _accSub, _userAccSub;
  double _rawTilt = 0;
  bool _fireQueued = false, _shakeQueued = false;
  final Set<LogicalKeyboardKey> _keys = {};
  final Map<int, double> _touches = {}; // pointer -> x fraction (touch mode)
  final _focus = FocusNode();

  // end of game
  bool _endHandled = false;
  bool _newRecord = false;
  List<String> _newMedals = [];

  bool get _survival => widget.levelIndex == null;
  WorldDef get _world => _survival ? kWorlds[widget.world] : kAllLevels[widget.levelIndex!].$1;

  @override
  void initState() {
    super.initState();
    Music.instance.enterGame();
    _ticker = createTicker(_tick);
    _accSub = accelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen(
      (e) {
        _rawTilt = e.x;
        _rawY = e.y;
      },
      onError: (_) {},
      cancelOnError: true,
    );
    _userAccSub = userAccelerometerEventStream(samplingPeriod: SensorInterval.gameInterval).listen(
      (e) {
        if (sqrt(e.x * e.x + e.y * e.y + e.z * e.z) > 14) _shakeQueued = true;
      },
      onError: (_) {},
      cancelOnError: true,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _landscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    if (!_ready) {
      _ready = true;
      // While playing in "auto" mode, don't let a tilt rotate the screen.
      if (Store.orientation == OrientationPref.auto) {
        applyOrientation(_landscape ? OrientationPref.landscape : OrientationPref.portrait);
      }
      _newSession();
      _ticker.start();
    }
  }

  double get _worldWidth {
    final size = MediaQuery.sizeOf(context);
    if (size.height <= 0) return kW;
    return (kH * size.width / size.height).clamp(kW, 1400.0);
  }

  void _newSession() {
    g = GameSession(
      w: _worldWidth,
      world: _world,
      level: _survival ? null : kAllLevels[widget.levelIndex!].$2,
      mode: _survival ? GameMode.survival : GameMode.campaign,
      difficulty: Store.difficulty,
    );
    Leaderboard.startSession(_survival ? 'survival' : 'campaign');
    g.onHurt = () {
      if (Store.vibration) HapticFeedback.heavyImpact();
    };
    g.onHit = () {
      if (Store.vibration) HapticFeedback.lightImpact();
    };
    _endHandled = false;
    _newRecord = false;
    _newMedals = [];
  }

  @override
  void dispose() {
    if (Store.orientation == OrientationPref.auto) applyOrientation();
    _ticker.dispose();
    _accSub?.cancel();
    _userAccSub?.cancel();
    _focus.dispose();
    _frame.dispose();
    Music.instance.leaveGame();
    super.dispose();
  }

  double _input() {
    var v = 0.0;
    if (_keys.contains(LogicalKeyboardKey.arrowLeft) || _keys.contains(LogicalKeyboardKey.keyA)) v -= 1;
    if (_keys.contains(LogicalKeyboardKey.arrowRight) || _keys.contains(LogicalKeyboardKey.keyD)) v += 1;
    if (v != 0) return v;
    if (Store.control == ControlMode.touch) {
      for (final fx in _touches.values) {
        if (fx < 0.33) v -= 1;
        if (fx > 0.67) v += 1;
      }
      return v.clamp(-1, 1);
    }
    return Tilt.input(_rawTilt, _rawY, landscape: _landscape);
  }

  void _tick(Duration now) {
    var dt = (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (dt > 0.05) dt = 0.05;
    if (_paused) return;
    _time += dt;
    // two half-steps for stabler collisions
    final fire = _fireQueued, shake = _shakeQueued;
    _fireQueued = false;
    _shakeQueued = false;
    final input = _input();
    g.update(dt / 2, input: input, fire: fire, shake: shake);
    g.update(dt / 2, input: input);
    if ((g.status == GameStatus.won || g.status == GameStatus.lost) && !_endHandled) {
      _endHandled = true;
      _handleEnd();
    }
    _frame.value++;
  }

  Future<void> _handleEnd() async {
    final r = g.result!;
    final fresh = await Store.addMedals(r.medals);
    var rec = false;
    if (_survival) {
      rec = await Store.saveSurvival(widget.world, r.total);
      Leaderboard.submit('survival', Store.playerName, r.total, '${_world.name} · ondata ${g.wave}');
    } else if (g.status == GameStatus.won) {
      rec = await Store.saveLevel(g.level!.id, r.stars, r.total);
      Leaderboard.submit('campaign', Store.playerName, Store.campaignTotal, '${Store.totalStars} stelle');
    }
    if (mounted) {
      setState(() {
        _newRecord = rec;
        _newMedals = fresh;
      });
    }
  }

  void _restart() => setState(_newSession);

  void _next() {
    final n = widget.levelIndex! + 1;
    if (n >= kAllLevels.length) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => GameScreen.campaign(n)),
    );
  }

  void _onTapDown(Offset pos, Size size) {
    if (g.status == GameStatus.intro) {
      setState(g.start);
      return;
    }
    if (g.status != GameStatus.playing || _paused) return;
    if (Store.control == ControlMode.touch) {
      final fx = pos.dx / size.width;
      if (fx >= 0.33 && fx <= 0.67) _fireQueued = true;
    } else {
      _fireQueued = true;
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is KeyDownEvent) {
      _keys.add(e.logicalKey);
      if (e.logicalKey == LogicalKeyboardKey.space || e.logicalKey == LogicalKeyboardKey.arrowUp) {
        if (g.status == GameStatus.intro) {
          setState(g.start);
        } else {
          _fireQueued = true;
        }
      }
      if (e.logicalKey == LogicalKeyboardKey.keyS) _shakeQueued = true;
      if (e.logicalKey == LogicalKeyboardKey.escape || e.logicalKey == LogicalKeyboardKey.keyP) {
        setState(() => _paused = !_paused);
      }
    } else if (e is KeyUpEvent) {
      _keys.remove(e.logicalKey);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _paused || g.status != GameStatus.playing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _paused = true);
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: LayoutBuilder(builder: (context, c) {
            final size = Size(c.maxWidth, c.maxHeight);
            return Stack(children: [
              Positioned.fill(
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (e) {
                    _touches[e.pointer] = e.localPosition.dx / size.width;
                    _onTapDown(e.localPosition, size);
                  },
                  onPointerMove: (e) => _touches[e.pointer] = e.localPosition.dx / size.width,
                  onPointerUp: (e) => _touches.remove(e.pointer),
                  onPointerCancel: (e) => _touches.remove(e.pointer),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _Painter(this),
                      size: size,
                    ),
                  ),
                ),
              ),
              if (g.status == GameStatus.playing)
                SafeArea(
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: IconButton(
                      icon: const Icon(Icons.pause_circle, color: Colors.white54, size: 34),
                      onPressed: () => setState(() => _paused = true),
                    ),
                  ),
                ),
              if (g.status == GameStatus.intro) _introOverlay(),
              if (_paused) _pauseOverlay(),
              if (g.status == GameStatus.won || g.status == GameStatus.lost) _endOverlay(),
            ]);
          }),
        ),
      ),
    );
  }

  Widget _panel(List<Widget> children) => Center(
        child: SingleChildScrollView(
         child: Container(
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(22),
          constraints: const BoxConstraints(maxWidth: 380),
          decoration: BoxDecoration(
            color: const Color(0xEE0B1030),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFF3FB6FF), width: 1.5),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: children),
         ),
        ),
      );

  static const _title = TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800);
  static const _body = TextStyle(color: Colors.white70, fontSize: 15, height: 1.35);

  Widget _introOverlay() {
    final firstOfWorld = _survival || g.level!.id.endsWith('-1');
    return IgnorePointer(
      child: _panel([
        Text(_survival ? 'Sopravvivenza' : '${g.level!.id} · ${g.level!.name}', style: _title, textAlign: TextAlign.center),
        const SizedBox(height: 6),
        Text(_world.name, style: const TextStyle(color: Color(0xFF3FB6FF), fontSize: 16, fontWeight: FontWeight.w700)),
        if (firstOfWorld) ...[
          const SizedBox(height: 12),
          Text(_world.brief, style: _body),
        ],
        if (_survival) ...[
          const SizedBox(height: 10),
          const Text('Le ondate non finiscono mai. Quanto resisti?', style: _body),
        ],
        const SizedBox(height: 16),
        Text(
          Store.control == ControlMode.tilt
              ? 'Inclina per muoverti · tocca per sparare'
              : 'Tieni premuto ai lati per muoverti · tocca al centro per sparare',
          style: const TextStyle(color: Colors.white54, fontSize: 13),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        const Text('Tocca per iniziare', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
      ]),
    );
  }

  Widget _pauseOverlay() => _panel([
        const Text('Pausa', style: _title),
        const SizedBox(height: 16),
        MenuButton('Continua', Icons.play_arrow, () => setState(() => _paused = false)),
        MenuButton('Ricomincia', Icons.replay, () {
          _paused = false;
          _restart();
        }),
        MenuButton('Menu', Icons.home, () => Navigator.of(context).pop(), color: Colors.white54),
      ]);

  Widget _endOverlay() {
    final r = g.result!;
    final won = g.status == GameStatus.won;
    Widget row(String a, int b) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [
            Expanded(child: Text(a, style: _body)),
            Text('$b', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          ]),
        );
    return _panel([
      Text(
        _survival ? 'Fine missione' : (won ? 'Livello completato!' : 'Sei stato assimilato!'),
        style: _title,
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 10),
      if (won) Stars(r.stars, size: 36),
      if (!won && !_survival)
        const Text('Le spore ti hanno inglobato. Riprova!', style: _body),
      const SizedBox(height: 10),
      if (won) ...[
        row('Spore', r.baseScore),
        row('Precisione ${(r.accuracy * 100).round()}%', r.accuracyBonus),
        row('Scudi rimasti', r.healthBonus),
        row('Tempo', r.timeBonus),
        const Divider(color: Colors.white24),
      ],
      if (_survival) row('Ondate superate: ${g.wave}', g.wave),
      row('Punteggio totale', r.total),
      if (_newRecord)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text('Nuovo record!', style: TextStyle(color: Color(0xFFFFD84D), fontSize: 18, fontWeight: FontWeight.w800)),
        ),
      for (final m in _newMedals)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(kMedalInfo[m]!.$3, color: const Color(0xFFFFD84D)),
            const SizedBox(width: 6),
            Text('Nuova: ${kMedalInfo[m]!.$1}', style: const TextStyle(color: Colors.white)),
          ]),
        ),
      const SizedBox(height: 14),
      if (won && widget.levelIndex! + 1 < kAllLevels.length)
        MenuButton('Avanti', Icons.arrow_forward, _next, color: const Color(0xFF5BE35B)),
      MenuButton('Riprova', Icons.replay, _restart),
      MenuButton('Menu', Icons.home, () => Navigator.of(context).pop(), color: Colors.white54),
    ]);
  }
}

class _Painter extends CustomPainter {
  final _GameScreenState s;
  _Painter(this.s) : super(repaint: s._frame);
  @override
  void paint(Canvas canvas, Size size) => GamePainter(s.g, s._time, s._frame).paint(canvas, size);
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
