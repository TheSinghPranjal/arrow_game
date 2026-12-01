import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'home_doodles.dart';

/// Navy ink used by the level-select screen's chunky cartoon style.
const levelsNavy = Color(0xFF14254A);

/// Bright sky: blue gradient, sunburst rays from the top, faint stars and
/// clouds peeking in from the sides.
class LevelsSkyPainter extends CustomPainter {
  const LevelsSkyPainter();

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final rect = Offset.zero & s;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2DB2F2), Color(0xFF4BC3F6), Color(0xFF39BAF4)],
          stops: [0, 0.45, 1],
        ).createShader(rect),
    );

    // Sunburst rays from just above the title.
    final o = Offset(w / 2, h * 0.08);
    final rayPaint = Paint()..color = Colors.white.withValues(alpha: 0.09);
    const n = 18;
    final len = math.max(w, h) * 1.4;
    for (var i = 0; i < n; i++) {
      final a = i * 2 * math.pi / n;
      final da = math.pi / n * 0.5;
      canvas.drawPath(
        Path()
          ..moveTo(o.dx, o.dy)
          ..lineTo(o.dx + math.cos(a - da) * len, o.dy + math.sin(a - da) * len)
          ..lineTo(o.dx + math.cos(a + da) * len, o.dy + math.sin(a + da) * len)
          ..close(),
        rayPaint,
      );
    }
    // Soft glow around the burst centre.
    canvas.drawCircle(
      o,
      w * 0.6,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white.withValues(alpha: 0.18), Colors.white.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: o, radius: w * 0.6)),
    );

    // Faint stars.
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.16);
    for (final (u, v, r) in [(0.2, 0.05, 0.022), (0.8, 0.055, 0.02), (0.42, 0.965, 0.022), (0.57, 0.955, 0.02)]) {
      _star(canvas, Offset(u * w, v * h), r * w, starPaint);
    }

    // Clouds peeking from the edges beside the legend.
    _softCloud(canvas, Offset(w * 0.02, h * 0.17), w * 0.2);
    _softCloud(canvas, Offset(w * 1.0, h * 0.165), w * 0.2);
  }

  static void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final p = Path();
    for (var i = 0; i < 10; i++) {
      final rr = i.isEven ? r : r * 0.48;
      final a = -math.pi / 2 + i * math.pi / 5;
      final q = c + Offset(rr * math.cos(a), rr * math.sin(a));
      i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
    }
    canvas.drawPath(p..close(), paint);
  }

  static void _softCloud(Canvas canvas, Offset c, double w) {
    var cloud = Path();
    for (final (du, dv, r) in [(-0.3, 0.05, 0.22), (0.0, -0.08, 0.3), (0.3, 0.04, 0.22), (0.0, 0.12, 0.2)]) {
      cloud = Path.combine(
        PathOperation.union,
        cloud,
        Path()..addOval(Rect.fromCircle(center: c + Offset(du * w, dv * w), radius: r * w)),
      );
    }
    cloud = Path.combine(
      PathOperation.intersect,
      cloud,
      Path()..addRect(Rect.fromLTRB(c.dx - w, c.dy - w, c.dx + w, c.dy + w * 0.18)),
    );
    canvas.drawPath(cloud, Paint()..color = const Color(0xFFE6F6FE));
    canvas.drawPath(cloud, Doodle.stroke(w * 0.012, const Color(0xFF8FCBEA)));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Glossy green bushes along the bottom edge, drawn over the grid.
class LevelsBushesPainter extends CustomPainter {
  const LevelsBushesPainter();

  /// Height of the bush band as a fraction of screen width.
  static const heightFraction = 0.2;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    Offset p(double u, double fromBottom) => Offset(u * w, h - fromBottom * w);

    void clump(List<(double, double, double)> balls, Color base, Color light) {
      var path = Path();
      for (final (u, v, r) in balls) {
        path = Path.combine(PathOperation.union, path, Path()..addOval(Rect.fromCircle(center: p(u, v), radius: r * w)));
      }
      path = Path.combine(PathOperation.union, path, Path()..addRect(Rect.fromLTRB(-10, h - 0.04 * w, w + 10, h + 10)));
      final bounds = path.getBounds();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [light, base],
          ).createShader(bounds),
      );
      for (final (u, v, r) in balls) {
        canvas.drawCircle(
          p(u - r * 0.3, v + r * 0.35),
          r * w * 0.32,
          Paint()..color = Colors.white.withValues(alpha: 0.22),
        );
      }
      canvas.drawPath(path, Doodle.stroke(w * 0.007, const Color(0xFF1F6A1C)));
    }

    // Back row, darker.
    clump(
      [(0.02, 0.12, 0.09), (0.14, 0.09, 0.08), (0.86, 0.1, 0.08), (0.98, 0.13, 0.09)],
      const Color(0xFF2F9A25),
      const Color(0xFF52C23C),
    );
    // Front row.
    clump(
      [
        (0.06, 0.06, 0.08),
        (0.2, 0.04, 0.07),
        (0.33, 0.02, 0.06),
        (0.5, 0.01, 0.06),
        (0.67, 0.02, 0.06),
        (0.8, 0.04, 0.07),
        (0.94, 0.06, 0.08),
      ],
      const Color(0xFF3DAE2E),
      const Color(0xFF7EDB4F),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Chunky cartoon card: thick navy outline, a darker "depth" lip along the
/// bottom and a soft highlight across the top.
class ChunkyCardPainter extends CustomPainter {
  const ChunkyCardPainter({
    required this.color,
    required this.lip,
    this.radius = 18,
    this.depth = 6,
    this.pressed = false,
    this.outline = 2.6,
  });

  final Color color;
  final Color lip;
  final double radius;
  final double depth;
  final bool pressed;
  final double outline;

  @override
  void paint(Canvas canvas, Size s) {
    final d = pressed ? depth * 0.35 : depth;
    final inset = outline / 2;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTRB(inset, inset + (depth - d), s.width - inset, s.height - inset),
      Radius.circular(radius),
    );
    final face = RRect.fromRectAndRadius(
      Rect.fromLTRB(inset, inset + (depth - d), s.width - inset, s.height - inset - d),
      Radius.circular(radius),
    );
    // Drop shadow.
    canvas.drawRRect(body.shift(const Offset(0, 2.5)), Paint()..color = levelsNavy.withValues(alpha: 0.25));
    canvas.drawRRect(body, Paint()..color = lip);
    canvas.drawRRect(face, Paint()..color = color);
    // Top highlight.
    final hl = RRect.fromRectAndRadius(
      Rect.fromLTRB(face.left + 5, face.top + 4, face.right - 5, face.top + face.height * 0.42),
      Radius.circular(radius * 0.75),
    );
    canvas.drawRRect(
      hl,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.45), Colors.white.withValues(alpha: 0)],
        ).createShader(hl.outerRect),
    );
    canvas.drawRRect(body, Doodle.stroke(outline, levelsNavy));
  }

  @override
  bool shouldRepaint(covariant ChunkyCardPainter old) =>
      old.color != color || old.pressed != pressed || old.lip != lip;
}

/// A tappable chunky card that sinks into its lip when pressed.
class ChunkyCard extends StatefulWidget {
  const ChunkyCard({
    super.key,
    required this.child,
    required this.color,
    required this.lip,
    this.onTap,
    this.radius = 18,
    this.depth = 6,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final Color color;
  final Color lip;
  final VoidCallback? onTap;
  final double radius;
  final double depth;
  final EdgeInsets padding;

  @override
  State<ChunkyCard> createState() => _ChunkyCardState();
}

class _ChunkyCardState extends State<ChunkyCard> {
  bool _down = false;

  void _set(bool v) {
    if (widget.onTap != null && v != _down) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final shift = _down ? widget.depth * 0.65 : 0.0;
    return GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      child: CustomPaint(
        painter: ChunkyCardPainter(
          color: widget.color,
          lip: widget.lip,
          radius: widget.radius,
          depth: widget.depth,
          pressed: _down,
        ),
        child: Padding(
          padding: widget.padding + EdgeInsets.only(top: 2 + shift, bottom: widget.depth + 2 - shift, left: 2, right: 2),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Simple padlock glyph in navy.
class LockGlyph extends StatelessWidget {
  const LockGlyph({super.key, this.size = 34, this.color = levelsNavy});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size(size * 0.82, size), painter: _LockPainter(color));
}

class _LockPainter extends CustomPainter {
  const _LockPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final shackle = Path()
      ..moveTo(w * 0.24, h * 0.48)
      ..lineTo(w * 0.24, h * 0.3)
      ..arcToPoint(Offset(w * 0.76, h * 0.3), radius: Radius.circular(w * 0.26))
      ..lineTo(w * 0.76, h * 0.48);
    canvas.drawPath(
      shackle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.15
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    final body = RRect.fromRectAndRadius(Rect.fromLTWH(0, h * 0.42, w, h * 0.58), Radius.circular(w * 0.16));
    canvas.drawRRect(body, Paint()..color = color);
    // Shine.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.1, h * 0.47, w * 0.14, h * 0.4), Radius.circular(w * 0.07)),
      Paint()..color = Colors.white.withValues(alpha: 0.18),
    );
    // Keyhole.
    final kh = Paint()..color = const Color(0xFFDCE6F2);
    canvas.drawCircle(Offset(w / 2, h * 0.64), w * 0.1, kh);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.455, h * 0.66, w * 0.09, h * 0.16), Radius.circular(w * 0.04)),
      kh,
    );
  }

  @override
  bool shouldRepaint(covariant _LockPainter old) => old.color != color;
}
