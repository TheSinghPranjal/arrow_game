import 'dart:math' as math;

import '../../features/gameplay/models/shape_model.dart';

/// Builds grid occupancy masks from analytic silhouettes.
///
/// Each shape is an implicit function over normalised coordinates
/// x ∈ [-1, 1] (left→right) and y ∈ [-1, 1] (top→bottom). A grid cell belongs
/// to the shape when at least half of its 4×4 sub-samples fall inside, which
/// keeps silhouettes recognisable even on small boards. Empty outer rows and
/// columns are trimmed so the board hugs the silhouette.
abstract final class ShapeUtils {
  static List<List<bool>> buildMask(ShapeModel shape) {
    final inside = _insideFn(shape.type, shape.variant);
    const sub = 4;
    final raw = List.generate(shape.rows, (r) {
      return List.generate(shape.cols, (c) {
        var hits = 0;
        for (var i = 0; i < sub; i++) {
          for (var j = 0; j < sub; j++) {
            final x = ((c + (j + 0.5) / sub) / shape.cols) * 2 - 1;
            final y = ((r + (i + 0.5) / sub) / shape.rows) * 2 - 1;
            if (inside(x, y)) hits++;
          }
        }
        return hits * 2 >= sub * sub;
      });
    });
    return trim(raw);
  }

  /// Removes fully empty border rows/columns.
  static List<List<bool>> trim(List<List<bool>> m) {
    if (m.isEmpty) return m;
    var top = 0, bottom = m.length - 1, left = 0, right = m.first.length - 1;
    bool rowEmpty(int r) => !m[r].contains(true);
    bool colEmpty(int c) => !m.any((row) => row[c]);
    while (top <= bottom && rowEmpty(top)) {
      top++;
    }
    while (bottom >= top && rowEmpty(bottom)) {
      bottom--;
    }
    while (left <= right && colEmpty(left)) {
      left++;
    }
    while (right >= left && colEmpty(right)) {
      right--;
    }
    if (top > bottom) return const [];
    return [for (var r = top; r <= bottom; r++) m[r].sublist(left, right + 1)];
  }

  static int countCells(List<List<bool>> m) => m.fold(0, (s, row) => s + row.where((v) => v).length);

  // ---------------------------------------------------------------------------

  static bool Function(double x, double y) _insideFn(ShapeType t, int v) {
    switch (t) {
      case ShapeType.heart:
        return switch (v % 4) {
          0 => (x, y) => _heart(x, y),
          1 => (x, y) => _heart(x * 0.92, y * 1.05 + 0.03),
          2 => (x, y) => _heart(x, y) && !_heart(x * 2.6, y * 2.6 + 0.15),
          _ => (x, y) => _heart(x, y) && !(x.abs() < 0.12 && y > -0.62 && y < 0.1),
        };
      case ShapeType.doubleHeart:
        return switch (v % 2) {
          0 => (x, y) => _heart((x + 0.5) * 2.05, y * 1.15 + 0.12) || _heart((x - 0.5) * 2.05, y * 1.15 - 0.12),
          _ => (x, y) => _heart(x * 1.25, (y + 0.42) * 2.0) || _heart(x * 1.25, (y - 0.5) * 2.0),
        };
      case ShapeType.diamond:
        return switch (v % 4) {
          0 => (x, y) => x.abs() + y.abs() <= 1.0,
          1 => (x, y) => x.abs() + y.abs() <= 1.0 && x.abs() + y.abs() > 0.38,
          2 => (x, y) => math.pow(x.abs(), 0.8) + math.pow(y.abs(), 0.8) <= 1.0,
          _ => (x, y) => x.abs() + y.abs() <= 1.0 && !(x.abs() < 0.12 || y.abs() < 0.12) || (x.abs() + y.abs() < 0.3),
        };
      case ShapeType.doubleDiamond:
        return (x, y) => (x + 0.48).abs() / 0.52 + y.abs() <= 1.0 || (x - 0.48).abs() / 0.52 + y.abs() <= 1.0;
      case ShapeType.square:
      case ShapeType.rectangle:
        return switch (v % 3) {
          0 => (x, y) => true,
          1 => (x, y) => !(x.abs() < 0.36 && y.abs() < 0.36),
          _ => (x, y) => _superellipse(x, y, 5),
        };
      case ShapeType.oval:
        return switch (v % 4) {
          0 => (x, y) => x * x + y * y <= 1.0,
          1 => (x, y) => x * x + y * y <= 1.0 && x * x + y * y > 0.18,
          2 => (x, y) {
            final yy = y * (1.0 + 0.18 * x); // egg
            return x * x + yy * yy <= 1.0;
          },
          _ => (x, y) => _superellipse(x, y, 2.6),
        };
      case ShapeType.circle:
        return switch (v % 3) {
          0 => (x, y) => x * x + y * y <= 1.0,
          1 => (x, y) => x * x + y * y <= 1.0 && x * x + y * y > 0.2,
          _ => (x, y) => x * x + y * y <= 1.0 && !(x.abs() < 0.1 && y.abs() > 0.25),
        };
      case ShapeType.star:
        return switch (v % 4) {
          0 => (x, y) => _starPoly(x, y, 5, 0.46, 0),
          1 => (x, y) => _starPoly(x, y, 5, 0.52, 0),
          2 => (x, y) => _starPoly(x, y, 6, 0.55, 0),
          _ => (x, y) => _starPoly(x, y, 5, 0.5, 0) && !(x * x + (y - 0.08) * (y - 0.08) < 0.03),
        };
      case ShapeType.triangle:
        return switch (v % 2) {
          0 => (x, y) => x.abs() <= (y + 1) / 2,
          _ => (x, y) => x.abs() <= (1 - y) / 2,
        };
      case ShapeType.hexagon:
        return switch (v % 3) {
          0 => (x, y) => _regularPoly(x, y, 6, 0),
          1 => (x, y) => _regularPoly(x, y, 6, math.pi / 6),
          _ => (x, y) => _regularPoly(x, y, 6, 0) && !_regularPoly(x * 2.4, y * 2.4, 6, 0),
        };
      case ShapeType.pentagon:
        return switch (v % 2) {
          0 => (x, y) => _regularPoly(x, y * 1.05 - 0.08, 5, -math.pi / 2),
          _ => (x, y) => _regularPoly(x, y * 1.05 - 0.08, 5, -math.pi / 2) && !(x * x + y * y < 0.08),
        };
      case ShapeType.butterfly:
        return switch (v % 3) {
          0 => (x, y) => _butterfly(x, y, 1.0),
          1 => (x, y) => _butterfly(x, y, 0.85),
          _ => (x, y) => _butterfly(x, y, 1.0) && !(_ellipse(x.abs() - 0.5, y + 0.35, 0.16, 0.18)),
        };
      case ShapeType.shield:
        return switch (v % 3) {
          0 => (x, y) => _shield(x, y),
          1 =>
            (x, y) => _shield(x, y) && !(x.abs() < 0.12 && y > -0.75 && y < 0.65) && !(y.abs() < 0.1 && x.abs() < 0.7),
          _ => (x, y) => _shield(x * 0.95, y) && !(y < -0.82 && x.abs() > 0.3 && x.abs() < 0.55),
        };
      case ShapeType.flower:
        return switch (v % 4) {
          0 => (x, y) => _flower(x, y, 5, 0),
          1 => (x, y) => _flower(x, y, 6, 0.3),
          2 => (x, y) => _flower(x, y, 4, math.pi / 4),
          _ => (x, y) => _flower(x, y, 8, 0),
        };
      case ShapeType.crescent:
        return switch (v % 2) {
          0 => (x, y) => x * x + y * y <= 1.0 && !(_sq(x - 0.45) + _sq(y + 0.15) < 0.62),
          _ => (x, y) => x * x + y * y <= 1.0 && !(_sq(x + 0.42) + _sq(y - 0.1) < 0.6),
        };
      case ShapeType.cloud:
        return switch (v % 3) {
          0 => (x, y) => _cloud(x, y),
          1 => (x, y) => _cloud(-x, y),
          _ => (x, y) => _cloud(x, y) && !(_ellipse(x, y - 0.25, 0.25, 0.14)),
        };
      case ShapeType.leaf:
        return switch (v % 3) {
          0 => (x, y) => _leaf(x, y, true),
          1 => (x, y) => _leaf(-x, y, true),
          _ => (x, y) => _leaf(x, y, false) && !((x - y).abs() < 0.09 && (x + y).abs() < 0.9),
        };
      case ShapeType.cross:
        return switch (v % 3) {
          0 => (x, y) => x.abs() < 0.36 || y.abs() < 0.36,
          1 => (x, y) => x.abs() < 0.3 || (y > -0.52 && y < -0.08),
          _ => (x, y) => (x - y).abs() < 0.5 || (x + y).abs() < 0.5,
        };
      case ShapeType.arrow:
        return switch (v % 3) {
          0 => (x, y) => _arrowUp(x, y),
          1 => (x, y) => _arrowUp(y, -x),
          _ => (x, y) => _arrowUp(x, y) || _arrowUp(x, -y),
        };
      case ShapeType.tiers:
        // Stacked horizontal bands separated by one empty row, widening
        // toward the bottom. Rows should be 3 * tiers so each band is two
        // grid rows tall plus a one-row gap (the last gap is trimmed).
        final n = 3 + v % 3;
        return (x, y) {
          final t = (y + 1) / 2 * n;
          final k = t.floor().clamp(0, n - 1);
          final f = t - t.floorToDouble();
          if (f >= 2 / 3) return false;
          final half = 0.3 + 0.7 * (k + 1) / n;
          return x.abs() <= half;
        };
      case ShapeType.spiral:
        return (x, y) {
          final r = math.sqrt(x * x + y * y);
          if (r > 1.0) return false;
          if (r < 0.16) return true;
          var theta = math.atan2(y, x);
          if (theta < 0) theta += 2 * math.pi;
          const b = 0.36 / (2 * math.pi);
          final t = (r / b - theta) / (2 * math.pi);
          return t - t.floorToDouble() < 0.62;
        };
      case ShapeType.letter:
        return _glyph(_letters[v % _letters.length]);
      case ShapeType.house ||
          ShapeType.car ||
          ShapeType.elephant ||
          ShapeType.teddy ||
          ShapeType.cat ||
          ShapeType.fish ||
          ShapeType.tree ||
          ShapeType.mushroom ||
          ShapeType.bell ||
          ShapeType.rocket ||
          ShapeType.apple ||
          ShapeType.crown ||
          ShapeType.mug ||
          ShapeType.umbrella ||
          ShapeType.ghost ||
          ShapeType.turtle ||
          ShapeType.bird ||
          ShapeType.castle ||
          ShapeType.boat ||
          ShapeType.bulb ||
          ShapeType.hourglass ||
          ShapeType.bone:
        final mirror = v.isOdd;
        final detail = (v ~/ 2).isOdd;
        final f = _picture(t, detail);
        return mirror ? (x, y) => f(-x, y) : f;
    }
  }

  // ---------------------------------------------------------------------------
  // Picture silhouettes. [detail] punches interior holes (windows, eyes, …).

  static bool _poly(double x, double y, List<(double, double)> pts) => _pointInPoly(x, y, pts);

  static bool _circ(double x, double y, double cx, double cy, double r) => _sq(x - cx) + _sq(y - cy) <= r * r;

  static bool _box(double x, double y, double x0, double y0, double x1, double y1) =>
      x >= x0 && x <= x1 && y >= y0 && y <= y1;

  static bool Function(double, double) _picture(ShapeType t, bool detail) {
    switch (t) {
      case ShapeType.house:
        return (x, y) {
          final roof = y >= -1 && y <= -0.1 && x.abs() <= (y + 1.05) * 1.1;
          final chimney = _box(x, y, 0.45, -0.85, 0.68, -0.3);
          final body = _box(x, y, -0.82, -0.15, 0.82, 1);
          final door = _box(x, y, -0.18, 0.42, 0.18, 1.01);
          final windows = detail && (_box(x.abs(), y, 0.36, 0.0, 0.64, 0.28) || _circ(x, y, 0, -0.45, 0.13));
          return (roof || chimney || body) && !door && !windows;
        };
      case ShapeType.car:
        return (x, y) {
          final cabin = _poly(x, y, [(-0.55, -0.95), (0.3, -0.95), (0.68, -0.15), (-0.82, -0.15)]);
          final body = _superellipse(x / 1.0, (y - 0.2) / 0.42, 4);
          final wheels = _circ(x, y, -0.55, 0.62, 0.36) || _circ(x, y, 0.55, 0.62, 0.36);
          final windows =
              detail &&
              (_poly(x, y, [(-0.5, -0.78), (-0.15, -0.78), (-0.15, -0.3), (-0.62, -0.3)]) ||
                  _poly(x, y, [(0.0, -0.78), (0.25, -0.78), (0.47, -0.3), (0.0, -0.3)]));
          return (cabin || body || wheels) && !windows;
        };
      case ShapeType.elephant:
        return (x, y) {
          final body = _ellipse(x - 0.2, y + 0.05, 0.72, 0.55);
          final head = _circ(x, y, -0.55, -0.4, 0.42);
          final ear = _ellipse(x + 0.28, y + 0.35, 0.3, 0.42);
          final trunk = _box(x, y, -1, -0.35, -0.78, 0.75) || _box(x, y, -1, 0.6, -0.65, 0.82);
          final legs =
              _box(x, y, -0.38, 0.2, -0.08, 1) || _box(x, y, 0.08, 0.2, 0.36, 1) || _box(x, y, 0.52, 0.2, 0.82, 1);
          final tail = _box(x, y, 0.88, -0.15, 1, 0.3);
          final eye = detail && _circ(x, y, -0.68, -0.55, 0.09);
          return (body || head || ear || trunk || legs || tail) && !eye;
        };
      case ShapeType.teddy:
        return (x, y) {
          final head = _ellipse(x, y - 0.18, 0.9, 0.82);
          final ears = _circ(x.abs(), y, 0.68, -0.66, 0.32);
          final eyes = detail && (_circ(x.abs(), y, 0.32, 0.0, 0.12) || _ellipse(x, y - 0.45, 0.16, 0.1));
          return (head || ears) && !eyes;
        };
      case ShapeType.cat:
        return (x, y) {
          final head = _ellipse(x, y - 0.25, 0.92, 0.72);
          final ears = _poly(x.abs(), y, [(0.22, -0.25), (0.72, -1), (0.95, -0.15)]);
          final eyes = detail && _ellipse(x.abs() - 0.38, y - 0.12, 0.12, 0.18);
          return (head || ears) && !eyes;
        };
      case ShapeType.fish:
        return (x, y) {
          final body = _ellipse(x + 0.18, y, 0.72, 0.62);
          final tail = _poly(x, y, [(0.38, 0), (1, -0.72), (0.85, 0), (1, 0.72)]);
          final fin = _poly(x, y, [(-0.3, -0.5), (0.1, -0.9), (0.25, -0.45)]);
          final eye = detail && _circ(x, y, -0.55, -0.12, 0.12);
          return (body || tail || fin) && !eye;
        };
      case ShapeType.tree:
        return (x, y) {
          bool tier(double apex, double base, double hw) =>
              y >= apex && y <= base && x.abs() <= hw * (y - apex) / (base - apex) + 0.08;
          final leaves = tier(-1, -0.4, 0.55) || tier(-0.68, 0.08, 0.78) || tier(-0.3, 0.55, 1.0);
          final trunk = _box(x.abs(), y, 0, 0.5, 0.2, 1);
          return leaves || trunk;
        };
      case ShapeType.mushroom:
        return (x, y) {
          final cap = y <= 0.02 && _ellipse(x, y - 0.02, 1, 1.02);
          final stem = y >= -0.05 && y <= 1 && x.abs() <= 0.34 + 0.06 * y;
          final spots = detail && (_circ(x, y, 0, -0.62, 0.16) || _circ(x.abs(), y, 0.55, -0.3, 0.14));
          return (cap || stem) && !spots;
        };
      case ShapeType.bell:
        return (x, y) {
          final dome = y >= -0.78 && y <= 0.62 && x.abs() <= 0.28 + 0.62 * math.pow((y + 0.78) / 1.4, 0.55);
          final rim = _box(x.abs(), y, 0, 0.55, 1, 0.74);
          final clapper = _circ(x, y, 0, 0.86, 0.15);
          final loop = _box(x.abs(), y, 0, -1, 0.16, -0.7);
          final band = detail && _box(x.abs(), y, 0, 0.18, 0.62, 0.3);
          return (dome || rim || clapper || loop) && !band;
        };
      case ShapeType.rocket:
        return (x, y) {
          final nose = y >= -1 && y <= -0.35 && x.abs() <= 0.4 * math.sqrt((y + 1) / 0.65);
          final body = _box(x.abs(), y, 0, -0.36, 0.4, 0.62);
          final fins = _poly(x.abs(), y, [(0.38, 0.05), (0.92, 0.62), (0.92, 0.95), (0.38, 0.62)]);
          final nozzle = _box(x.abs(), y, 0, 0.6, 0.24, 0.9);
          final window = detail && _circ(x, y, 0, -0.18, 0.16);
          return (nose || body || fins || nozzle) && !window;
        };
      case ShapeType.apple:
        return (x, y) {
          final fruit = _circ(x.abs(), y, 0.3, 0.2, 0.7) && y <= 0.92;
          final stem = _box(x, y, -0.06, -1, 0.1, -0.2);
          final leaf = _ellipse(x - 0.36, y + 0.72, 0.28, 0.13);
          final dent = _circ(x.abs() - 0.22, y, 0, -0.5, 0.1);
          final shine = detail && _ellipse(x + 0.42, y - 0.02, 0.1, 0.22);
          return (fruit || stem || leaf) && !dent && !shine;
        };
      case ShapeType.crown:
        return (x, y) {
          const spikes = 5;
          const period = 1.84 / (spikes - 1);
          final d = ((x + 0.92) % period - period / 2).abs(); // distance to valley
          final edge = -0.95 + (1 - d / (period / 2)) * 1.0; // spike tips at -0.95
          final top = x.abs() <= 0.92 && y >= edge && y <= 0.3;
          final base = _box(x.abs(), y, 0, 0.25, 0.92, 0.95);
          final jewels = detail && _circ(x.abs() % 0.6, y, 0.3, 0.6, 0.13);
          return (top || base) && !jewels;
        };
      case ShapeType.mug:
        return (x, y) {
          final cup = _box(x, y, -1, -0.75, 0.42, 1);
          final r = math.sqrt(_sq(x - 0.42) + _sq(y - 0.1));
          final handle = x >= 0.42 && r >= 0.26 && r <= 0.56;
          final steam = detail && _box(x, y, -0.35, -1, -0.15, -0.85);
          return cup || handle || steam;
        };
      case ShapeType.umbrella:
        return (x, y) {
          final canopy = y <= 0 && _ellipse(x, y, 1, 0.95) && !_circ(x.abs(), y, 0.5, 0.06, 0.2);
          final shaft = _box(x, y, -0.07, -0.05, 0.1, 0.72);
          final r = math.sqrt(_sq(x + 0.2) + _sq(y - 0.72));
          final hook = y >= 0.72 && r >= 0.12 && r <= 0.3;
          final tip = _box(x, y, -0.06, -1, 0.09, -0.85);
          return canopy || shaft || hook || tip;
        };
      case ShapeType.ghost:
        return (x, y) {
          final dome = y <= -0.15 && _circ(x, y, 0, -0.15, 0.85);
          final body = x.abs() <= 0.85 && y >= -0.2 && y <= 0.78 + 0.2 * math.cos(x * math.pi * 2.4);
          final eyes = detail && _ellipse(x.abs() - 0.32, y + 0.25, 0.13, 0.2);
          return (dome || body) && !eyes;
        };
      case ShapeType.turtle:
        return (x, y) {
          final shell = y <= 0.3 && _ellipse(x + 0.08, y - 0.3, 0.76, 1.12);
          final rim = _box(x, y, -0.92, 0.18, 0.75, 0.45);
          final head = _circ(x, y, 0.82, 0.08, 0.2) || _box(x, y, 0.6, 0.05, 0.85, 0.32);
          final legs = _box(x, y, -0.68, 0.4, -0.38, 0.85) || _box(x, y, 0.22, 0.4, 0.52, 0.85);
          final tail = _poly(x, y, [(-0.85, 0.2), (-1, 0.42), (-0.82, 0.4)]);
          final plates = detail && _circ(x + 0.08, y + 0.15, 0, 0, 0.14);
          return (shell || rim || head || legs || tail) && !plates;
        };
      case ShapeType.bird:
        return (x, y) {
          final body = _ellipse(x + 0.05, y - 0.15, 0.62, 0.48);
          final head = _circ(x, y, 0.48, -0.38, 0.32);
          final beak = _poly(x, y, [(0.75, -0.52), (1, -0.38), (0.75, -0.25)]);
          final tail = _poly(x, y, [(-0.45, 0.0), (-1, -0.45), (-1, -0.05), (-0.55, 0.32)]);
          final legs = _box(x, y, -0.15, 0.55, 0.0, 1) || _box(x, y, 0.15, 0.55, 0.3, 1);
          final eye = detail && _circ(x, y, 0.55, -0.45, 0.09);
          return (body || head || beak || tail || legs) && !eye;
        };
      case ShapeType.castle:
        return (x, y) {
          bool crenel(double x0, double x1, double top) {
            if (x < x0 || x > x1) return false;
            if (y >= top + 0.16) return true;
            final k = ((x - x0) / ((x1 - x0) / 5)).floor();
            return y >= top && k.isEven;
          }

          final wall = _box(x.abs(), y, 0, -0.2, 0.85, 1) || crenel(-0.85, 0.85, -0.35);
          final towers = crenel(-1, -0.55, -0.82) || crenel(0.55, 1, -0.82);
          final keep = crenel(-0.3, 0.3, -1);
          final gate = y >= 0.5 && (x.abs() <= 0.2 || _circ(x, y, 0, 0.5, 0.2));
          final slits = detail && _box(x.abs(), y, 0.72, -0.4, 0.84, -0.1);
          return (wall || towers || keep) && !gate && !slits;
        };
      case ShapeType.boat:
        return (x, y) {
          final hull = y >= 0.38 && y <= 0.9 && x.abs() <= 1 - (y - 0.38) * 0.65;
          final mast = _box(x, y, -0.06, -1, 0.08, 0.4);
          final sail = _poly(x, y, [(0.24, -0.96), (0.24, 0.24), (0.9, 0.24)]);
          final jib = _poly(x, y, [(-0.2, -0.72), (-0.2, 0.24), (-0.78, 0.24)]);
          final portholes = detail && _circ(x.abs(), y, 0.45, 0.6, 0.1);
          return (hull || mast || sail || jib) && !portholes;
        };
      case ShapeType.bulb:
        return (x, y) {
          final globe = _circ(x, y, 0, -0.3, 0.7);
          final neck = y >= 0.15 && y <= 0.6 && x.abs() <= 0.42 - (y - 0.15) * 0.3;
          final base = _box(x.abs(), y, 0, 0.55, 0.3, 0.9) || _box(x.abs(), y, 0, 0.88, 0.16, 1);
          final filament = detail && _box(x.abs(), y, 0, -0.4, 0.1, 0.1);
          return (globe || neck || base) && !filament;
        };
      case ShapeType.hourglass:
        return (x, y) {
          final glass = y.abs() <= 0.82 && x.abs() <= 0.16 + 0.68 * y.abs();
          final caps = _box(x.abs(), y.abs(), 0, 0.8, 0.95, 1);
          final hollow = detail && y.abs() >= 0.3 && y.abs() <= 0.62 && x.abs() <= 0.68 * y.abs() - 0.12;
          return (glass || caps) && !hollow;
        };
      case ShapeType.bone:
        return (x, y) {
          final shaft = _box(x.abs(), y.abs(), 0, 0, 0.72, 0.24);
          final knobs = _circ(x.abs(), y.abs(), 0.72, 0.3, 0.3);
          final notch = detail && _box(x.abs(), y.abs(), 0, 0, 0.4, 0.08);
          return (shaft || knobs) && !notch;
        };
      default:
        return (x, y) => false;
    }
  }

  // ---------------------------------------------------------------------------
  // Letters: a 5×7 bitmap font whose strokes are slightly thickened so
  // diagonals stay connected when sampled onto a grid.

  static bool Function(double, double) _glyph(List<String> rows) {
    const w = 5, h = 7, grow = 0.2;
    bool on(int r, int c) => r >= 0 && r < h && c >= 0 && c < w && rows[r][c] == '#';
    return (x, y) {
      final px = (x + 1) / 2 * w, py = (y + 1) / 2 * h;
      for (final dy in const [-grow, 0.0, grow]) {
        for (final dx in const [-grow, 0.0, grow]) {
          if (on((py + dy).floor(), (px + dx).floor())) return true;
        }
      }
      return false;
    };
  }

  static const List<List<String>> _letters = [
    ['.###.', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'], // A
    ['####.', '#...#', '#...#', '####.', '#...#', '#...#', '####.'], // B
    ['.####', '#....', '#....', '#....', '#....', '#....', '.####'], // C
    ['####.', '#...#', '#...#', '#...#', '#...#', '#...#', '####.'], // D
    ['#####', '#....', '#....', '####.', '#....', '#....', '#####'], // E
    ['#####', '#....', '#....', '####.', '#....', '#....', '#....'], // F
    ['.####', '#....', '#....', '#.###', '#...#', '#...#', '.###.'], // G
    ['#...#', '#...#', '#...#', '#####', '#...#', '#...#', '#...#'], // H
    ['#####', '..#..', '..#..', '..#..', '..#..', '..#..', '#####'], // I
    ['..###', '...#.', '...#.', '...#.', '#..#.', '#..#.', '.##..'], // J
    ['#...#', '#..#.', '#.#..', '##...', '#.#..', '#..#.', '#...#'], // K
    ['#....', '#....', '#....', '#....', '#....', '#....', '#####'], // L
    ['#...#', '##.##', '#.#.#', '#.#.#', '#...#', '#...#', '#...#'], // M
    ['#...#', '##..#', '##..#', '#.#.#', '#..##', '#..##', '#...#'], // N
    ['.###.', '#...#', '#...#', '#...#', '#...#', '#...#', '.###.'], // O
    ['####.', '#...#', '#...#', '####.', '#....', '#....', '#....'], // P
    ['.###.', '#...#', '#...#', '#...#', '#.#.#', '#..#.', '.##.#'], // Q
    ['####.', '#...#', '#...#', '####.', '#.#..', '#..#.', '#...#'], // R
    ['.####', '#....', '#....', '.###.', '....#', '....#', '####.'], // S
    ['#####', '..#..', '..#..', '..#..', '..#..', '..#..', '..#..'], // T
    ['#...#', '#...#', '#...#', '#...#', '#...#', '#...#', '.###.'], // U
    ['#...#', '#...#', '#...#', '#...#', '#...#', '.#.#.', '..#..'], // V
    ['#...#', '#...#', '#...#', '#.#.#', '#.#.#', '##.##', '#...#'], // W
    ['#...#', '#...#', '.#.#.', '..#..', '.#.#.', '#...#', '#...#'], // X
    ['#...#', '#...#', '.#.#.', '..#..', '..#..', '..#..', '..#..'], // Y
    ['#####', '....#', '...#.', '..#..', '.#...', '#....', '#####'], // Z
  ];

  static double _sq(double v) => v * v;

  static bool _ellipse(double x, double y, double rx, double ry) => _sq(x / rx) + _sq(y / ry) <= 1.0;

  static bool _superellipse(double x, double y, double n) => math.pow(x.abs(), n) + math.pow(y.abs(), n) <= 1.0;

  /// Classic implicit heart, y pointing down.
  static bool _heart(double x, double y) {
    final hx = x * 1.18;
    final hy = -y * 1.18 + 0.15;
    final a = hx * hx + hy * hy - 1;
    return a * a * a - hx * hx * hy * hy * hy <= 0;
  }

  static bool _pointInPoly(double x, double y, List<(double, double)> pts) {
    var inside = false;
    for (var i = 0, j = pts.length - 1; i < pts.length; j = i++) {
      final (xi, yi) = pts[i];
      final (xj, yj) = pts[j];
      if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) {
        inside = !inside;
      }
    }
    return inside;
  }

  static bool _starPoly(double x, double y, int points, double inner, double rot) {
    final pts = <(double, double)>[];
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? 1.0 : inner;
      final a = -math.pi / 2 + rot + i * math.pi / points;
      pts.add((r * math.cos(a), r * math.sin(a) + 0.1));
    }
    return _pointInPoly(x, y, pts);
  }

  static bool _regularPoly(double x, double y, int n, double rot) {
    final pts = <(double, double)>[
      for (var i = 0; i < n; i++) (math.cos(rot + i * 2 * math.pi / n), math.sin(rot + i * 2 * math.pi / n)),
    ];
    return _pointInPoly(x, y, pts);
  }

  static bool _butterfly(double x, double y, double wing) {
    final ax = x.abs();
    final upper = _ellipse(ax - 0.5, y + 0.32, 0.5 * wing, 0.6);
    final lower = _ellipse(ax - 0.4, y - 0.5, 0.38 * wing, 0.42);
    final body = ax < 0.1 && y.abs() < 0.85;
    return upper || lower || body;
  }

  static bool _shield(double x, double y) {
    if (y < -0.95) return false;
    if (y <= 0.05) return x.abs() <= 0.92;
    final t = (y - 0.05) / 0.95; // 0..1
    final w = 0.92 * math.pow(1 - t * t, 0.75);
    return x.abs() <= w;
  }

  static bool _flower(double x, double y, int petals, double rot) {
    final r = math.sqrt(x * x + y * y);
    final th = math.atan2(y, x) + rot;
    if (r < 0.35) return true;
    return r <= 0.55 + 0.45 * (0.5 + 0.5 * math.cos(petals * th));
  }

  static bool _cloud(double x, double y) {
    return _ellipse(x + 0.52, y - 0.12, 0.44, 0.42) ||
        _ellipse(x + 0.05, y + 0.18, 0.55, 0.58) ||
        _ellipse(x - 0.52, y - 0.05, 0.45, 0.46) ||
        (x.abs() < 0.8 && y > 0.05 && y < 0.5);
  }

  static bool _leaf(double x, double y, bool stem) {
    final u = (x + y) / math.sqrt2;
    final v = (x - y) / math.sqrt2;
    final lens = _sq(v - 0.55) + u * u <= 1.0 && _sq(v + 0.55) + u * u <= 1.0;
    final stemHit = stem && v.abs() < 0.1 && u > 0.7 && u < 1.1;
    return lens || stemHit;
  }

  static bool _arrowUp(double x, double y) {
    if (y < -0.05) return x.abs() <= (y + 1.0) * 1.05;
    return x.abs() < 0.36;
  }
}
