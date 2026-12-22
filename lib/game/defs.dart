import 'package:flutter/material.dart';

/// Logical world size. Everything in the simulation uses these units and
/// the painter scales them to the screen.
const double kW = 360;
const double kH = 600;
const double kCeil = 44;
const double kFloor = 560;
const double kGravity = 520;

/// Spore radius and bounce apex height (above the floor) by size 0..4.
const List<double> kSporeRadius = [9, 14, 20, 27, 35];
const List<double> kSporeBounce = [150, 205, 260, 315, 370];
const List<Color> kSporeColor = [
  Color(0xFF7CFF6B),
  Color(0xFF3FE0C5),
  Color(0xFF4AA8FF),
  Color(0xFFA77BFF),
  Color(0xFFFF6BD5),
];

enum Hazard { none, heat, wind, fog, oxygen, gaps, ice, dark, mutants }

enum SporeKind { normal, red, cyan, purple }

enum PowerKind { fury, plus, invert, voidEater, nova, stasis, sticky, quake }

enum Difficulty { easy, normal, hard }

const Map<Difficulty, String> kDifficultyName = {
  Difficulty.easy: 'Cadetto',
  Difficulty.normal: 'Pilota',
  Difficulty.hard: 'Veterano',
};
const Map<Difficulty, int> kDifficultyHp = {
  Difficulty.easy: 5,
  Difficulty.normal: 3,
  Difficulty.hard: 2,
};
const Map<Difficulty, double> kDifficultyDelay = {
  Difficulty.easy: 1.3,
  Difficulty.normal: 1.0,
  Difficulty.hard: 0.8,
};

class PowerInfo {
  final String name;
  final String desc;
  final Color color;
  final bool bad;
  const PowerInfo(this.name, this.desc, this.color, {this.bad = false});
}

const Map<PowerKind, PowerInfo> kPowers = {
  PowerKind.fury: PowerInfo('Furia solare',
      'Per qualche secondo bruci ogni spora che tocchi.', Color(0xFFFF4D4D)),
  PowerKind.plus: PowerInfo('Cella extra',
      'Un colpo in più; se ne hai già 5 ottieni uno scudo.', Color(0xFF4D8DFF)),
  PowerKind.invert: PowerInfo('Gravità inversa',
      'I comandi si invertono per un po\'. Attenzione!', Color(0xFF5BE35B),
      bad: true),
  PowerKind.voidEater: PowerInfo('Buco nero',
      'Rotola e divora i colpi a terra. Raccoglilo subito!', Color(0xFFB04DFF),
      bad: true),
  PowerKind.nova: PowerInfo('Supernova',
      'Elimina tutte le spore… e anche i colpi a terra.', Color(0xFFFFD84D)),
  PowerKind.stasis: PowerInfo('Statua di stasi',
      'Resti immobile e invulnerabile: le spore che ti toccano muoiono (non le rosse).',
      Color(0xFF9AA4B0)),
  PowerKind.sticky: PowerInfo('Plasma adesivo',
      'I colpi si attaccano a soffitto e pareti e restano letali.',
      Color(0xFFC98A4B)),
  PowerKind.quake: PowerInfo('Sisma gravitazionale',
      'Resti fermo: scuoti il telefono (o tocca) per colpire le spore vicine al suolo.',
      Color(0xFF36E0E0)),
};

class SpawnEvent {
  final double t;
  final int size;
  final double x; // 0..1
  final SporeKind kind;
  const SpawnEvent(this.t, this.size, this.x, [this.kind = SporeKind.normal]);
}

class LevelDef {
  final String id;
  final String name;
  final List<SpawnEvent> events;
  const LevelDef(this.id, this.name, this.events);
}

class WorldDef {
  final int index;
  final String name;
  final String brief;
  final Hazard hazard;
  final List<Color> sky; // top -> bottom
  final Color ground;
  final Color planet;
  final List<LevelDef> levels;
  const WorldDef({
    required this.index,
    required this.name,
    required this.brief,
    required this.hazard,
    required this.sky,
    required this.ground,
    required this.planet,
    required this.levels,
  });
}

SpawnEvent _s(double t, int size, double x,
        [SporeKind k = SporeKind.normal]) =>
    SpawnEvent(t, size, x, k);

const _r = SporeKind.red, _c = SporeKind.cyan, _p = SporeKind.purple;

final List<WorldDef> kWorlds = [
  WorldDef(
    index: 0,
    name: 'Base Lunare',
    brief:
        'Le spore aliene hanno invaso la base. Inclina il telefono per muoverti, tocca lo schermo per sparare un colpo di plasma verso l\'alto.\n\nI colpi sono limitati: quando ricadono a terra passaci sopra per recuperarli. Le spore più grandi si dividono in due più piccole.',
    hazard: Hazard.none,
    sky: const [Color(0xFF0B1030), Color(0xFF23305E)],
    ground: const Color(0xFF8A8FA3),
    planet: const Color(0xFF4F7BD9),
    levels: [
      LevelDef('1-1', 'Primo contatto', [_s(0, 1, .5)]),
      LevelDef('1-2', 'Doppio guaio', [_s(0, 1, .3), _s(4, 1, .7)]),
      LevelDef('1-3', 'Si moltiplicano', [_s(0, 2, .5), _s(8, 0, .15), _s(8, 0, .85)]),
      LevelDef('1-4', 'Pioggia di spore', [_s(0, 2, .25), _s(6, 2, .75), _s(14, 1, .5)]),
    ],
  ),
  WorldDef(
    index: 1,
    name: 'Magmara',
    brief:
        'Pianeta vulcanico. Alcune zone del suolo diventano incandescenti a intervalli: non restarci sopra troppo a lungo. Le spore che ci rimbalzano sopra saltano più in alto.',
    hazard: Hazard.heat,
    sky: const [Color(0xFF2A0A0A), Color(0xFF6E1E10)],
    ground: const Color(0xFF4A2A22),
    planet: const Color(0xFFFF8A3D),
    levels: [
      LevelDef('2-1', 'Suolo bollente', [_s(0, 2, .5)]),
      LevelDef('2-2', 'Colata', [_s(0, 1, .2), _s(0, 1, .8), _s(6, 2, .5)]),
      LevelDef('2-3', 'Il gigante rosso', [_s(0, 3, .5)]),
      LevelDef('2-4', 'Eruzione', [_s(0, 2, .2), _s(5, 2, .8), _s(12, 3, .5)]),
    ],
  ),
  WorldDef(
    index: 2,
    name: 'Tempestia',
    brief:
        'Un gigante gassoso battuto da venti violenti. Le raffiche cambiano direzione e spingono te, i tuoi colpi e le spore. Guarda le frecce in alto.',
    hazard: Hazard.wind,
    sky: const [Color(0xFF14243A), Color(0xFF4C6A8C)],
    ground: const Color(0xFF6A7A88),
    planet: const Color(0xFFE0C38A),
    levels: [
      LevelDef('3-1', 'Raffica', [_s(0, 2, .4)]),
      LevelDef('3-2', 'Corrente', [_s(0, 1, .1), _s(3, 1, .5), _s(6, 1, .9), _s(9, 1, .5)]),
      LevelDef('3-3', 'Occhio del ciclone', [_s(0, 3, .3), _s(10, 2, .7)]),
      LevelDef('3-4', 'Due fronti', [_s(0, 3, .2), _s(0, 3, .8)]),
    ],
  ),
  WorldDef(
    index: 3,
    name: 'Nebulosa Viola',
    brief:
        'Dense nubi di gas attraversano la zona e nascondono tutto ciò che c\'è dietro. Non perdere di vista i tuoi colpi!',
    hazard: Hazard.fog,
    sky: const [Color(0xFF1A0B2E), Color(0xFF4B2470)],
    ground: const Color(0xFF5B4A70),
    planet: const Color(0xFFFF9AE6),
    levels: [
      LevelDef('4-1', 'Foschia', [_s(0, 2, .5), _s(5, 1, .5)]),
      LevelDef('4-2', 'Nel nulla', [_s(0, 3, .5)]),
      LevelDef('4-3', 'Sciame', [
        for (var i = 0; i < 8; i++) _s(i * 1.8, 0, (i % 4) / 3 * .8 + .1),
      ]),
      LevelDef('4-4', 'Cuore della nube', [_s(0, 3, .25), _s(8, 3, .75), _s(16, 1, .5)]),
    ],
  ),
  WorldDef(
    index: 4,
    name: 'Relitto Orbitale',
    brief:
        'Una stazione abbandonata senza atmosfera. L\'ossigeno cala: raccogli le bombole che compaiono a terra. Dal soffitto cadono mine: esplodono al suolo e colpiscono sia te sia le spore.',
    hazard: Hazard.oxygen,
    sky: const [Color(0xFF05080F), Color(0xFF1C2833)],
    ground: const Color(0xFF3A4650),
    planet: const Color(0xFF6FD0FF),
    levels: [
      LevelDef('5-1', 'Ultimo respiro', [_s(0, 2, .5)]),
      LevelDef('5-2', 'Campo minato', [_s(0, 2, .3), _s(6, 2, .7)]),
      LevelDef('5-3', 'Depressurizzazione', [_s(0, 3, .5), _s(12, 1, .2)]),
      LevelDef('5-4', 'La regina', [_s(0, 4, .5)]),
    ],
  ),
  WorldDef(
    index: 5,
    name: 'Cintura di Asteroidi',
    brief:
        'Il suolo è fatto di rocce sospese nel vuoto. Muoviti con attenzione: nelle fenditure cadi tu, e ci finiscono anche colpi e spore.',
    hazard: Hazard.gaps,
    sky: const [Color(0xFF080808), Color(0xFF2B2418)],
    ground: const Color(0xFF7A6448),
    planet: const Color(0xFFB58A5A),
    levels: [
      LevelDef('6-1', 'Passo felpato', [_s(0, 1, .5), _s(4, 1, .5)]),
      LevelDef('6-2', 'Sul filo', [_s(0, 2, .3), _s(6, 2, .7)]),
      LevelDef('6-3', 'Frammenti', [_s(0, 3, .5)]),
      LevelDef('6-4', 'Vuoto cosmico', [_s(0, 3, .3), _s(10, 3, .7)]),
    ],
  ),
  WorldDef(
    index: 6,
    name: 'Luna Glaciale',
    brief:
        'Il ghiaccio è scivolosissimo: fermarsi e cambiare direzione richiede tempo. Dal soffitto si staccano stalattiti di ghiaccio: quando tremano, spostati!',
    hazard: Hazard.ice,
    sky: const [Color(0xFF0A1A2A), Color(0xFF3B6E8F)],
    ground: const Color(0xFFBFE6F5),
    planet: const Color(0xFFE8FBFF),
    levels: [
      LevelDef('7-1', 'Pattinaggio', [_s(0, 2, .5)]),
      LevelDef('7-2', 'Lastra sottile', [_s(0, 3, .5)]),
      LevelDef('7-3', 'Stalattiti', [_s(0, 2, .2), _s(4, 2, .5), _s(8, 2, .8)]),
      LevelDef('7-4', 'Era glaciale', [_s(0, 4, .5), _s(15, 2, .5)]),
    ],
  ),
  WorldDef(
    index: 7,
    name: 'Lato Oscuro',
    brief:
        'Buio quasi totale. Le spore più piccole, quando muoiono, lasciano spettri che ti inseguono e che i colpi non possono toccare. Avvicinati ai fari ai lati per accenderli: la loro luce dissolve gli spettri.',
    hazard: Hazard.dark,
    sky: const [Color(0xFF020205), Color(0xFF10101C)],
    ground: const Color(0xFF2E2E3A),
    planet: const Color(0xFF8888AA),
    levels: [
      LevelDef('8-1', 'Luci spente', [_s(0, 1, .5)]),
      LevelDef('8-2', 'Presenze', [_s(0, 2, .5)]),
      LevelDef('8-3', 'Infestazione', [_s(0, 2, .3), _s(8, 2, .7)]),
      LevelDef('8-4', 'Eclissi', [_s(0, 3, .5), _s(12, 2, .5)]),
    ],
  ),
  WorldDef(
    index: 8,
    name: 'Nucleo del Reattore',
    brief:
        'Le radiazioni hanno creato mutanti.\n• Rossi: respingono i colpi trasformandoli in fiammate; si possono colpire solo mentre toccano terra.\n• Ciano: a tratti diventano intangibili.\n• Viola: impazziti, cambiano direzione a caso.',
    hazard: Hazard.mutants,
    sky: const [Color(0xFF041A0E), Color(0xFF0F4A2A)],
    ground: const Color(0xFF34503E),
    planet: const Color(0xFF9DFF6B),
    levels: [
      LevelDef('9-1', 'Mutazione', [_s(0, 2, .5, _r)]),
      LevelDef('9-2', 'Fantasmi ciano', [_s(0, 2, .3, _c), _s(5, 2, .7, _c)]),
      LevelDef('9-3', 'Follia viola', [_s(0, 3, .5, _p)]),
      LevelDef('9-4', 'Fusione', [_s(0, 3, .3, _r), _s(6, 2, .7, _c), _s(12, 2, .5, _p)]),
    ],
  ),
];

/// Flat list of all campaign levels, in order.
final List<(WorldDef, LevelDef)> kAllLevels = [
  for (final w in kWorlds)
    for (final l in w.levels) (w, l),
];
