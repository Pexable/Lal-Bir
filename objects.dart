import 'dart:math';
import 'dart:ui';
import 'package:flame/components.dart' hide World;
import 'package:flame_forge2d/flame_forge2d.dart';
import '../data/levels.dart';
import '../game/lal_bir_game.dart';
import '../game/sfx.dart';
import 'player.dart';

/// Base for every physics object: tiny helpers so subclasses stay short.
abstract class GBody extends BodyComponent<LalBirGame> {
  double t = 0;
  @override
  void update(double dt) {
    super.update(dt);
    t += dt;
  }

  Body mk(Vector2 pos, {BodyType type = BodyType.static, double angle = 0, double ad = 0}) =>
      world.createBody(BodyDef(userData: this, position: pos, type: type, angle: angle, angularDamping: ad));

  FixtureDef boxFx(double w, double h, {bool sensor = false, double density = 1, double friction = .8, Vector2? at}) =>
      FixtureDef(PolygonShape()..setAsBox(w / 2, h / 2, at ?? Vector2.zero(), 0),
          isSensor: sensor, density: density, friction: friction);
}

/// Solid ground made of quads (flat ground, ramps, platforms, walls, ceilings).
class Terrain extends GBody {
  Terrain(this.pieces, this.th);
  final List<List<double>> pieces;
  final Th th;

  @override
  Body createBody() {
    final b = mk(Vector2.zero());
    for (final p in pieces) {
      b.createFixture(FixtureDef(
          PolygonShape()..set([Vector2(p[0] - .02, p[1]), Vector2(p[2] + .02, p[3]), Vector2(p[2] + .02, p[4]), Vector2(p[0] - .02, p[4])]),
          friction: 1.0));
    }
    return b;
  }

  @override
  void render(Canvas c) {
    final vr = game.camera.visibleWorldRect;
    final dirt = Paint()..color = th.dirt;
    final speck = Paint()..color = const Color(0x22000000);
    final top = Paint()
      ..color = th.grass
      ..style = PaintingStyle.stroke
      ..strokeWidth = .45
      ..strokeCap = StrokeCap.round;
    for (final p in pieces) {
      if (p[2] < vr.left - 2 || p[0] > vr.right + 2) continue;
      c.drawPath(Path()..moveTo(p[0], p[1])..lineTo(p[2], p[3])..lineTo(p[2], p[4])..lineTo(p[0], p[4])..close(), dirt);
      final w = p[2] - p[0];
      for (var i = 0; i < w * 1.2; i++) {
        final fx = (sin(i * 12.9 + p[0]) * 43758.5).abs() % 1, fy = (sin(i * 78.2 + p[1]) * 2463.4).abs() % 1;
        final yt = p[1] + (p[3] - p[1]) * fx;
        c.drawCircle(Offset(p[0] + fx * w, yt + 1 + fy * min(6.0, max(0.5, p[4] - yt - 1.5))), .18, speck);
      }
      c.drawLine(Offset(p[0], p[1]), Offset(p[2], p[3]), top);
    }
  }
}

class Crate extends GBody {
  Crate(this.pos);
  final Vector2 pos;
  @override
  Body createBody() => mk(pos.clone(), type: BodyType.dynamic, ad: .5)..createFixture(boxFx(1.2, 1.2, density: .7, friction: .7));
  @override
  void render(Canvas c) {
    final r = Rect.fromCenter(center: Offset.zero, width: 1.2, height: 1.2);
    c.drawRect(r, Paint()..color = const Color(0xFFC28840));
    final s = Paint()
      ..color = const Color(0xFF6E4A1C)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .1;
    c.drawRect(r.deflate(.05), s);
    c.drawLine(Offset(-.55, -.55), Offset(.55, .55), s);
    c.drawLine(Offset(.55, -.55), Offset(-.55, .55), s);
  }
}

/// Plank pivoting on a fixed base (revolute joint with angle limits).
class Seesaw extends GBody {
  Seesaw(this.pos, this.len);
  final Vector2 pos;
  final double len;
  @override
  Body createBody() {
    final anchor = world.createBody(BodyDef(position: pos.clone()));
    final b = mk(pos.clone(), type: BodyType.dynamic)..createFixture(boxFx(len, .4, density: 1.2, friction: .9));
    world.createJoint(RevoluteJoint(RevoluteJointDef()
      ..initialize(anchor, b, pos.clone())
      ..enableLimit = true
      ..lowerAngle = -.45
      ..upperAngle = .45));
    return b;
  }
  @override
  void render(Canvas c) {
    c.save();
    c.rotate(-body.angle);
    c.drawPath(Path()..moveTo(0, 0)..lineTo(-.7, 1.6)..lineTo(.7, 1.6)..close(), Paint()..color = const Color(0xFF5A4630));
    c.restore();
    c.drawRect(Rect.fromCenter(center: Offset.zero, width: len, height: .4), Paint()..color = const Color(0xFFB8803C));
    c.drawRect(Rect.fromCenter(center: Offset.zero, width: len, height: .4),
        Paint()..color = const Color(0xFF6E4A1C)..style = PaintingStyle.stroke..strokeWidth = .08);
  }
}

/// Pendulum hammer: rod + heavy head hanging from a pivot. Crushes enemies, knocks the player.
class Hammer extends GBody {
  Hammer(this.pivot, this.len);
  final Vector2 pivot;
  final double len;
  double get speed => body.linearVelocity.length;
  @override
  Body createBody() {
    final anchor = world.createBody(BodyDef(position: pivot.clone()));
    final b = world.createBody(BodyDef(userData: this, position: pivot.clone(), angle: 1.1, type: BodyType.dynamic));
    b.createFixture(boxFx(.25, len, density: 1, at: Vector2(0, len / 2)));
    b.createFixture(FixtureDef(CircleShape()..radius = .9..position.setValues(0, len), density: 6, friction: .5));
    world.createJoint(RevoluteJoint(RevoluteJointDef()..initialize(anchor, b, pivot.clone())));
    return b;
  }
  @override
  void render(Canvas c) {
    c.drawRect(Rect.fromLTRB(-.12, 0, .12, len), Paint()..color = const Color(0xFF6E4A1C));
    c.drawCircle(Offset(0, len), .9, Paint()..color = const Color(0xFF7A7F8A));
    c.drawCircle(Offset(0, len), .9, Paint()..color = const Color(0xFF2B2E36)..style = PaintingStyle.stroke..strokeWidth = .12);
    c.drawCircle(Offset.zero, .22, Paint()..color = const Color(0xFF333333));
  }
}

class Star extends GBody with ContactCallbacks {
  Star(this.pos);
  final Vector2 pos;
  bool taken = false;
  @override
  Body createBody() => mk(pos.clone())..createFixture(FixtureDef(CircleShape()..radius = .5, isSensor: true));
  @override
  void beginContact(Object other, Contact contact) {
    if (other is Player && !taken) {
      taken = true;
      game.stars.value++;
      Sfx.play('star');
      game.burst(pos, const Color(0xFFFFD23F), 10, speed: 5);
      removeFromParent();
    }
  }
  @override
  void render(Canvas c) {
    c.translate(0, sin(t * 3 + pos.x) * .12);
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final a = -pi / 2 + i * pi / 5, rr = i.isOdd ? .22 : .5;
      i == 0 ? p.moveTo(cos(a) * rr, sin(a) * rr) : p.lineTo(cos(a) * rr, sin(a) * rr);
    }
    p.close();
    c.drawPath(p, Paint()..color = const Color(0xFFFFD23F));
    c.drawPath(p, Paint()..color = const Color(0xFFB8860B)..style = PaintingStyle.stroke..strokeWidth = .06);
  }
}

class DoorKey extends GBody with ContactCallbacks {
  DoorKey(this.pos);
  final Vector2 pos;
  bool taken = false;
  @override
  Body createBody() => mk(pos.clone())..createFixture(FixtureDef(CircleShape()..radius = .6, isSensor: true));
  @override
  void beginContact(Object other, Contact contact) {
    if (other is Player && !taken) {
      taken = true;
      game.hasKey.value = true;
      Sfx.play('key');
      game.unlockGates();
      removeFromParent();
    }
  }
  @override
  void render(Canvas c) {
    c.translate(0, sin(t * 4) * .15);
    final p = Paint()
      ..color = const Color(0xFFFFD23F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .16
      ..strokeCap = StrokeCap.round;
    c.drawCircle(Offset(0, -.3), .25, p);
    c.drawLine(Offset(0, -.05), Offset(0, .55), p);
    c.drawLine(Offset(0, .4), Offset(.25, .4), p);
  }
}

class Gate extends GBody {
  Gate(this.pos, this.w, this.h);
  final Vector2 pos;
  final double w, h;
  @override
  Body createBody() => mk(pos.clone())..createFixture(boxFx(w, h));
  void open() {
    game.burst(pos, const Color(0xFFB98CF0), 24);
    removeFromParent();
  }
  @override
  void render(Canvas c) {
    c.drawRect(Rect.fromCenter(center: Offset.zero, width: w, height: h), Paint()..color = const Color(0xFF6B3FA0));
    for (var y = -h / 2 + .5; y < h / 2; y += 1.2) {
      c.drawRect(Rect.fromLTWH(-w / 2, y, w, .25), Paint()..color = const Color(0xFFB98CF0));
    }
    c.drawCircle(Offset.zero, .35, Paint()..color = const Color(0xFFFFD23F));
  }
}

class Water extends GBody with ContactCallbacks {
  Water(this.pos, this.w, this.h, this.th);
  final Vector2 pos;
  final double w, h;
  final Th th;
  @override
  Body createBody() => mk(pos.clone())..createFixture(boxFx(w, h, sensor: true));
  @override
  void beginContact(Object other, Contact contact) {
    if (other is Player) other.drown();
    if (other is Crate) other.removeFromParent();
  }
  @override
  void render(Canvas c) {
    final p = Path()..moveTo(-w / 2, h / 2);
    for (var x = -w / 2; x <= w / 2; x += .5) {
      p.lineTo(x, -h / 2 + sin(x * 1.3 + t * 3) * .1);
    }
    p..lineTo(w / 2, h / 2)..close();
    c.drawPath(p, Paint()..color = th.water);
  }
}

class Goal extends GBody with ContactCallbacks {
  Goal(this.pos);
  final Vector2 pos;
  @override
  Body createBody() => mk(pos.clone())..createFixture(boxFx(1.4, 3, sensor: true));
  @override
  void beginContact(Object other, Contact contact) {
    if (other is Player) game.win();
  }
  @override
  void render(Canvas c) {
    c.drawRect(Rect.fromLTWH(-.1, -1.5, .2, 3), Paint()..color = const Color(0xFFEEEEEE));
    final f = Path()..moveTo(.1, -1.5)..lineTo(1.6 + sin(t * 6) * .12, -.9)..lineTo(.1, -.3)..close();
    c.drawPath(f, Paint()..color = const Color(0xFF2E9E3A));
    c.drawCircle(Offset(0, -1.5), .2, Paint()..color = const Color(0xFFFFD23F));
  }
}
