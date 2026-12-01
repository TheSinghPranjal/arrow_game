import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes.dart';
import '../../../core/constants/game_constants.dart';
import '../../../core/widgets/sketch_widgets.dart';
import '../../gameplay/models/level_model.dart';
import '../../levels/level_repository.dart';
import '../../progression/progress_repository.dart';
import '../widgets/levels_scenery.dart';

const _cream = Color(0xFFFFF3DC);
const _creamLip = Color(0xFFE2CFA6);

Color _diffColor(Difficulty d) => switch (d) {
  Difficulty.easy => const Color(0xFF7ED957),
  Difficulty.medium => const Color(0xFFFFCC2E),
  Difficulty.hard => const Color(0xFFF0413A),
};

class LevelSelectScreen extends ConsumerWidget {
  const LevelSelectScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final repo = ref.watch(levelRepositoryProvider);
    final screenW = MediaQuery.sizeOf(context).width;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: LevelsSkyPainter(), isComplex: true)),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 62,
                        height: 62,
                        child: Semantics(
                          button: true,
                          label: 'Back',
                          child: ChunkyCard(
                            color: const Color(0xFFFFCB3A),
                            lip: const Color(0xFFE0951C),
                            radius: 16,
                            onTap: () => Navigator.pop(context),
                            child: const Center(
                              child: Icon(Icons.arrow_back_rounded, color: levelsNavy, size: 34),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 66,
                          child: ChunkyCard(
                            color: _cream,
                            lip: _creamLip,
                            radius: 33,
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Levels',
                                  style: SketchText.title.copyWith(color: levelsNavy, fontSize: 44, height: 1.0),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        height: 56,
                        child: ChunkyCard(
                          color: _cream,
                          lip: _creamLip,
                          radius: 28,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              '${progress.completedCount}/${GameConstants.totalLevels}',
                              style: SketchText.value.copyWith(color: levelsNavy, fontSize: 22),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _Legend(difficulty: Difficulty.easy, label: 'Easy'),
                        _Bar(),
                        _Legend(difficulty: Difficulty.medium, label: 'Medium'),
                        _Bar(),
                        _Legend(difficulty: Difficulty.hard, label: 'Hard'),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final cols = (c.maxWidth / 130).floor().clamp(4, 8);
                      return GridView.builder(
                        padding: EdgeInsets.fromLTRB(14, 8, 14, screenW * LevelsBushesPainter.heightFraction + 12),
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: cols,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 10,
                          childAspectRatio: 0.82,
                        ),
                        itemCount: GameConstants.totalLevels,
                        itemBuilder: (context, i) {
                          final n = i + 1;
                          return _LevelTile(
                            number: n,
                            mask: repo.mask(n),
                            difficulty: Difficulty.forLevel(n),
                            completed: progress.completed.contains(n),
                            current: n == progress.unlockedLevel && !progress.completed.contains(n),
                            unlocked: progress.isUnlocked(n),
                            stars: progress.stars[n] ?? 0,
                            onTap: () => Navigator.pushNamed(context, AppRoutes.game, arguments: n),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: screenW * LevelsBushesPainter.heightFraction,
            child: const IgnorePointer(child: CustomPaint(painter: LevelsBushesPainter())),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: Container(width: 2, height: 20, color: levelsNavy),
  );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.difficulty, required this.label});
  final Difficulty difficulty;
  final String label;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _Dots(color: _diffColor(difficulty), size: 15),
      const SizedBox(width: 6),
      Text(label, style: SketchText.value.copyWith(color: levelsNavy, fontSize: 20)),
    ],
  );
}

/// Three dots; filled with [color], or hollow when it's null.
class _Dots extends StatelessWidget {
  const _Dots({required this.color, this.size = 10});
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 3; i++)
        Container(
          margin: EdgeInsets.symmetric(horizontal: size * 0.08),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color ?? Colors.white.withValues(alpha: 0.6),
            border: Border.all(color: levelsNavy, width: size * 0.16),
          ),
        ),
    ],
  );
}

class _LevelTile extends StatelessWidget {
  const _LevelTile({
    required this.number,
    required this.mask,
    required this.difficulty,
    required this.completed,
    required this.current,
    required this.unlocked,
    required this.stars,
    required this.onTap,
  });

  final int number;
  final List<List<bool>> mask;
  final Difficulty difficulty;
  final bool completed, current, unlocked;
  final int stars;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (Color face, Color lip, Color cells) = !unlocked
        ? (const Color(0xFFE4EBF4), const Color(0xFFAFBFD3), Colors.transparent)
        : current
        ? (const Color(0xFFFFCB3A), const Color(0xFFE0951C), const Color(0xFF2A9BE6))
        : completed
        ? (const Color(0xFF9BE58F), const Color(0xFF4FB247), const Color(0xFF2C9F2A))
        : (_cream, _creamLip, _diffColor(difficulty));

    return Semantics(
      button: unlocked,
      label:
          'Level $number, ${difficulty.label}${completed ? ', completed, $stars stars' : ''}${unlocked ? '' : ', locked'}',
      child: ChunkyCard(
        color: face,
        lip: lip,
        radius: 18,
        onTap: unlocked ? onTap : null,
        padding: const EdgeInsets.fromLTRB(7, 4, 7, 2),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '$number',
                      style: SketchText.value.copyWith(color: levelsNavy, fontSize: 24, height: 1.0),
                    ),
                  ),
                ),
                const SizedBox(width: 3),
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: _Dots(color: unlocked ? _diffColor(difficulty) : null, size: 8),
                ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(2, 2, 2, 1),
                child: unlocked
                    ? CustomPaint(size: Size.infinite, painter: _MaskIconPainter(mask, cells))
                    : const Center(child: FittedBox(fit: BoxFit.scaleDown, child: LockGlyph(size: 34))),
              ),
            ),
            SizedBox(
              height: 18,
              child: completed
                  ? FittedBox(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [for (var i = 0; i < 3; i++) SketchStar(filled: i < stars, size: 18)],
                      ),
                    )
                  : current
                  ? FittedBox(
                      child: Text('PLAY', style: SketchText.value.copyWith(color: levelsNavy, fontSize: 19)),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Tiny silhouette of the level's shape as chunky little blocks.
class _MaskIconPainter extends CustomPainter {
  _MaskIconPainter(this.mask, this.color);
  final List<List<bool>> mask;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (mask.isEmpty) return;
    final rows = mask.length, cols = mask.first.length;
    final cs = (size.width / cols < size.height / rows ? size.width / cols : size.height / rows);
    final ox = (size.width - cs * cols) / 2, oy = (size.height - cs * rows) / 2;
    final fill = Paint()..color = color;
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (cs * 0.14).clamp(0.5, 1.2)
      ..color = Color.lerp(color, levelsNavy, 0.55)!;
    final gap = cs * 0.08;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (!mask[r][c]) continue;
        final rect = Rect.fromLTWH(ox + c * cs + gap, oy + r * cs + gap, cs - 2 * gap, cs - 2 * gap);
        canvas.drawRect(rect, fill);
        canvas.drawRect(rect, edge);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MaskIconPainter old) => !identical(old.mask, mask) || old.color != color;
}
