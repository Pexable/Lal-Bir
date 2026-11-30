import 'dart:math';
import 'dart:ui';
import 'package:flame_forge2d/flame_forge2d.dart';
import '../game/sfx.dart';
import 'objects.dart';
import 'player.dart';

enum EKind { patrol, bouncer, boss }

/// Black-ball enemies. patrol: rolls, stompable. bouncer: spiked & bouncy (never stomp, crush it).
/// boss: giant Black Orb that chases, jumps and slams; stomp it 5 times.
class Enemy extends GBody with ContactCallbacks {
  Enemy(this.kind, this.start, this.x0, this.x1);
  final EKind kind;
  final Vector2 start;
  final double x0, x1;
  late final double r = kind == EKind.boss ? 2.0 : kind == EKind.bouncer ? .8 : .7;
  late int hp = kind == EKind.boss ? 5 : 1;
  double dir = 1, inv = 0, jumpT = 2;

  @override
  Body createBody() {
    final b = mk(start.clone(), type: BodyType.dynamic, ad: .1);
    b.createFixture(FixtureDef(CircleShape()..radius = r,
        density: kind == EKind.boss ? 3 : 1, friction: .6, restitution: kind == EKind.bouncer ? .97 : .1));
    if (kind == EKind.boss) game.bossHp.value = hp;
    return b;
  }

  @override
  void update(double dt) {
    super.update(dt);
    inv -= dt;
    final p = body.position, v = body.linearVelocity;
    if (p.y > 40) removeFromParent();
    if (kind == EKind.boss) {
      dir = (game.player.body.position.x - p.x) >= 0 ? 1 : -1;
      body.linearVelocity = Vector2(dir * (2.5 + (5 - hp) * .8), v.y);
      body.angularVelocity = dir * 1.5;
      jumpT -= dt;
      if (jumpT <= 0 && v.y.abs() < .6) {
        body.linearVelocity = Vector2(v.x, -17);
        jumpT = 2.4;
        game.shake = .3;
        Sfx.play('boom');
      }
    } else {
      if (p.x < x0) dir = 1;
      if (p.x > x1) dir = -1;
      final sp = kind == EKind.patrol ? 3.0 : 3.5;
      body.linearVelocity = Vector2(dir * sp, v.y);
      if (kind == EKind.patrol) body.angularVelocity = dir * sp / r;
    }
  }

  void damage(int n) {
    if (inv > 0) return;
    hp -= n;
    inv = kind == EKind.boss ? .9 : 0;
    Sfx.play('squash');
    game.shake = kind == EKind.boss ? .5 : .15;
    if (kind == EKind.boss) game.bossHp.value = max(0, hp);
    if (hp <= 0) {
      Sfx.play('boom');
      game.burst(body.position, const Color(0xFF222222), kind == EKind.boss ? 60 : 16, speed: kind == EKind.boss ? 14 : 8);
      if (kind == EKind.boss) {
        game.burst(body.position, const Color(0xFFFF8A3D), 60, speed: 16);
        game.shake = 1.2;
        game.bossDefeated();
      }
      removeFromParent();
    }
  }

  @override
  void beginContact(Object other, Contact contact) {
    if (other is Player) {
      final stomp = kind != EKind.bouncer &&
          other.body.position.y < body.position.y - r * .45 &&
          other.body.linearVelocity.y > -1;
      if (stomp) {
        other.bounce();
        damage(1);
      } else {
        other.hurt((other.body.position.x - body.position.x).sign);
      }
    } else if (other is Crate) {
      if (other.body.linearVelocity.length > 4 && other.body.position.y < body.position.y) damage(1);
    } else if (other is Hammer) {
      if (other.speed > 5) damage(2);
    }
  }

  @override
  void render(Canvas c) {
    final flash = inv > 0 && (t * 24).floor() % 2 == 0;
    final p = Paint()
      ..shader = Gradient.radial(Offset(-r * .3, -r * .35), r * 1.4,
          flash ? const [Color(0xFFFFFFFF), Color(0xFFCCCCCC), Color(0xFF888888)] : const [Color(0xFF666677), Color(0xFF15151C), Color(0xFF000000)],
          const [0, .6, 1]);
    if (kind != EKind.patrol) {
      final spike = Paint()..color = const Color(0xFF30303A);
      final n = kind == EKind.boss ? 12 : 8;
      for (var i = 0; i < n; i++) {
        final a = i * 2 * pi / n, w = .22 * r / .8;
        c.drawPath(Path()
          ..moveTo(cos(a - w) * r, sin(a - w) * r)
          ..lineTo(cos(a) * r * 1.45, sin(a) * r * 1.45)
          ..lineTo(cos(a + w) * r, sin(a + w) * r), spike);
      }
    }
    c.drawCircle(Offset.zero, r, p);
    c.rotate(-body.angle);
    final toP = (game.player.body.position.x - body.position.x).sign * r * .06;
    final boss = kind == EKind.boss;
    for (final s in [-1.0, 1.0]) {
      final e = Offset(s * r * .36, -r * .08);
      c.drawOval(Rect.fromCenter(center: e, width: r * .5, height: r * .45), Paint()..color = const Color(0xFFFFFFFF));
      c.drawCircle(e + Offset(toP, r * .03), r * .12, Paint()..color = boss ? const Color(0xFFFF2020) : const Color(0xFFCC0000));
      c.drawLine(Offset(s * r * .72, -r * .5), Offset(s * r * .12, -r * .25),
          Paint()..color = const Color(0xFF000000)..strokeWidth = r * .14..strokeCap = StrokeCap.round);
    }
    c.drawArc(Rect.fromCenter(center: Offset(0, r * .45), width: r * .5, height: r * .3), pi, pi, false,
        Paint()..color = const Color(0xFFAA0000)..style = PaintingStyle.stroke..strokeWidth = r * .07);
  }
}
