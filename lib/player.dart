import 'dart:math';
import 'dart:ui';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../game/sfx.dart';
import 'enemy.dart';
import 'objects.dart';

/// লাল বীর: red rigid-body ball with eyes, brows and a fluttering green cloth headband.
class Player extends GBody with ContactCallbacks {
  Player(this.start);
  final Vector2 start;
  static const r = .6;
  int ground = 0;
  double coyote = 0, inv = 0, rollT = 0, safeT = 0;
  double face = 1, _tx = -.5, _ty = .3;
  int mood = 0; // 0 determined, 1 surprised, 2 happy
  late Vector2 safe = start.clone();
  bool _respawn = false;

  @override
  Body createBody() {
    final b = mk(start.clone(), type: BodyType.dynamic, ad: 1.2);
    b.bullet = true;
    b.createFixture(FixtureDef(CircleShape()..radius = r, density: 1.2, friction: 1.0, restitution: .05));
    return b;
  }

  bool get grounded => ground > 0;
  bool _solid(Object o) => o is Terrain || o is Crate || o is Seesaw || o is Gate;
  @override
  void beginContact(Object other, Contact contact) {
    if (_solid(other)) ground++;
  }
  @override
  void endContact(Object other, Contact contact) {
    if (_solid(other)) ground = max(0, ground - 1);
  }

  void bounce() {
    body.linearVelocity = Vector2(body.linearVelocity.x, -11);
    Sfx.play('squash');
  }

  void hurt(double dir) {
    if (inv > 0 || game.finished) return;
    inv = 1.6;
    Sfx.play('hurt');
    game.shake = .35;
    body.linearVelocity = Vector2((dir == 0 ? 1 : dir) * 9, -9);
    game.loseLife();
  }

  void drown() {
    if (_respawn || game.finished) return;
    Sfx.play('splash');
    game.burst(body.position, const Color(0xFF55AAFF), 22);
    if (game.loseLife()) _respawn = true; // respawn is applied in update() (world is locked inside contacts)
  }

  @override
  void update(double dt) {
    super.update(dt);
    final inp = game.input;
    inv -= dt;
    if (_respawn) {
      _respawn = false;
      body.setTransform(safe.clone(), 0);
      body.linearVelocity = Vector2.zero();
      body.angularVelocity = 0;
      inv = 1.8;
    }
    if (body.position.y > 32) drown();
    final dir = game.finished ? 0 : ((inp.right ? 1 : 0) - (inp.left ? 1 : 0));
    final v = body.linearVelocity;
    if (dir != 0) {
      face = dir.toDouble();
      final w = body.angularVelocity;
      if (w * dir < 17) body.angularVelocity = w + dir * 60 * dt; // roll torque
      if (!grounded && v.x.abs() < 9) body.applyForce(Vector2(dir * body.mass * 16, 0));
    }
    coyote = grounded ? .12 : coyote - dt;
    if (!game.finished && inp.jumpBuf > 0 && coyote > 0) {
      body.linearVelocity = Vector2(v.x, -14);
      coyote = 0;
      inp.jumpBuf = 0;
      Sfx.play('jump');
      Sfx.play('flutter');
    }
    rollT -= dt;
    if (grounded && body.angularVelocity.abs() > 8 && rollT <= 0) {
      Sfx.play('roll');
      rollT = .25;
    }
    safeT = grounded ? safeT + dt : 0;
    if (safeT > .6) safe = body.position.clone();
    final near = game.world.children.query<Enemy>().any((e) => e.isMounted && (e.body.position - body.position).length < 4.5);
    mood = game.won ? 2 : (v.y > 10 || near) ? 1 : 0;
    // cloth tails: smoothed trailing direction, opposite to the motion (wind)
    final tx = (-face * .55 - v.x * .06).clamp(-1.7, 1.7), ty = (.3 - v.y * .035).clamp(-.4, 1.0);
    final k = min(1.0, dt * 9);
    _tx += (tx - _tx) * k;
    _ty += (ty - _ty) * k;
  }

  @override
  void render(Canvas c) {
    if (inv > 0 && (t * 20).floor() % 2 == 0) return; // blink while invulnerable
    final v = body.linearVelocity;
    final p = Paint()..shader = Gradient.radial(const Offset(-.2, -.25), r * 1.4,
        const [Color(0xFFFF8585), Color(0xFFD40000), Color(0xFF8A0000)], const [0, .7, 1]);
    c.drawCircle(Offset.zero, r, p);
    c.drawCircle(Offset.zero, r, Paint()..color = const Color(0xFF5A0000)..style = PaintingStyle.stroke..strokeWidth = .07);
    c.drawCircle(const Offset(.3, .25), .1, Paint()..color = const Color(0x33000000)); // roll marker
    c.rotate(-body.angle); // everything below stays upright
    // cloth tails (two ribbons from the knot at the back of the head)
    final knot = Offset(-face * r * .7, -r * .55);
    final green = Paint()..color = const Color(0xFF3DB04A);
    final dark = Paint()..color = const Color(0xFF1F6B2A)..style = PaintingStyle.stroke..strokeWidth = .04;
    final spd = (v.length / 12).clamp(0.0, 1.0);
    for (var i = 0; i < 2; i++) {
      final top = <Offset>[], bot = <Offset>[];
      for (var k = 0; k <= 6; k++) {
        final s = k / 6, w = .13 * (1 - .5 * s);
        final wave = sin(t * 14 + s * 5 + i * 1.7) * .1 * s * (.4 + spd);
        final x = knot.dx + _tx * s * (1 + i * .18), y = knot.dy + _ty * s + i * .12 * s + wave;
        top.add(Offset(x, y - w));
        bot.add(Offset(x, y + w));
      }
      final path = Path()..moveTo(top[0].dx, top[0].dy);
      for (final o in top.skip(1)) { path.lineTo(o.dx, o.dy); }
      for (final o in bot.reversed) { path.lineTo(o.dx, o.dy); }
      path.close();
      c.drawPath(path, green);
      c.drawPath(path, dark);
    }
    // headband across the forehead
    final band = Rect.fromCircle(center: Offset.zero, radius: r * .86);
    c.drawArc(band, -pi * .9, pi * .8, false, Paint()..color = const Color(0xFF2E9E3A)..style = PaintingStyle.stroke..strokeWidth = .24);
    c.drawArc(band, -pi * .9, pi * .8, false, dark);
    c.drawCircle(knot, .11, green);
    // face
    final fx = face * .08, line = Paint()..color = const Color(0xFF300000)..style = PaintingStyle.stroke..strokeWidth = .06..strokeCap = StrokeCap.round;
    final look = Offset((v.x / 10).clamp(-1.0, 1.0) * .05, (v.y / 15).clamp(-1.0, 1.0) * .05);
    if (mood == 2) {
      for (final sx in [-.2, .2]) {
        c.drawArc(Rect.fromCenter(center: Offset(sx + fx, 0), width: .26, height: .26), pi, pi, false, line);
      }
      c.drawArc(Rect.fromCenter(center: const Offset(0, .2), width: .36, height: .3), .1, pi - .2, false, line);
    } else {
      final sur = mood == 1;
      for (final sx in [-.2, .2]) {
        final ctr = Offset(sx + fx, -.02);
        c.drawOval(Rect.fromCenter(center: ctr, width: sur ? .3 : .26, height: sur ? .38 : .32), Paint()..color = const Color(0xFFFFFFFF));
        c.drawCircle(ctr + look, sur ? .06 : .08, Paint()..color = const Color(0xFF111111));
        final m = sx < 0 ? 1.0 : -1.0; // mirror left/right brow
        if (sur) {
          c.drawLine(Offset(sx + fx - m * .12, -.32), Offset(sx + fx + m * .12, -.34), line);
        } else {
          c.drawLine(Offset(sx + fx - m * .13, -.3), Offset(sx + fx + m * .13, -.18), line);
        }
      }
      if (sur) {
        c.drawCircle(const Offset(0, .3), .07, line);
      } else {
        c.drawLine(const Offset(-.1, .3), const Offset(.1, .3), line);
      }
    }
  }
}
