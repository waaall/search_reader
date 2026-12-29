import 'package:flutter/material.dart';

// 封面上的书名属于印刷图案。卡片的独立书名负责无障碍朗读与系统字号缩放。
class PrintedCover extends StatelessWidget {
  const PrintedCover({
    super.key,
    required this.title,
    required this.width,
    required this.variant,
    required this.hardback,
  });

  final String title;
  final double width;
  final int variant;
  final bool hardback;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(hardback ? 4 : 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: hardback ? .30 : .17),
            blurRadius: width * .1,
            offset: Offset(width * .04, width * .06),
          ),
        ],
      ),
      child: CustomPaint(
        size: Size(width, width * 1.4),
        painter: _PrintedCoverPainter(
          title,
          variant,
          hardback,
          Theme.of(context).textTheme.titleSmall!,
        ),
      ),
    );
  }
}

class _PrintedCoverPainter extends CustomPainter {
  const _PrintedCoverPainter(
    this.title,
    this.variant,
    this.hardback,
    this.type,
  );
  final String title;
  final int variant;
  final bool hardback;
  final TextStyle type;

  static const _cloth = [
    Color(0xff1c4a42),
    Color(0xff713138),
    Color(0xff274368),
    Color(0xff684129),
    Color(0xff403653),
    Color(0xff2f545e),
  ];
  static const _prints = [
    (Color(0xff215183), Color(0xfff6935c)),
    (Color(0xff254843), Color(0xff9cbda0)),
    (Color(0xff343347), Color(0xffd993aa)),
    (Color(0xff24344d), Color(0xffedbe47)),
    (Color(0xffad4036), Color(0xfffa9b6c)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 100);
    if (hardback) {
      _drawBinding(canvas);
    } else {
      _drawPrint(canvas);
    }
    canvas.restore();
  }

  void _drawPrint(Canvas canvas) {
    final (ink, accent) = _prints[variant % _prints.length];
    final p = Paint();
    const bounds = Rect.fromLTWH(0, 0, 100, 140);
    canvas.clipRRect(RRect.fromRectAndRadius(bounds, const Radius.circular(3)));
    canvas.drawRect(bounds, p..color = const Color(0xfffaf5e9));
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 4, 140),
      p..color = Colors.black12,
    );
    canvas.drawRect(const Rect.fromLTWH(13, 12, 18, 3), p..color = ink);
    canvas.drawRect(const Rect.fromLTWH(34, 12, 7, 3), p..color = accent);
    _drawTitle(canvas, const Rect.fromLTWH(12, 23, 80, 48), ink);

    // 让不同书名对应不同的抽象版式。
    canvas.save();
    canvas.clipRect(const Rect.fromLTRB(4, 74, 100, 140));
    switch (variant % 3) {
      case 0:
        for (var i = 0; i < 4; i++) {
          final x = 5.0 + i * 24;
          final top = i.isEven ? 86.0 : 73.0;
          canvas.drawPath(
            Path()
              ..moveTo(x, 140)
              ..lineTo(x, top + 15)
              ..lineTo(x + 24, top)
              ..lineTo(x + 24, 140)
              ..close(),
            p..color = i.isEven ? ink : accent,
          );
        }
      case 1:
        canvas.drawPath(
          Path()
            ..moveTo(4, 74)
            ..lineTo(76, 140)
            ..lineTo(4, 140)
            ..close(),
          p..color = accent,
        );
        canvas.drawPath(
          Path()
            ..moveTo(100, 74)
            ..lineTo(100, 140)
            ..lineTo(22, 140)
            ..close(),
          p..color = ink,
        );
        for (var i = 0; i < 4; i++) {
          canvas.drawLine(
            Offset(10 + i * 8, 136),
            Offset(78 + i * 8, 76),
            p
              ..color = Colors.white
              ..strokeWidth = 1.6,
          );
        }
      default:
        canvas.drawRect(const Rect.fromLTWH(4, 102, 96, 38), p..color = ink);
        canvas.drawRect(const Rect.fromLTWH(54, 74, 24, 66), p..color = accent);
        for (var i = 0; i < 5; i++) {
          canvas.drawRect(
            Rect.fromLTWH(12 + i * 7, 82, 3, 46),
            p..color = i.isEven ? accent : ink,
          );
        }
    }
    canvas.restore();
  }

  void _drawBinding(Canvas canvas) {
    final ink = _cloth[variant % _cloth.length];
    const gold = Color(0xffffdf96);
    const darkGold = Color(0xffbd9655);
    final p = Paint();
    // 封底、纸芯与露出书口的丝带。
    canvas.drawRRect(
      RRect.fromLTRBR(0, 6, 100, 140, const Radius.circular(5)),
      p..color = Color.lerp(ink, Colors.black, .46)!,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(5, 8, 97, 137, const Radius.circular(3)),
      p..color = const Color(0xfff7e6c1),
    );
    for (var i = 0; i < 3; i++) {
      canvas.drawLine(
        Offset(6, 132 + i * 2),
        Offset(96, 132 + i * 2),
        p
          ..color = const Color(0xffb79c73)
          ..strokeWidth = .6,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(71, 129)
        ..lineTo(82, 129)
        ..lineTo(82, 140)
        ..lineTo(76, 136)
        ..lineTo(71, 140)
        ..close(),
      p..color = const Color(0xffb33229),
    );
    final face = RRect.fromLTRBR(0, 0, 100, 131, const Radius.circular(5));
    canvas.drawRRect(
      face,
      p
        ..shader = LinearGradient(
          colors: [
            Color.lerp(ink, Colors.black, .65)!,
            Color.lerp(ink, Colors.white, .23)!,
            ink,
            Color.lerp(ink, Colors.black, .56)!,
            Color.lerp(ink, Colors.white, .14)!,
            ink,
            Color.lerp(ink, Colors.black, .3)!,
          ],
          stops: const [0, .036, .092, .12, .145, .23, 1],
        ).createShader(face.outerRect),
    );
    p.shader = null;
    canvas.clipRRect(face);
    // 细密的经纬线、书脊压槽和烫金边框。
    for (var i = 0.0; i < 131; i += 2.5) {
      canvas.drawLine(
        Offset(0, i),
        Offset(100, i),
        p
          ..color = const Color(0x14ffffff)
          ..strokeWidth = .6,
      );
      canvas.drawLine(
        Offset(i, 0),
        Offset(i, 131),
        p
          ..color = const Color(0x17000000)
          ..strokeWidth = .7,
      );
    }
    p
      ..style = PaintingStyle.stroke
      ..color = darkGold
      ..strokeWidth = 1.1;
    canvas.drawRect(const Rect.fromLTRB(19, 7, 94, 124), p);
    canvas.drawRect(const Rect.fromLTRB(22, 10, 91, 121), p..strokeWidth = .6);
    for (final y in [14.0, 19.0, 112.0, 117.0]) {
      canvas.drawLine(
        Offset(1, y),
        Offset(11, y),
        p
          ..color = gold
          ..strokeWidth = 1.5,
      );
    }
    for (final y in [31.0, 99.0]) {
      canvas.drawLine(
        Offset(32, y),
        Offset(81, y),
        p
          ..color = darkGold
          ..strokeWidth = .9,
      );
      canvas.drawPath(
        Path()
          ..moveTo(49, y)
          ..lineTo(56.5, y - 5)
          ..lineTo(64, y)
          ..lineTo(56.5, y + 5)
          ..close(),
        p
          ..color = gold
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(Offset(56.5, y), 1.6, p..color = ink);
    }
    _drawTitle(canvas, const Rect.fromLTRB(25, 40, 88, 91), gold);
  }

  void _drawTitle(Canvas canvas, Rect box, Color color) {
    final name = title.trim().replaceAll(RegExp(r'\s+'), ' ');
    // 五六个汉字的书名分成两行，避免最后一个字单独占一行。
    final split = RegExp(r'^[\u3400-\u9fff]{5,6}$').hasMatch(name);
    final painter = TextPainter(
      text: TextSpan(
        text: split ? '${name.substring(0, 3)}\n${name.substring(3)}' : name,
        style: type.copyWith(
          fontSize: name.length > 6 ? 14 : 18,
          letterSpacing: 0,
          fontWeight: FontWeight.w800,
          height: 1.17,
          color: color,
          shadows: hardback
              ? const [Shadow(offset: Offset(0, 1), color: Colors.black54)]
              : null,
        ),
      ),
      textAlign: hardback ? TextAlign.center : TextAlign.left,
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(minWidth: box.width, maxWidth: box.width);
    painter.paint(
      canvas,
      Offset(box.left, hardback ? box.center.dy - painter.height / 2 : box.top),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(_PrintedCoverPainter old) =>
      old.title != title ||
      old.variant != variant ||
      old.hardback != hardback ||
      old.type != type;
}
