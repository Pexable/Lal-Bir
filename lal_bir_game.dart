import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart' hide World;
import 'package:flame/particles.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/foundation.dart';
import '../components/enemy.dart';
import '../components/objects.dart';
import '../components/player.dart';
import '../data/levels.dart';
import 'sfx.dart';

class GameInput {
  bool left = false, right = false;
  double jumpBuf = 0;
  void jump() => jumpBuf = .14;
  void tick(double dt) {
    if (jumpBuf > 0) jumpBuf -= dt;
  }
}

class LalBirGame extends Forge2DGame {
  LalBirGame({required this.levelIndex}) : super(gravity: Vector2(0, 28));
  final int levelIndex;
  LevelDef get def => Levels.all[levelIndex];
  final input = GameInput();
  late Player player;
  final lives = ValueNotifier<int>(3), stars = ValueNotifier<int>(0), bossHp = ValueNotifier<int>(0), hasKey = ValueNotifier<bool>(false);
  bool finished = false, won = false;
  double shake = 0;
  final _rnd = Random();

  int get totalStars => def.stars.length;
  @override
  Color backgroundColor() => themes[def.theme].skyBot;

  Vector2 _v(List<double> p) => Vector2(p[0], p[1]);

  @override
  Future<void> onLoad() async {
    camera.viewfinder.zoom = size.y / 16;
    camera.backdrop.add(Backdrop());
    final d = def, th = themes[d.theme];
    world.add(Terrain(d.terrain, th));
    for (final w in d.water) { world.add(Water(Vector2(w[0], w[1]), w[2], w[3], th)); }
    for (final c in d.crates) { world.add(Crate(_v(c))); }
    for (final s in d.seesaws) { world.add(Seesaw(Vector2(s[0], s[1]), s[2])); }
    for (final h in d.hammers) { world.add(Hammer(Vector2(h[0], h[1]), h[2])); }
    for (final g in d.gates) { world.add(Gate(Vector2(g[0], g[1]), g[2], g[3])); }
    for (final k in d.keys) { world.add(DoorKey(_v(k))); }
    for (final s in d.stars) { world.add(Star(_v(s))); }
    for (final e in d.enemies) { world.add(Enemy(EKind.values[e[0].toInt()], Vector2(e[1], e[2]), e[3], e[4])); }
    if (d.goal != null) world.add(Goal(_v(d.goal!)));
    player = Player(_v(d.start));
    world.add(player);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    camera.viewfinder.zoom = size.y / 16; // always show 16 m of height
  }

  /// Returns true if the player is still alive.
  bool loseLife() {
    lives.value--;
    if (lives.value <= 0) {
      finished = true;
      overlays.add('over');
      return false;
    }
    return true;
  }

  void win() {
    if (finished) return;
    finished = true;
    won = true;
    Sfx.play('win');
    burst(player.body.position, const Color(0xFFFFD23F), 40);
    overlays.add('win');
  }

  void bossDefeated() => world.add(Goal(_v(def.goalAfterBoss)));
  void unlockGates() {
    for (final g in world.children.query<Gate>()) { g.open(); }
  }

  void burst(Vector2 pos, Color color, int n, {double speed = 8}) {
    world.add(ParticleSystemComponent(
      position: pos.clone(),
      particle: Particle.generate(
        count: n,
        lifespan: .9,
        generator: (i) {
          final a = _rnd.nextDouble() * 2 * pi, s = speed * (.3 + _rnd.nextDouble());
          return AcceleratedParticle(
              acceleration: Vector2(0, 20),
              speed: Vector2(cos(a) * s, sin(a) * s - 4),
              child: CircleParticle(radius: .12 + _rnd.nextDouble() * .12, paint: Paint()..color = color));
        },
      ),
    ));
  }

  @override
  void update(double dt) {
    super.update(dt);
    input.tick(dt);
    if (!player.isMounted) return;
    final p = player.body.position, half = size.x / camera.viewfinder.zoom / 2;
    final cx = def.width > 2 * half ? (p.x + player.body.linearVelocity.x * .15).clamp(half, def.width - half).toDouble() : def.width / 2;
    final target = Vector2(cx, (p.y - 1).clamp(2.0, 6.0).toDouble());
    final cur = camera.viewfinder.position;
    var next = cur + (target - cur) * min(1.0, dt * 6);
    if (shake > 0) {
      shake -= dt;
      next += Vector2((_rnd.nextDouble() - .5) * shake * 2, (_rnd.nextDouble() - .5) * shake * 2);
    }
    camera.viewfinder.position = next;
  }
}

/// Parallax background drawn behind the world (screen space).
class Backdrop extends Component with HasGameReference<LalBirGame> {
  @override
  void render(Canvas c) {
    final s = game.size, th = themes[game.def.theme], cx = game.camera.viewfinder.position.x * game.camera.viewfinder.zoom;
    c.drawRect(Rect.fromLTWH(0, 0, s.x, s.y), Paint()..shader = Gradient.linear(Offset.zero, Offset(0, s.y), [th.skyTop, th.skyBot]));
    if (game.def.theme == 4) {
      final p = Paint()..color = const Color(0xCCFFFFFF);
      for (var i = 0; i < 80; i++) {
        final x = ((i * 137.5 - cx * (.03 + (i % 3) * .03)) % s.x + s.x) % s.x;
        c.drawRect(Rect.fromLTWH(x, (i * 53) % (s.y * .8), 2, 2), p);
      }
    }
    _ridge(c, s, th.hill1, cx * .2, .68, .16, 170);
    _ridge(c, s, th.hill2, cx * .4, .8, .12, 110);
  }

  void _ridge(Canvas c, Vector2 s, Color col, double off, double base, double amp, double wl) {
    final p = Path()..moveTo(0, s.y);
    for (var x = 0.0; x <= s.x + 20; x += 20) {
      p.lineTo(x, s.y * base - s.y * amp * (.5 + .5 * sin((x + off) / wl) * cos((x + off) / (wl * 2.3))));
    }
    p..lineTo(s.x + 20, s.y)..close();
    c.drawPath(p, Paint()..color = col);
  }
}
