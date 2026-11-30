import 'dart:ui';

String bn(int n) => n.toString().replaceAllMapped(RegExp(r'\d'), (m) => '০১২৩৪৫৬৭৮৯'[int.parse(m[0]!)]);

class Th {
  final Color skyTop, skyBot, dirt, grass, hill1, hill2, water;
  const Th(this.skyTop, this.skyBot, this.dirt, this.grass, this.hill1, this.hill2, this.water);
}

const themes = <Th>[
  Th(Color(0xFF6EC6FF), Color(0xFFE3F5FF), Color(0xFF8B5A2B), Color(0xFF4CAF50), Color(0xFF8FD48A), Color(0xFF5FB563), Color(0xBB288CEB)),
  Th(Color(0xFF9BE3A0), Color(0xFFEAF9C9), Color(0xFF6B4423), Color(0xFF2E8B3A), Color(0xFF3F9A4C), Color(0xFF2C6E3A), Color(0xBB1E78C8)),
  Th(Color(0xFF16101F), Color(0xFF2C2338), Color(0xFF4D4260), Color(0xFF7D6E94), Color(0xFF2A2038), Color(0xFF1A1226), Color(0xBB286EC8)),
  Th(Color(0xFF262A36), Color(0xFF4B5060), Color(0xFF505566), Color(0xFF8F96A8), Color(0xFF3A3D4A), Color(0xFF2A2C36), Color(0xBB5AE63C)),
  Th(Color(0xFF04051A), Color(0xFF1B1048), Color(0xFF2F2160), Color(0xFF8A6BFF), Color(0xFF2A1A5E), Color(0xFF140C30), Color(0xBBA03CFF)),
];

/// Terrain piece = [x0, yTop0, x1, yTop1, yBottom]; ground surface is y = 10 (y grows downward, units = metres).
List<double> gr(double a, double b, {double y0 = 10, double y1 = 10}) => [a, y0, b, y1, 24];
List<double> pf(double a, double b, double y) => [a, y, b, y, y + 0.7];

/// Lists use: water [cx,cy,w,h]; crates/stars/keys [x,y]; gates [cx,cy,w,h];
/// enemies [kind(0 patrol,1 spiked bouncer,2 boss), x, y, minX, maxX]; hammers [pivotX,pivotY,length]; seesaws [x,y,length].
class LevelDef {
  final String name;
  final int theme;
  final double width;
  final List<double> start;
  final List<List<double>> terrain, water, crates, stars, enemies, hammers, seesaws, keys, gates;
  final List<double>? goal;
  final bool boss;
  List<double> get goalAfterBoss => [25, 8.5];
  LevelDef({required this.name, required this.theme, required this.width, required this.start, required this.terrain,
    this.water = const [], this.crates = const [], this.stars = const [], this.enemies = const [],
    this.hammers = const [], this.seesaws = const [], this.keys = const [], this.gates = const [], this.goal, this.boss = false});
}

class Levels {
  static final List<LevelDef> all = [
    LevelDef(name: 'প্রান্তর', theme: 0, width: 120, start: [3, 8.5],
      terrain: [gr(0, 30), gr(30, 40, y1: 6), gr(40, 50, y0: 6, y1: 6), gr(50, 60, y0: 6), gr(60, 78), gr(84, 118)],
      water: [[81, 12, 8, 4]],
      crates: [[18, 9.4], [66, 9.4], [66, 8.2]],
      stars: [[12, 8], [35, 6], [45, 3.8], [55, 6], [72, 8], [81, 6.5], [95, 8], [105, 8]],
      enemies: [[0, 46, 5.3, 41, 49], [0, 100, 9.3, 88, 112]],
      goal: [114, 8.5]),
    LevelDef(name: 'বন', theme: 1, width: 140, start: [3, 8.5],
      terrain: [gr(0, 35), gr(35, 45, y1: 8), gr(45, 75, y0: 8, y1: 8), gr(75, 85, y0: 8), gr(85, 110), gr(116, 138)],
      water: [[113, 12, 8, 4]],
      crates: [[28, 9.4], [105, 9.4]],
      hammers: [[60, -0.5, 6.5], [98, 1.5, 6.5]],
      stars: [[15, 8], [40, 6.5], [52, 5], [65, 6], [78, 7.5], [95, 8], [113, 6.5], [125, 8]],
      enemies: [[0, 22, 9.3, 10, 32], [1, 52, 7, 47, 70], [0, 90, 9.3, 86, 108], [1, 125, 9, 118, 136]],
      goal: [134, 8.5]),
    LevelDef(name: 'গুহা', theme: 2, width: 140, start: [3, 8.5],
      terrain: [[0, -14, 140, -14, -6], gr(0, 25), gr(25, 40, y1: 4), gr(40, 48, y0: 4, y1: 4), gr(48, 62, y0: 4), gr(62, 100), gr(106, 140)],
      water: [[103, 12, 8, 4]],
      crates: [[75, 9.4]],
      keys: [[44, 2.3]],
      gates: [[120, 2, 1.2, 16]],
      stars: [[12, 8], [32, 6], [44, 0.8], [55, 6], [80, 8], [103, 6], [112, 8], [128, 8]],
      enemies: [[0, 70, 9.3, 64, 98], [0, 112, 9.3, 108, 118]],
      goal: [136, 8.5]),
    LevelDef(name: 'সী-স ও হাতুড়ি', theme: 3, width: 100, start: [3, 8.5],
      terrain: [gr(0, 16), pf(20, 25, 9), pf(42, 47, 8.5), pf(49, 57, 8.5), pf(60, 64, 7), gr(68, 98)],
      water: [[42, 13, 52, 5]],
      seesaws: [[34, 8.5, 9]],
      hammers: [[53, 1.5, 5.5]],
      stars: [[22, 7.5], [34, 6.5], [44, 7], [53, 7], [62, 5.5], [75, 8]],
      enemies: [[0, 85, 9.3, 72, 93]],
      goal: [95, 8.5]),
    LevelDef(name: 'বস যুদ্ধ', theme: 4, width: 50, start: [4, 8.5], boss: true,
      terrain: [gr(0, 50), [-2, -30, 0, -30, 30], [50, -30, 52, -30, 30], pf(8, 14, 6.5), pf(36, 42, 6.5), pf(22, 28, 3.5)],
      crates: [[25, 9.4]],
      stars: [[11, 5], [25, 2.3], [39, 5]],
      enemies: [[2, 40, 8, 2, 48]]),
  ];
}
