import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

// 只在翻页时叠加上一页。保留原始文字图层，逐帧只改变裁剪和纸张光影。
class PaperTurn extends StatelessWidget {
  const PaperTurn({
    super.key,
    required this.forward,
    required this.paper,
    required this.page,
    required this.progress,
    this.tilt = 1,
  });

  final bool forward;
  final Color paper;
  final Widget page;
  // 手指拖动和松手后的补间共用同一进度，不重新播放开头。
  final Animation<double> progress;
  final double tilt;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final front = RepaintBoundary(
            child: ColoredBox(color: paper, child: page),
          );
          final back = RepaintBoundary(
            child: Opacity(opacity: .09, child: page),
          );
          return AnimatedBuilder(
            animation: progress,
            builder: (context, _) {
              final t = progress.value;
              if (t == 0) return front;
              if (t == 1) return const SizedBox.shrink();
              final fold = _Fold(size, t, forward, tilt);
              return ClipRect(
                child: CustomPaint(
                  foregroundPainter: _FoldLight(fold, paper),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipPath(clipper: _PageClip(fold.front), child: front),
                      ClipPath(
                        clipper: _PageClip(fold.back),
                        child: ColoredBox(
                          color: paper,
                          child: Transform(
                            transform: fold.reflection,
                            child: back,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// 折线从书页外侧扫向另一侧，翻起的纸角在中途最宽。反向翻页镜像几何，正文不镜像。
class _Fold {
  final Path front = Path();
  final Path back = Path();
  final Path edge = Path();
  final Path crease = Path();
  final Matrix4 reflection = Matrix4.identity();
  late final Offset origin;
  late final Offset normal;
  late final double depth;

  _Fold(Size size, double t, bool forward, double grip) {
    final w = size.width;
    final h = size.height;
    final lift = math.sin(math.pi * t);
    final tilt = math.min(w * .48, h * .38) * lift * grip;
    final middle = w * (1 - t);
    final direction = forward ? 1.0 : -1.0;
    double x(double value) => forward ? value : w - value;
    final a = x(middle + tilt / 2);
    final b = x(middle - tilt / 2);
    final width = math.min(w * .38, h * .42) * lift;
    final upper = a - direction * width * (.785 - .335 * grip);
    final lower = b - direction * width * (.785 + .335 * grip);
    final control = x(middle - width * .48);

    front
      ..moveTo(x(0), 0)
      ..lineTo(a, 0)
      ..lineTo(b, h)
      ..lineTo(x(0), h)
      ..close();
    crease
      ..moveTo(a, 0)
      ..lineTo(b, h);
    edge
      ..moveTo(upper, 0)
      ..quadraticBezierTo(control, h * .52, lower, h);
    back
      ..addPath(edge, Offset.zero)
      ..lineTo(b, h)
      ..lineTo(a, 0)
      ..close();

    // 将上一页沿折线反射，作为纸背透出的浅字。
    origin = Offset(a, 0);
    final vector = Offset(direction * h, tilt);
    normal = vector / vector.distance;
    depth = width * normal.dx.abs();
    final nx = normal.dx;
    final ny = normal.dy;
    reflection
      ..setEntry(0, 0, 1 - 2 * nx * nx)
      ..setEntry(0, 1, -2 * nx * ny)
      ..setEntry(1, 0, -2 * nx * ny)
      ..setEntry(1, 1, 1 - 2 * ny * ny)
      ..setEntry(0, 3, 2 * a * nx * nx)
      ..setEntry(1, 3, 2 * a * nx * ny);
  }
}

class _PageClip extends CustomClipper<Path> {
  const _PageClip(this.path);
  final Path path;

  @override
  Path getClip(Size size) => path;

  @override
  bool shouldReclip(_PageClip old) => path != old.path;
}

class _FoldLight extends CustomPainter {
  const _FoldLight(this.fold, this.paper);
  final _Fold fold;
  final Color paper;

  @override
  void paint(Canvas canvas, Size size) {
    final d = fold.depth;
    if (d < .01) return;
    final dark = paper.computeLuminance() < .3;
    final start = fold.origin;
    final normal = fold.normal;
    final radius = math.min(28.0, d * .34);
    final shadow = Paint()
      ..color = Colors.black.withValues(alpha: dark ? .62 : .23)
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * .48);
    canvas.drawPath(fold.edge, shadow);
    final back = Paint()
      ..shader = ui.Gradient.linear(
        start,
        start - normal * d,
        [
          Colors.black.withValues(alpha: dark ? .62 : .24),
          Colors.black.withValues(alpha: .05),
          Colors.white.withValues(alpha: dark ? .10 : .34),
          Colors.transparent,
          Colors.black.withValues(alpha: .10),
        ],
        const [0, .13, .32, .74, 1],
      );
    canvas.drawPath(fold.back, back);
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
          start - normal,
          start + normal * radius * 1.8,
          [
            Colors.transparent,
            Colors.black.withValues(alpha: dark ? .7 : .33),
            Colors.transparent,
          ],
          [0, 1 / (1 + radius * 1.8), 1],
        ),
    );
    canvas.drawPath(
      fold.crease,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = Colors.black26,
    );
    canvas.drawPath(
      fold.edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = dark ? Colors.white24 : Colors.white70,
    );
  }

  @override
  bool shouldRepaint(_FoldLight old) => fold != old.fold || paper != old.paper;
}
