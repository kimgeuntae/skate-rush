import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'game.dart';

const ink = Color(0xff101b32);
const mint = Color(0xff5cf5d0);
const coral = Color(0xffff735b);
const cream = Color(0xffffe4aa);

class SkateScene extends CustomPainter {
  SkateScene(this.game, this.time);
  final SkateGame game;
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final s = _Scene(canvas, size, game, time);
    s.draw();
  }

  @override
  bool shouldRepaint(covariant SkateScene oldDelegate) => true;
}

class _Scene {
  _Scene(this.c, this.size, this.game, this.t);
  final Canvas c;
  final Size size;
  final SkateGame game;
  final double t;
  double get w => size.width;
  double get h => size.height;
  double get horizon => h * .28;
  double get playerY => h * .80;
  double get road => min(w * .94, h * .98);
  double get center => w / 2;
  double get travel => game.distance;

  Paint paint(Color color) => Paint()..color = color;
  void rect(double x, double y, double width, double height, Color color) {
    c.drawRect(Rect.fromLTWH(x, y, width, height), paint(color));
  }

  void oval(double x, double y, double rx, double ry, Color color) {
    c.drawOval(
      Rect.fromCenter(center: Offset(x, y), width: rx * 2, height: ry * 2),
      paint(color),
    );
  }

  void poly(List<Offset> points, Color color) {
    final p = Path()..addPolygon(points, true);
    c.drawPath(p, paint(color));
  }

  void line(Offset a, Offset b, Color color, double width) {
    c.drawLine(
      a,
      b,
      paint(color)
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  double scale(double z) => 1 / (1 + z / 18);
  double yAt(double z) => horizon + (playerY - horizon) * scale(z);
  double xAt(double laneOffset, double z) =>
      center + laneOffset * road / 3 * scale(z);
  Offset edge(double side, double z) =>
      Offset(center + side * road / 2 * scale(z), yAt(z));

  void draw() {
    if (w <= 0 || h <= 0) return;
    c.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff182344), Color(0xff824766), Color(0xffffad78)],
          stops: [0, .64, 1],
        ).createShader(Rect.fromLTWH(0, 0, w, horizon * 1.5)),
    );
    final sunR = min(w * .145, h * .095);
    final sun = Offset(w * .72, horizon * .69);
    oval(sun.dx, sun.dy, sunR, sunR, cream);
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: sun, radius: sunR)));
    for (int i = 0; i < 5; i++) {
      rect(
        sun.dx - sunR,
        sun.dy + sunR * (.12 + i * .19),
        sunR * 2,
        1.5 + i * .65,
        const Color(0xffd87970),
      );
    }
    c.restore();
    // Distant silhouettes and an illuminated city skyline.
    for (int layer = 0; layer < 2; layer++) {
      final rand = Random(71 + layer);
      double x = -12;
      while (x < w) {
        final bw = 15 + rand.nextDouble() * (layer == 0 ? 32 : 23);
        final bh = (12 + rand.nextDouble() * (layer == 0 ? 42 : 32)) * h / 760;
        final bottom = horizon + layer * 8;
        rect(
          x,
          bottom - bh,
          bw - 2,
          bh + 5,
          layer == 0 ? const Color(0xff514266) : const Color(0xff303454),
        );
        if (layer == 1) {
          for (double xx = x + 5; xx < x + bw - 4; xx += 7) {
            for (double yy = bottom - bh + 6; yy < bottom - 3; yy += 8) {
              if (rand.nextBool()) {
                rect(xx, yy, 2, 3, cream.withValues(alpha: .68));
              }
            }
          }
        }
        x += bw;
      }
    }
    rect(0, horizon + 9, w, h - horizon, const Color(0xffbb746d));
    // Road, shoulders and lane markings share the same perspective projection.
    const near = -7.0;
    const far = 150.0;
    poly([
      edge(-1.14, far),
      edge(1.14, far),
      edge(1.14, near),
      edge(-1.14, near),
    ], coral);
    poly([
      edge(-1.06, far),
      edge(1.06, far),
      edge(1.06, near),
      edge(-1.06, near),
    ], cream);
    poly([
      edge(-1, far),
      edge(1, far),
      edge(1, near),
      edge(-1, near),
    ], const Color(0xff26334a));
    for (int i = -1; i <= 1; i += 2) {
      final side = i.toDouble();
      line(
        edge(side * .94, far),
        edge(side * .94, near),
        mint.withValues(alpha: .7),
        1.7,
      );
    }
    final offset = travel % 7;
    for (double z = -7 - offset; z < 145; z += 7) {
      if (z < -7) continue;
      for (final side in [-1.0, 1.0]) {
        final a = edge(side * .66, z);
        final b = edge(side * .66, z + 2.7);
        line(
          a,
          b,
          const Color(0xffffdfad).withValues(alpha: .82),
          max(1, 3 * scale(z)),
        );
        poly([
          edge(side * 1.065, z),
          edge(side * 1.14, z),
          edge(side * 1.14, z + 2),
          edge(side * 1.065, z + 2),
        ], ink);
      }
      if (z > 0) {
        final xx = sin(z * 8) * .78;
        line(
          Offset(xAt(xx, z), yAt(z)),
          Offset(xAt(xx, z + 1.3), yAt(z + 1.3)),
          Colors.white.withValues(alpha: .09),
          max(.7, scale(z) * 1.5),
        );
      }
    }
    // Roadside palms and reflectors travel toward the camera.
    final palmOffset = travel % 15;
    for (double z = 120 - palmOffset; z > -4; z -= 15) {
      for (final side in [-1.0, 1.0]) {
        final k = scale(z);
        final base = edge(side * 1.32, z);
        palm(base, k * min(1.2, h / 750), side);
      }
    }
    final visible = game.obstacles.where((o) => o.z > -5 && o.z < 145).toList()
      ..sort((a, b) => b.z.compareTo(a.z));
    for (final o in visible) {
      obstacle(o);
    }
    skater();
  }

  void palm(Offset base, double k, double side) {
    if (k <= 0) return;
    final top = base + Offset(side * 12 * k, -94 * k);
    line(base, top, const Color(0xff51384b), 6 * k);
    for (int j = 0; j < 5; j++) {
      final a = j * pi / 4 + .12;
      final tip = top + Offset(cos(a) * 35 * k, (sin(a) * 13 - 6) * k);
      poly([
        top,
        top + Offset(cos(a) * 17 * k, -15 * k),
        tip,
      ], const Color(0xff285f59));
    }
  }

  void obstacle(Obstacle o) {
    final z = o.z;
    final k = scale(z);
    final x = xAt(o.lane - 1.0, z);
    final y = yAt(z);
    final bw = road / 3 * .69 * k;
    final bh = min(45.0, road * .15) * k;
    oval(x, y, bw * .61, 5 * k, ink.withValues(alpha: .42));
    if (o.kind == ObstacleKind.low) {
      rect(x - bw / 2, y - bh, bw, bh, const Color(0xffe85c43));
      poly([
        Offset(x - bw / 2, y - bh),
        Offset(x - bw * .37, y - bh * 1.27),
        Offset(x + bw * .63, y - bh * 1.27),
        Offset(x + bw / 2, y - bh),
      ], const Color(0xffffa268));
      poly([
        Offset(x + bw / 2, y - bh),
        Offset(x + bw * .63, y - bh * 1.27),
        Offset(x + bw * .63, y - bh * .25),
        Offset(x + bw / 2, y),
      ], const Color(0xff9a3c39));
      line(
        Offset(x - bw * .36, y - bh * .18),
        Offset(x + bw * .36, y - bh * .82),
        cream,
        max(1, 3 * k),
      );
      line(
        Offset(x + bw * .36, y - bh * .18),
        Offset(x - bw * .36, y - bh * .82),
        cream,
        max(1, 3 * k),
      );
    } else {
      final bottom = y - bh * 1.52;
      for (final dx in [-bw * .49, bw * .49]) {
        line(
          Offset(x + dx, y),
          Offset(x + dx, bottom - bh * .72),
          const Color(0xff29495a),
          max(1, 5 * k),
        );
      }
      rect(
        x - bw / 2,
        bottom - bh * .77,
        bw,
        bh * .77,
        const Color(0xff1ba997),
      );
      rect(x - bw / 2, bottom - bh * .77, bw, bh * .13, mint);
      for (int i = 0; i < 3; i++) {
        final xx = x - bw * .32 + i * bw * .32;
        line(
          Offset(xx - bw * .08, bottom - bh * .23),
          Offset(xx, bottom - bh * .46),
          cream,
          max(1, 2.4 * k),
        );
        line(
          Offset(xx, bottom - bh * .46),
          Offset(xx + bw * .08, bottom - bh * .23),
          cream,
          max(1, 2.4 * k),
        );
      }
    }
  }

  void skater() {
    final unit = (min(w / 390, h / 720)).clamp(.65, 1.55);
    final x = xAt(game.lane - 1, 0);
    final jump = game.jumpHeight;
    final crouch = game.crouchAmount;
    final lean = (game.targetLane - game.lane).clamp(-1.0, 1.0);
    final bob = sin(t * 10) * 1.3 * (1 - jump);
    final y = playerY + 9 * unit;
    oval(
      x,
      y,
      32 * unit * (1 - jump * .3),
      8 * unit,
      ink.withValues(alpha: .52 - jump * .22),
    );
    c.save();
    c.translate(x, y - (jump * 66 + bob) * unit);
    c.scale(unit);
    c.rotate(-lean * .18);
    // Board and spinning wheels.
    c.save();
    c.rotate(-sin(jump * pi) * .18);
    for (final wx in [-22.0, 22.0]) {
      oval(wx, -1, 5, 5, cream);
      line(
        Offset(wx + cos(t * 24) * 2, -1 + sin(t * 24) * 2),
        Offset(wx - cos(t * 24) * 2, -1 - sin(t * 24) * 2),
        coral,
        1.5,
      );
    }
    final deck = Path()
      ..moveTo(-34, -10)
      ..quadraticBezierTo(-29, -3, -21, -4)
      ..lineTo(22, -4)
      ..quadraticBezierTo(31, -4, 35, -12)
      ..lineTo(27, -9)
      ..lineTo(-26, -9)
      ..close();
    c.drawPath(deck, paint(coral));
    line(const Offset(-23, -9), const Offset(24, -9), mint, 2);
    c.restore();
    // Joint positions compress as the knees bend.
    final bend = max(crouch, jump * .75);
    final hip = Offset(-2, -47 + bend * 15);
    final knee1 = Offset(-17 - bend * 5, -27 + bend * 5);
    final knee2 = Offset(15 + bend * 5, -30 + bend * 8);
    line(hip, knee1, const Color(0xff24304b), 10);
    line(knee1, const Offset(-17, -11), const Color(0xff344664), 8);
    line(hip, knee2, const Color(0xff344664), 10);
    line(knee2, const Offset(17, -11), const Color(0xff465675), 8);
    line(const Offset(-23, -11), const Offset(-11, -11), cream, 5);
    line(const Offset(11, -11), const Offset(24, -11), cream, 5);
    c.save();
    c.translate(hip.dx, hip.dy);
    c.rotate(-.08 - crouch * .27 + lean * .10);
    final hoodie = Path()
      ..moveTo(-15, 2)
      ..lineTo(-13, -25)
      ..quadraticBezierTo(0, -34, 14, -24)
      ..lineTo(15, 2)
      ..close();
    c.drawPath(hoodie, paint(mint));
    line(const Offset(-10, -24), Offset(-24, -12 - crouch * 3), mint, 8);
    line(Offset(-24, -12 - crouch * 3), const Offset(-31, -15), cream, 5);
    line(const Offset(11, -24), Offset(23, -17 + crouch * 2), mint, 8);
    line(Offset(23, -17 + crouch * 2), const Offset(31, -20), cream, 5);
    oval(0, -31, 9, 5, const Color(0xff259a87));
    oval(0, -39, 10, 11, cream);
    oval(0, -45, 13, 9, coral);
    line(
      const Offset(-12, -42),
      const Offset(12, -42),
      const Color(0xffc74c48),
      2,
    );
    line(const Offset(-4, -49), const Offset(3, -50), cream, 2);
    c.restore();
    c.restore();
  }
}
