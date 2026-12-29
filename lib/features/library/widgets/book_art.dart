import 'dart:math' as math;

import 'package:flutter/material.dart';

// 书架没有封面文件。用书名稳定选色，让同一本书在重排后仍可辨认。
class BookCover extends StatelessWidget {
  const BookCover({super.key, required this.title, this.width = 54});

  final String title;
  final double width;

  static const _inks = [
    Color(0xff43588c),
    Color(0xff296563),
    Color(0xff904f44),
    Color(0xff72577c),
    Color(0xff395671),
    Color(0xff916238),
    Color(0xff486046),
  ];

  @override
  Widget build(BuildContext context) {
    final index = title.runes.fold<int>(0, (hash, c) => (hash * 31 + c) % 997);
    final ink = _inks[index % _inks.length];
    return Container(
      width: width,
      height: width * 1.4,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.horizontal(
          left: Radius.circular(3),
          right: Radius.circular(6),
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [ink, Color.lerp(ink, const Color(0xffffe8bf), .65)!],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x26000000),
            blurRadius: 4,
            offset: Offset(1, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(painter: _Landscape(ink, variant: index)),
    );
  }
}

class EmptyShelfArt extends StatelessWidget {
  const EmptyShelfArt({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 210,
      height: 146,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircleAvatar(
            radius: 72,
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          ),
          Transform.translate(
            offset: const Offset(-44, 7),
            child: Transform.rotate(
              angle: -.28,
              child: const BookCover(title: '青山', width: 62),
            ),
          ),
          Transform.translate(
            offset: const Offset(44, 7),
            child: Transform.rotate(
              angle: .28,
              child: const BookCover(title: '朝霞', width: 62),
            ),
          ),
          const BookCover(title: '', width: 74),
        ],
      ),
    );
  }
}

class ReadingBannerArt extends StatelessWidget {
  const ReadingBannerArt({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xff233964), Color(0xff526da1), Color(0xffb49996)],
        ),
      ),
      child: CustomPaint(painter: _Landscape(Color(0xff172c51))),
    );
  }
}

// 同一幅远山图用于窄封面和宽幅续读卡。宽幅时将景物靠右，给左侧文字留出空间。
class _Landscape extends CustomPainter {
  const _Landscape(this.ink, {this.variant});
  final Color ink;
  final int? variant;

  @override
  void paint(Canvas canvas, Size size) {
    final wide = variant == null;
    final w = size.width;
    final h = size.height;
    final span = wide ? math.min(w * .56, h * 2.6) : w;
    final start = w - span;
    final random = math.Random(variant ?? 17);
    final paint = Paint();
    const gold = Color(0xffffe0a2);
    final moon = Offset(
      start + span * (wide ? .64 : .38 + random.nextDouble() * .38),
      h * .34,
    );
    final radius = math.min(span * .13, h * .117);
    canvas.drawCircle(
      moon,
      radius * 1.45,
      paint..color = gold.withValues(alpha: .09),
    );
    canvas.drawCircle(moon, radius, paint..color = gold);
    for (var i = 0; i < (wide ? 32 : 9); i++) {
      final star = Offset(
        start + span * random.nextDouble(),
        h * random.nextDouble() * .48,
      );
      canvas.drawCircle(
        star,
        .35 + random.nextDouble() * (wide ? .85 : .35),
        paint..color = Colors.white60,
      );
    }

    final sea = variant != null && variant! % 3 == 1;
    final forest = variant != null && variant! % 3 == 2;
    for (var layer = 0; layer < 4; layer++) {
      final ridge = Path()..moveTo(start, h);
      final base = .52 + layer * .135;
      final phase = random.nextDouble() * math.pi * 2;
      for (var i = 0; i <= 90; i++) {
        final t = i / 90;
        final rise =
            .075 * math.sin(7 * t + phase) +
            .028 * math.sin(22 * t + phase) +
            random.nextDouble() * .014;
        final y =
            h * (base + (sea ? .22 * rise : rise) + (wide ? .28 - .39 * t : 0));
        ridge.lineTo(start + t * span, y);
      }
      ridge.lineTo(w, h);
      ridge.close();
      canvas.drawPath(
        ridge,
        paint..color = Color.lerp(Colors.white, ink, .5 + layer * .16)!,
      );
    }

    if (sea) {
      paint
        ..color = gold.withValues(alpha: .8)
        ..strokeWidth = .9;
      for (var i = 0; i < 10; i++) {
        final dx = (random.nextDouble() - .5) * w * .18;
        final y = h * (.55 + i * .036);
        final half = w * (.05 + random.nextDouble() * .10);
        canvas.drawLine(
          Offset(moon.dx + dx - half, y),
          Offset(moon.dx + dx + half, y),
          paint,
        );
      }
    }
    if (forest) {
      for (var i = 0; i < 11; i++) {
        final x = i * w / 10;
        final height = h * (.24 + random.nextDouble() * .34);
        final tree = Path()
          ..moveTo(x, h - height)
          ..lineTo(x + w * .12, h)
          ..lineTo(x - w * .12, h)
          ..close();
        canvas.drawPath(
          tree,
          paint
            ..color = Color.lerp(ink, Colors.black, random.nextDouble() * .35)!,
        );
      }
    }

    if (wide) {
      // 书名下方保留不透明底色，避免画面干扰阅读。
      final rect = Offset.zero & size;
      paint.shader = LinearGradient(
        colors: [ink, ink.withValues(alpha: .9), ink.withValues(alpha: 0)],
        stops: const [0, .56, .81],
      ).createShader(rect);
      canvas.drawRect(rect, paint);
    } else {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w * .1, h),
        paint..color = Colors.black26,
      );
      canvas.drawRect(
        Rect.fromLTWH(w * .1, 0, 1, h),
        paint..color = Colors.white30,
      );
      canvas.drawRect(
        Rect.fromLTRB(w * .18, h * .055, w * .93, h * .945),
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = .65
          ..color = gold.withValues(alpha: .64),
      );
    }
  }

  @override
  bool shouldRepaint(_Landscape oldDelegate) =>
      ink != oldDelegate.ink || variant != oldDelegate.variant;
}
