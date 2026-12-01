// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'dart:math' as math;

/// Original, resolution-independent artwork. No emoji, stock icons, or network
/// assets are used; every game has its own composition and the same palette.
const partyColors = [
  Color(0xffD6FF54),
  Color(0xff72DFEF),
  Color(0xffFFC465),
  Color(0xffCBABFF),
  Color(0xffFF9DC2),
];
Color gameAccent(int id) => partyColors[id == 0 ? 0 : (id - 1) ~/ 10];

class PartyArt extends StatelessWidget {
  const PartyArt({
    super.key,
    required this.id,
    this.height = 144,
    this.width = double.infinity,
    this.radius = 20,
    this.compact = false,
  });
  final int id;
  final double height, width, radius;
  final bool compact;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: SizedBox(
      width: width,
      height: height,
      child: RepaintBoundary(
        child: CustomPaint(painter: PartyArtPainter(id, compact: compact)),
      ),
    ),
  );
}

class PartyArtPainter extends CustomPainter {
  const PartyArtPainter(this.id, {this.compact = false});
  final int id;
  final bool compact;
  static const ink = Color(0xff181827),
      white = Color(0xffFFF7E9),
      pink = Color(0xffff85a7),
      yellow = Color(0xffffcb66),
      aqua = Color(0xff73dff0),
      purple = Color(0xffa994ff),
      green = Color(0xffd6ff54);
  @override
  void paint(Canvas c, Size size) {
    if (size.isEmpty) return;
    final accent = gameAccent(id);
    final bounds = Offset.zero & size;
    c.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(ink, accent, .24)!,
            Color.lerp(ink, accent, .07)!,
          ],
        ).createShader(bounds),
    );
    final scale = math.min(size.width / 160, size.height / 140);
    final bg = Paint()..color = accent.withValues(alpha: .09);
    c.drawCircle(
      Offset(size.width * .83, size.height * .18),
      size.height * .48,
      bg,
    );
    c.drawCircle(
      Offset(size.width * .12, size.height * .95),
      size.height * .36,
      bg,
    );
    c.save();
    c.translate(
      (size.width - 160 * scale) / 2,
      (size.height - 140 * scale) / 2,
    );
    c.scale(scale);
    void circle(
      double x,
      double y,
      double r,
      Color color, {
      bool edge = false,
    }) {
      c.drawCircle(Offset(x, y), r, Paint()..color = color);
      if (edge)
        c.drawCircle(
          Offset(x, y),
          r,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8,
        );
    }

    void box(
      double x,
      double y,
      double w,
      double h,
      Color color, {
      double radius = 10,
      bool edge = true,
    }) {
      final rr = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, w, h),
        Radius.circular(radius),
      );
      c.drawRRect(rr, Paint()..color = color);
      if (edge)
        c.drawRRect(
          rr,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8,
        );
    }

    void line(
      double x1,
      double y1,
      double x2,
      double y2,
      Color color, {
      double width = 4,
    }) {
      c.drawLine(
        Offset(x1, y1),
        Offset(x2, y2),
        Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    void poly(List<Offset> p, Color color, {bool edge = true}) {
      final path = Path()..addPolygon(p, true);
      c.drawPath(path, Paint()..color = color);
      if (edge)
        c.drawPath(
          path,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = 2.8,
        );
    }

    void oval(
      double x,
      double y,
      double w,
      double h,
      Color color, {
      bool edge = false,
    }) {
      final r = Rect.fromLTWH(x, y, w, h);
      c.drawOval(r, Paint()..color = color);
      if (edge)
        c.drawOval(
          r,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8,
        );
    }

    void label(String text, double x, double y, double font, Color color) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            color: color,
            fontSize: font,
            fontWeight: FontWeight.w900,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(c, Offset(x - tp.width / 2, y - tp.height / 2));
    }

    void star(double x, double y, double r, Color color) {
      poly(
        List.generate(10, (i) {
          final a = -math.pi / 2 + i * math.pi / 5;
          final rr = i.isEven ? r : r * .45;
          return Offset(x + rr * math.cos(a), y + rr * math.sin(a));
        }),
        color,
      );
    }

    void spark(double x, double y, double r, Color color) {
      line(x - r, y, x + r, y, color, width: 2.5);
      line(x, y - r, x, y + r, color, width: 2.5);
    }

    void face(double x, double y, {double r = 32, Color color = green}) {
      circle(x, y, r, color, edge: true);
      circle(x - r * .3, y - r * .1, r * .1, ink);
      circle(x + r * .3, y - r * .1, r * .1, ink);
      c.drawArc(
        Rect.fromCenter(
          center: Offset(x, y + r * .08),
          width: r * .52,
          height: r * .48,
        ),
        0,
        math.pi,
        false,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
      circle(x - r * .52, y + r * .19, r * .1, pink);
      circle(x + r * .52, y + r * .19, r * .1, pink);
    }

    void hand(
      double x,
      double y, {
      Color color = yellow,
      double turn = 0,
      double factor = 1,
    }) {
      c.save();
      c.translate(x, y);
      c.rotate(turn);
      c.scale(factor);
      for (int i = 0; i < 4; i++)
        box(
          -21.0 + i * 12,
          -43.0 +
              (i == 0
                  ? 10.0
                  : i == 3
                  ? 6.0
                  : 0.0),
          11,
          49.0 -
              (i == 0
                  ? 10.0
                  : i == 3
                  ? 6.0
                  : 0.0),
          color,
          radius: 5,
        );
      box(-29, -5, 16, 30, color, radius: 8);
      box(-23, -8, 48, 47, color, radius: 13);
      line(-14, 19, 7, 19, ink, width: 2);
      c.restore();
    }

    void card(
      double x,
      double y,
      double w,
      double h,
      Color color,
      String value, {
      double turn = 0,
    }) {
      c.save();
      c.translate(x, y);
      c.rotate(turn);
      box(-w / 2, -h / 2, w, h, color, radius: 10);
      label(value, 0, 0, math.min(w, h) * .45, ink);
      c.restore();
    }

    void bubble(
      double x,
      double y,
      double w,
      double h,
      Color color,
      String value,
    ) {
      poly([
        Offset(x + 12, y + h - 3),
        Offset(x + 9, y + h + 12),
        Offset(x + 29, y + h - 3),
      ], color);
      box(x, y, w, h, color, radius: 13);
      label(value, x + w / 2, y + h / 2, 20, ink);
    }

    void phone(double x, double y, {double rot = 0, Color color = aqua}) {
      c.save();
      c.translate(x, y);
      c.rotate(rot);
      box(-24, -45, 48, 90, white, radius: 11);
      box(-18, -35, 36, 65, color, radius: 6);
      circle(0, 36, 3, ink);
      c.restore();
    }

    void grid(List<int> active, {bool numbers = false, bool wrong = false}) {
      for (int i = 0; i < 9; i++) {
        final x = 42 + (i % 3) * 28.0, y = 30 + (i ~/ 3) * 28.0;
        final isOn = active.contains(i);
        box(
          x,
          y,
          24,
          24,
          isOn
              ? accent
              : wrong
              ? pink
              : purple.withValues(alpha: .8),
          radius: 6,
        );
        if (numbers) label('${i + 1}', x + 12, y + 12, 15, ink);
        if (wrong) label(isOn ? '✓' : '×', x + 12, y + 12, 14, ink);
        if (isOn && !numbers && !wrong) circle(x + 12, y + 12, 5, white);
      }
    }

    void clockFace({bool five = false}) {
      circle(80, 75, 43, white, edge: true);
      box(70, 20, 20, 13, accent, radius: 3);
      for (int i = 0; i < 12; i++) {
        final a = i * math.pi / 6;
        line(
          80 + 33 * math.cos(a),
          75 + 33 * math.sin(a),
          80 + 37 * math.cos(a),
          75 + 37 * math.sin(a),
          ink,
          width: 2,
        );
      }
      line(80, 75, 80, 48, ink, width: 4);
      line(80, 75, 100, 86, accent, width: 6);
      circle(80, 75, 5, ink);
      if (five) label('5', 80, 93, 20, ink);
    }

    // Frame decorations stay subtle when the same artwork is a small tile.
    if (!compact) {
      oval(31, 115, 98, 13, Colors.black26);
      spark(21, 35, 6, accent);
      spark(140, 40, 5, white);
      spark(135, 104, 6, accent);
      circle(27, 101, 3, pink);
      circle(125, 23, 3, aqua);
    }
    switch (id) {
      case 0:
        line(45, 82, 26, 65, accent, width: 10);
        line(115, 79, 135, 56, accent, width: 10);
        face(80, 76, r: 43);
        poly([
          const Offset(49, 42),
          const Offset(82, 10),
          const Offset(101, 44),
        ], pink);
        circle(82, 11, 6, yellow);
        line(59, 117, 50, 125, accent, width: 9);
        line(101, 117, 110, 125, accent, width: 9);
        star(131, 26, 15, yellow);
        break;
      case 1:
        hand(56, 76, turn: -.45, color: yellow, factor: .85);
        hand(103, 74, turn: .45, color: pink, factor: .85);
        spark(80, 24, 10, white);
        line(45, 29, 39, 18, accent);
        line(110, 29, 118, 16, accent);
        break;
      case 2:
        card(57, 73, 58, 72, aqua, '3', turn: -.18);
        card(101, 70, 56, 76, yellow, '1', turn: .15);
        star(127, 41, 11, pink);
        break;
      case 3:
        oval(27, 47, 60, 54, white, edge: true);
        oval(73, 47, 60, 54, white, edge: true);
        circle(64, 73, 19, accent, edge: true);
        circle(91, 73, 19, accent, edge: true);
        circle(65, 73, 8, ink);
        circle(90, 73, 8, ink);
        circle(59, 67, 3, white);
        circle(85, 67, 3, white);
        break;
      case 4:
        for (int i = 0; i < 4; i++) {
          box(
            41.0 + i * 4,
            98.0 - i * 22,
            78.0 - i * 8,
            20,
            [aqua, pink, yellow, green][i],
            radius: 6,
          );
          label('${i + 1}F', 80, 108.0 - i * 22, 12, ink);
        }
        star(120, 38, 12, yellow);
        break;
      case 5:
        oval(47, 14, 25, 59, white, edge: true);
        oval(89, 10, 25, 63, white, edge: true);
        oval(54, 22, 11, 37, pink);
        oval(96, 19, 11, 38, pink);
        face(80, 83, r: 36, color: white);
        poly([
          const Offset(114, 93),
          const Offset(141, 72),
          const Offset(137, 110),
        ], yellow);
        line(141, 72, 148, 63, green, width: 5);
        break;
      case 6:
        oval(55, 41, 50, 62, yellow, edge: true);
        line(68, 96, 52, 121, yellow, width: 9);
        line(91, 96, 111, 122, yellow, width: 9);
        line(56, 67, 36, 77, yellow, width: 7);
        line(104, 67, 122, 79, yellow, width: 7);
        oval(61, 21, 27, 35, green, edge: true);
        oval(80, 18, 25, 33, aqua, edge: true);
        circle(72, 66, 3, ink);
        circle(89, 66, 3, ink);
        break;
      case 7:
        poly([
          const Offset(35, 50),
          const Offset(51, 35),
          const Offset(82, 41),
          const Offset(112, 35),
          const Offset(128, 50),
          const Offset(123, 80),
          const Offset(96, 117),
          const Offset(80, 125),
          const Offset(49, 96),
        ], pink);
        poly([
          const Offset(52, 37),
          const Offset(62, 22),
          const Offset(80, 35),
          const Offset(93, 18),
          const Offset(99, 34),
          const Offset(116, 31),
          const Offset(108, 49),
          const Offset(79, 45),
          const Offset(52, 51),
        ], green);
        for (final p in [
          const Offset(58, 61),
          const Offset(83, 63),
          const Offset(107, 60),
          const Offset(72, 84),
          const Offset(95, 86),
          const Offset(82, 104),
        ])
          oval(p.dx, p.dy, 5, 8, white);
        break;
      case 8:
        box(38, 63, 84, 52, purple, radius: 12);
        oval(36, 48, 88, 33, white, edge: true);
        line(43, 82, 55, 114, ink, width: 3);
        line(117, 82, 105, 114, ink, width: 3);
        line(46, 28, 87, 64, yellow, width: 8);
        line(111, 23, 76, 65, pink, width: 8);
        break;
      case 9:
        card(60, 77, 56, 62, purple, 'A', turn: -.16);
        card(101, 68, 56, 62, green, 'B', turn: .15);
        spark(122, 29, 8, white);
        break;
      case 10:
        circle(80, 72, 45, purple, edge: true);
        poly([
          const Offset(88, 24),
          const Offset(48, 78),
          const Offset(77, 78),
          const Offset(68, 121),
          const Offset(116, 62),
          const Offset(86, 62),
        ], yellow);
        break;
      case 11:
        box(54, 15, 52, 112, ink, radius: 15);
        circle(80, 37, 16, pink, edge: true);
        circle(80, 71, 16, yellow, edge: true);
        circle(80, 104, 17, green, edge: true);
        spark(112, 104, 9, accent);
        break;
      case 12:
        circle(80, 72, 47, ink, edge: true);
        circle(80, 72, 36, aqua, edge: true);
        circle(80, 72, 25, white, edge: true);
        circle(80, 72, 15, pink, edge: true);
        hand(104, 99, color: yellow, turn: -.6, factor: .6);
        spark(40, 38, 7, aqua);
        break;
      case 13:
        circle(75, 72, 48, white, edge: true);
        circle(75, 72, 36, pink, edge: true);
        circle(75, 72, 24, white, edge: true);
        circle(75, 72, 12, green, edge: true);
        line(75, 72, 130, 28, ink, width: 6);
        poly([
          const Offset(130, 28),
          const Offset(124, 49),
          const Offset(109, 34),
        ], yellow);
        break;
      case 14:
        card(58, 76, 55, 70, pink, 'A', turn: -.22);
        card(98, 72, 55, 70, aqua, 'B', turn: .18);
        circle(121, 109, 17, yellow, edge: true);
        break;
      case 15:
        grid([1, 4, 7]);
        break;
      case 16:
        clockFace(five: true);
        break;
      case 17:
        phone(80, 73, rot: .18);
        line(35, 48, 23, 58, aqua);
        line(31, 65, 19, 73, aqua);
        line(125, 47, 137, 38, yellow);
        line(132, 65, 144, 56, yellow);
        break;
      case 18:
        grid([0, 1, 2], numbers: true);
        break;
      case 19:
        grid([4], wrong: true);
        break;
      case 20:
        box(28, 90, 104, 18, white, radius: 7);
        poly([
          const Offset(64, 108),
          const Offset(80, 83),
          const Offset(97, 108),
        ], purple);
        box(65, 70, 30, 30, green, radius: 9);
        circle(80, 77, 21, aqua, edge: true);
        line(30, 65, 130, 65, white, width: 3);
        break;
      case 21:
        for (int i = 0; i < 8; i++)
          c.drawArc(
            Rect.fromCircle(center: const Offset(80, 76), radius: 46),
            i * math.pi / 4,
            math.pi / 4,
            true,
            Paint()
              ..color = [
                pink,
                yellow,
                green,
                aqua,
                purple,
                white,
                yellow,
                pink,
              ][i],
          );
        c.drawCircle(
          const Offset(80, 76),
          46,
          Paint()
            ..color = ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5,
        );
        circle(80, 76, 9, ink);
        poly([
          const Offset(69, 14),
          const Offset(91, 14),
          const Offset(80, 39),
        ], white);
        break;
      case 22:
        circle(77, 86, 39, ink, edge: true);
        box(67, 40, 22, 16, purple, radius: 5);
        line(77, 41, 92, 25, yellow, width: 5);
        line(92, 25, 111, 26, yellow, width: 4);
        star(119, 25, 15, pink);
        oval(50, 63, 19, 12, white.withValues(alpha: .48));
        break;
      case 23:
        for (int i = 0; i < 6; i++) {
          final x = 37 + (i % 3) * 31.0, y = 49 + (i ~/ 3) * 40.0;
          box(x, y, 27, 34, i == 4 ? pink : purple, radius: 7);
          circle(x + 13.5, y + 12, 8, i == 4 ? yellow : green, edge: true);
        }
        break;
      case 24:
        hand(53, 83, color: yellow, turn: -.2, factor: .81);
        hand(110, 83, color: aqua, turn: .2, factor: .81);
        circle(110, 32, 14, green, edge: true);
        label('✓', 110, 32, 17, ink);
        break;
      case 25:
        for (int i = 0; i < 4; i++)
          line(41.0 + i * 26, 29, 41.0 + i * 26, 117, white, width: 5);
        for (final v in [
          (41.0, 67.0, 49.0),
          (67.0, 93.0, 69.0),
          (93.0, 119.0, 91.0),
        ])
          line(v.$1, v.$3, v.$2, v.$3, yellow, width: 5);
        circle(41, 28, 11, pink, edge: true);
        star(119, 119, 14, green);
        break;
      case 26:
        card(49, 78, 44, 60, aqua, '1', turn: -.1);
        card(106, 78, 48, 60, yellow, '99', turn: .1);
        poly([
          const Offset(80, 25),
          const Offset(63, 44),
          const Offset(74, 44),
          const Offset(74, 63),
          const Offset(86, 63),
          const Offset(86, 44),
          const Offset(97, 44),
        ], green);
        break;
      case 27:
        box(41, 25, 78, 96, white, radius: 12);
        line(44, 43, 116, 43, pink, width: 6);
        for (int i = 0; i < 3; i++)
          line(58.0 + i * 7, 97, 58.0 + i * 7, 82, yellow, width: 3);
        circle(81, 78, 25, yellow, edge: true);
        circle(81, 78, 17, pink, edge: true);
        circle(81, 78, 10, white);
        break;
      case 28:
        poly([
          const Offset(80, 23),
          const Offset(122, 45),
          const Offset(132, 89),
          const Offset(80, 122),
          const Offset(32, 91),
          const Offset(38, 46),
        ], yellow);
        poly([
          const Offset(80, 23),
          const Offset(122, 45),
          const Offset(103, 82),
          const Offset(59, 82),
          const Offset(38, 46),
        ], white);
        line(59, 82, 80, 122, ink);
        line(103, 82, 80, 122, ink);
        label('14', 80, 54, 29, ink);
        break;
      case 29:
        line(42, 55, 80, 30, white, width: 6);
        line(80, 30, 118, 62, white, width: 6);
        line(118, 62, 84, 111, white, width: 6);
        line(84, 111, 42, 55, white, width: 6);
        for (final p in [
          const Offset(42, 55),
          const Offset(80, 30),
          const Offset(118, 62),
          const Offset(84, 111),
        ])
          face(p.dx, p.dy, r: 15, color: p.dx == 118 ? pink : yellow);
        break;
      case 30:
        poly([
          const Offset(35, 31),
          const Offset(125, 31),
          const Offset(113, 119),
          const Offset(48, 119),
        ], white);
        poly([
          const Offset(45, 74),
          const Offset(117, 74),
          const Offset(112, 112),
          const Offset(50, 112),
        ], aqua);
        line(46, 76, 115, 76, ink, width: 3);
        circle(99, 93, 5, white);
        circle(64, 101, 6, white);
        break;
      case 31:
        face(78, 82, r: 35, color: white);
        box(32, 48, 92, 15, ink, radius: 6);
        box(49, 23, 54, 30, purple, radius: 7);
        circle(109, 84, 24, aqua, edge: true);
        circle(109, 84, 15, white, edge: true);
        line(126, 101, 140, 116, ink, width: 10);
        break;
      case 32:
        circle(80, 70, 46, purple, edge: true);
        circle(100, 54, 38, ink);
        star(117, 28, 12, yellow);
        face(65, 94, r: 27, color: purple);
        break;
      case 33:
        box(31, 46, 99, 73, white, radius: 9);
        poly([
          const Offset(31, 50),
          const Offset(80, 87),
          const Offset(130, 50),
        ], purple);
        star(80, 84, 19, pink);
        break;
      case 34:
        face(80, 72, r: 44, color: yellow);
        box(52, 77, 56, 24, purple, radius: 8);
        line(58, 89, 103, 89, ink, width: 3);
        circle(80, 89, 5, white, edge: true);
        break;
      case 35:
        bubble(23, 30, 65, 38, green, '✓');
        bubble(66, 57, 70, 38, pink, '?');
        bubble(29, 91, 63, 32, aqua, '✓');
        break;
      case 36:
        star(80, 75, 47, yellow);
        circle(67, 74, 4, ink);
        circle(93, 74, 4, ink);
        line(73, 84, 85, 84, ink, width: 3);
        spark(132, 36, 8, pink);
        break;
      case 37:
        poly([
          const Offset(27, 42),
          const Offset(61, 31),
          const Offset(97, 43),
          const Offset(132, 31),
          const Offset(132, 106),
          const Offset(97, 117),
          const Offset(61, 105),
          const Offset(27, 117),
        ], white);
        line(61, 32, 61, 105, aqua, width: 3);
        line(97, 43, 97, 116, aqua, width: 3);
        circle(80, 65, 22, pink, edge: true);
        poly([
          const Offset(62, 74),
          const Offset(80, 101),
          const Offset(98, 74),
        ], pink);
        circle(80, 64, 8, white);
        break;
      case 38:
        card(61, 76, 54, 73, white, '?', turn: -.19);
        card(102, 67, 54, 73, purple, '!', turn: .17);
        break;
      case 39:
        circle(80, 65, 43, purple, edge: true);
        star(80, 65, 24, white);
        box(48, 102, 64, 16, yellow, radius: 5);
        spark(124, 35, 8, white);
        break;
      case 40:
        poly([
          const Offset(29, 50),
          const Offset(79, 31),
          const Offset(132, 50),
          const Offset(132, 105),
          const Offset(79, 123),
          const Offset(29, 105),
        ], yellow);
        poly([
          const Offset(29, 50),
          const Offset(79, 69),
          const Offset(132, 50),
          const Offset(79, 31),
        ], white);
        line(79, 69, 79, 123, ink);
        label('?', 105, 84, 30, ink);
        break;
      case 41:
        hand(80, 80, color: yellow, factor: 1);
        for (int i = 0; i < 5; i++)
          circle(49.0 + i * 15, 21.0 + (i == 2 ? 0 : 5), 3, pink);
        break;
      case 42:
        card(51, 73, 55, 81, aqua, 'A', turn: -.10);
        card(110, 73, 55, 81, pink, 'B', turn: .10);
        star(80, 74, 16, yellow);
        break;
      case 43:
        card(79, 73, 77, 95, white, '?', turn: -.07);
        bubble(106, 21, 39, 29, pink, '…');
        break;
      case 44:
        box(45, 22, 70, 95, aqua, radius: 18);
        box(55, 34, 50, 35, white, radius: 9);
        line(58, 52, 101, 52, ink, width: 2);
        circle(59, 91, 6, yellow, edge: true);
        circle(101, 91, 6, yellow, edge: true);
        line(55, 118, 44, 131, white);
        line(105, 118, 117, 131, white);
        break;
      case 45:
        card(48, 74, 43, 58, purple, 'A', turn: -.12);
        card(85, 74, 43, 58, green, 'B');
        card(121, 74, 43, 58, pink, 'C', turn: .13);
        break;
      case 46:
        face(80, 37, r: 22, color: yellow);
        box(62, 61, 36, 35, purple, radius: 11);
        line(66, 70, 31, 40, yellow, width: 11);
        line(94, 70, 128, 40, yellow, width: 11);
        line(72, 94, 49, 122, aqua, width: 12);
        line(88, 94, 110, 119, aqua, width: 12);
        break;
      case 47:
        circle(56, 61, 31, pink, edge: true);
        circle(103, 61, 31, pink, edge: true);
        poly(
          [const Offset(28, 65), const Offset(80, 124), const Offset(132, 65)],
          pink,
          edge: false,
        );
        face(58, 60, r: 17, color: yellow);
        face(102, 60, r: 17, color: aqua);
        break;
      case 48:
        box(31, 28, 90, 94, white, radius: 9);
        poly(
          [
            const Offset(41, 105),
            const Offset(62, 74),
            const Offset(84, 94),
            const Offset(103, 57),
            const Offset(111, 105),
          ],
          aqua,
          edge: false,
        );
        circle(58, 47, 10, yellow);
        line(91, 102, 135, 36, purple, width: 15);
        line(91, 102, 82, 116, ink, width: 7);
        break;
      case 49:
        face(80, 84, r: 36, color: yellow);
        card(80, 35, 64, 48, purple, '?', turn: .08);
        break;
      case 50:
        box(45, 20, 70, 10, pink, radius: 4);
        box(45, 110, 70, 10, pink, radius: 4);
        poly([
          const Offset(51, 31),
          const Offset(109, 31),
          const Offset(106, 51),
          const Offset(82, 70),
          const Offset(106, 90),
          const Offset(109, 110),
          const Offset(51, 110),
          const Offset(55, 89),
          const Offset(78, 70),
          const Offset(55, 51),
        ], white);
        poly(
          [const Offset(57, 40), const Offset(103, 40), const Offset(80, 66)],
          yellow,
          edge: false,
        );
        poly(
          [const Offset(57, 102), const Offset(103, 102), const Offset(80, 82)],
          yellow,
          edge: false,
        );
        break;
      default:
        face(80, 70, color: accent);
        break;
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant PartyArtPainter oldDelegate) =>
      oldDelegate.id != id || oldDelegate.compact != compact;
}
