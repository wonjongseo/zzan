import 'dart:async';
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../domain/gesture_physics.dart';

/// Full playing field rather than a direction pad. Pan gestures never share a
/// scrollable parent. A short tap or cancelled gesture is not a shot.
class FlickSurface extends StatefulWidget {
  const FlickSurface({
    super.key,
    required this.child,
    required this.onFlick,
    this.enabled = true,
    this.acceptStart,
    this.onDrag,
    this.onCancel,
  });
  final Widget child;
  final ValueChanged<FlickInput> onFlick;
  final bool enabled;
  final bool Function(Offset normalized)? acceptStart;
  final ValueChanged<FlickInput>? onDrag;
  final VoidCallback? onCancel;
  @override
  State<FlickSurface> createState() => _FlickSurfaceState();
}

class _FlickSurfaceState extends State<FlickSurface> {
  Offset? origin, last;
  Size size = Size.zero;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      size = Size(box.maxWidth, box.maxHeight);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanDown: widget.enabled
            ? (d) {
                final norm = Offset(
                  d.localPosition.dx / math.max(1, size.width),
                  d.localPosition.dy / math.max(1, size.height),
                );
                origin = widget.acceptStart?.call(norm) == false
                    ? null
                    : d.localPosition;
                last = origin;
              }
            : null,
        onPanUpdate: widget.enabled
            ? (d) {
                if (origin == null) return;
                last = d.localPosition;
                widget.onDrag?.call(_input(Offset.zero));
              }
            : null,
        onPanEnd: widget.enabled
            ? (d) {
                if (origin == null) return;
                final input = _input(d.velocity.pixelsPerSecond);
                origin = last = null;
                if (input.meaningful) {
                  widget.onFlick(input);
                } else {
                  widget.onCancel?.call();
                }
              }
            : null,
        onPanCancel: widget.enabled
            ? () {
                origin = last = null;
                widget.onCancel?.call();
              }
            : null,
        child: widget.child,
      );
    },
  );

  FlickInput _input(Offset velocity) {
    final w = math.max(1.0, size.width);
    final h = math.max(1.0, size.height);
    final start = origin!;
    final delta = (last ?? start) - start;
    return FlickInput(
      x: start.dx / w,
      y: start.dy / h,
      dx: delta.dx / w,
      dy: delta.dy / h,
      vx: velocity.dx / w,
      vy: velocity.dy / h,
    );
  }
}

class CapTrack extends StatelessWidget {
  const CapTrack({
    super.key,
    required this.x,
    required this.y,
    required this.progress,
    this.aim,
    this.landed = false,
    this.shot,
    this.challenge = false,
  });
  final double x, y, progress;
  final FlickInput? aim;
  final bool landed, challenge;
  final CapShot? shot;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: CustomPaint(
      painter: _CapTrackPainter(x, y, progress, aim, landed, shot, challenge),
      size: Size.infinite,
    ),
  );
}

class _CapTrackPainter extends CustomPainter {
  _CapTrackPainter(this.x, this.y, this.progress, this.aim, this.landed, this.shot, this.challenge);
  final double x, y, progress;
  final FlickInput? aim;
  final bool landed, challenge;
  final CapShot? shot;
  @override
  void paint(Canvas c, Size s) {
    if (s.isEmpty) return;
    final rect = Offset.zero & s;
    c.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff18423c), Color(0xff152522)],
        ).createShader(rect),
    );
    final unit = math.min(s.width, s.height);
    final center = Offset(
      s.width * CapShot.targetX,
      s.height * CapShot.targetY,
    );
    final p = Offset(x * s.width, y * s.height);
    final start = Offset(s.width * CapShot.startX, s.height * CapShot.startY);
    final line = Paint()
      ..color = Colors.white.withValues(alpha: .12)
      ..strokeWidth = 1.2;
    for (int i = 1; i < 10; i++) {
      final yy = s.height * i / 10;
      c.drawLine(Offset(14, yy), Offset(s.width - 14, yy), line);
    }
    for (final fraction in [.19, .34, .50, .66, .81]) {
      c.drawLine(
        Offset(s.width * fraction, 10),
        Offset(s.width * fraction, s.height - 10),
        line,
      );
    }
    c.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(7), const Radius.circular(22)),
      Paint()
        ..color = const Color(0xff79c6b5).withValues(alpha: .45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (int i = 3; i >= 1; i--) {
      c.drawCircle(
        center,
        unit * (.055 + i * .029),
        Paint()..color = const Color(0xffd6ff54).withValues(alpha: .11),
      );
      c.drawCircle(
        center,
        unit * (.055 + i * .029),
        Paint()
          ..color = const Color(0xffd6ff54).withValues(alpha: .65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
    c.drawCircle(center, unit * .025, Paint()..color = const Color(0xffd6ff54));
    c.drawLine(
      Offset(14, start.dy),
      Offset(s.width - 14, start.dy),
      Paint()
        ..color = Colors.white38
        ..strokeWidth = 2,
    );
    if (challenge) {
      final bumper=Rect.fromLTRB(s.width*.40,s.height*.44,s.width*.60,s.height*.48);
      c.drawRRect(RRect.fromRectAndRadius(bumper.shift(const Offset(0,4)),const Radius.circular(8)),Paint()..color=Colors.black54);
      c.drawRRect(RRect.fromRectAndRadius(bumper,const Radius.circular(8)),Paint()..color=const Color(0xffffb949));
      c.drawLine(bumper.topLeft+const Offset(5,3),bumper.topRight+const Offset(-5,3),Paint()..color=Colors.white70..strokeWidth=2);
    }
    if (aim != null) {
      final end = start + Offset(aim!.dx * s.width, aim!.dy * s.height);
      final preview = end - start;
      for (int i = 1; i <= 6; i++) {
        c.drawCircle(
          start + preview * (i / 6),
          3.0 + i * .25,
          Paint()
            ..color = const Color(0xffd6ff54).withValues(alpha: .20 + i * .1),
        );
      }
    }
    if (progress > 0 && !landed) {
      for (int i = 1; i <= 5; i++) {
        final past=shot?.positionAt((progress-i*.085).clamp(0.0,1.0).toDouble());
        final trail = past==null?Offset.lerp(p,start,i*.085)!:Offset(past.x*s.width,past.y*s.height);
        c.drawCircle(
          trail,
          unit * .062 * (1 - i * .09),
          Paint()
            ..color = const Color(0xffffb949).withValues(alpha: .18 - i * .025),
        );
      }
    }
    final r = (unit * .072).clamp(15.0, 29.0).toDouble();
    c.save();
    c.translate(p.dx, p.dy);
    if (!landed) c.rotate(progress * math.pi * 5);
    c.drawCircle(const Offset(2, 5), r + 2, Paint()..color = Colors.black45);
    c.drawCircle(Offset.zero, r, Paint()..color = const Color(0xfffa9256));
    for (int i = 0; i < 18; i++) {
      final a = i * 2 * math.pi / 18;
      c.drawLine(
        Offset(math.cos(a) * r * .86, math.sin(a) * r * .86),
        Offset(math.cos(a) * r, math.sin(a) * r),
        Paint()
          ..color = const Color(0xff6e3e43)
          ..strokeWidth = 2.5
          ..strokeCap = StrokeCap.round,
      );
    }
    c.drawCircle(
      Offset.zero,
      r * .74,
      Paint()..color = const Color(0xffffd482),
    );
    c.drawCircle(
      Offset.zero,
      r * .46,
      Paint()..color = const Color(0xfff76d84),
    );
    c.drawCircle(Offset.zero, r * .16, Paint()..color = Colors.white);
    c.restore();
    if (landed)
      c.drawCircle(
        p,
        r + 7,
        Paint()
          ..color = Colors.white70
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(covariant _CapTrackPainter old) =>
      old.x != x ||
      old.y != y ||
      old.progress != progress ||
      old.aim != aim ||
      old.landed != landed || old.shot != shot || old.challenge != challenge;
}

class BalanceTrack extends StatelessWidget {
  const BalanceTrack({super.key, required this.ball});
  final double ball;
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: CustomPaint(size: Size.infinite, painter: _BalancePainter(ball)),
  );
}

class _BalancePainter extends CustomPainter {
  _BalancePainter(this.ball);
  final double ball;
  @override
  void paint(Canvas c, Size s) {
    final rect = Offset.zero & s;
    c.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xff23284b), Color(0xff121c32)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );
    final y = s.height * .52;
    final radius = math
        .min(s.width * .085, s.height * .16)
        .clamp(10.0, 29.0)
        .toDouble();
    final half = math.max(0.0, s.width / 2 - radius - 15);
    final safe = Rect.fromCenter(
      center: Offset(s.width / 2, y),
      width: half * .48,
      height: math.min(s.height * .65, 130.0),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(safe, const Radius.circular(18)),
      Paint()..color = const Color(0xffd6ff54).withValues(alpha: .17),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(safe, const Radius.circular(18)),
      Paint()
        ..color = const Color(0xffd6ff54)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    final rail = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(s.width / 2, y + radius + 9),
        width: s.width - 22,
        height: 10,
      ),
      const Radius.circular(8),
    );
    c.drawRRect(rail, Paint()..color = const Color(0xff72dfef));
    final point = Offset(s.width / 2 + ball * half, y);
    c.drawCircle(
      point + const Offset(4, 6),
      radius + 2,
      Paint()..color = Colors.black38,
    );
    c.drawCircle(
      point,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.4, -.5),
          colors: [
            Colors.white,
            const Color(0xffa6db5e),
            const Color(0xff3a7350),
          ],
        ).createShader(Rect.fromCircle(center: point, radius: radius)),
    );
    c.drawCircle(
      point,
      radius,
      Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant _BalancePainter old) => old.ball != ball;
}

/// Touch-and-hold commits only on release. Cancellation discards the preview.
/// The secret threshold is never passed into this widget.
class PourCup extends StatefulWidget {
  const PourCup({
    super.key,
    required this.water,
    required this.enabled,
    required this.onCommit,
    required this.onPour,
    required this.reduced,
    this.sunk = false,
  });
  final double water;
  final bool enabled, reduced, sunk;
  final ValueChanged<int> onCommit;
  final VoidCallback onPour;
  @override
  State<PourCup> createState() => _PourCupState();
}

class _PourCupState extends State<PourCup> {
  int? pointer;
  int ml = 0, elapsed = 0;
  Timer? timer;
  void begin(int id) {
    if (!widget.enabled || pointer != null) return;
    pointer = id;
    elapsed = 0;
    setState(() => ml = 3);
    widget.onPour();
    timer = Timer.periodic(const Duration(milliseconds: 120), (t) {
      if (!mounted || pointer == null || !widget.enabled) {
        t.cancel();
        return;
      }
      elapsed += 120;
      final next = pourAmount(elapsed);
      if (next != ml) {
        setState(() => ml = next);
        if ((next - 3) % 4 == 0) widget.onPour();
      }
      if (widget.water + next >= 100) {
        end(id, commit: true);
      }
    });
  }

  void end(int id, {required bool commit}) {
    if (pointer != id) return;
    timer?.cancel();
    pointer = null;
    final amount = ml;
    setState(() => ml = 0);
    if (commit && widget.enabled && amount > 0) widget.onCommit(amount);
  }

  @override
  void didUpdateWidget(covariant PourCup old) {
    super.didUpdateWidget(old);
    if (!widget.enabled && pointer != null) {
      timer?.cancel();
      pointer = null;
      ml = 0;
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: tx('누르고 유지해 물 붓기', '長押しで水を注ぐ', 'Hold to pour water'),
    button: true,
    onTap: widget.enabled ? () => widget.onCommit(3) : null,
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => begin(e.pointer),
      onPointerUp: (e) => end(e.pointer, commit: true),
      onPointerCancel: (e) => end(e.pointer, commit: false),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: ColoredBox(
          color: const Color(0xff1e3047),
          child: Stack(
            fit: StackFit.expand,
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(
                  end: (widget.water + ml).clamp(0.0, 100.0).toDouble(),
                ),
                duration: Duration(milliseconds: widget.reduced ? 0 : 130),
                builder: (_, level, __) =>
                    CustomPaint(painter: _CupPainter(level, pointer != null, widget.sunk)),
              ),
              Positioned(
                left: 12,
                right: 12,
                top: 12,
                child: Text(
                  ml > 0 ? '+$ml ml' : tx('누르고 유지', '長押し', 'HOLD TO POUR'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 20,
                    color: Color(0xff72dfef),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _CupPainter extends CustomPainter {
  _CupPainter(this.level, this.pouring, this.sunk);
  final double level;
  final bool pouring, sunk;
  @override
  void paint(Canvas c, Size s) {
    final top = s.height * .25, bottom = s.height * .89;
    final w = math.min(s.width * .56, 205.0), cx = s.width / 2;
    final left = cx - w / 2, right = cx + w / 2;
    final cup = Path()
      ..moveTo(left, top)
      ..lineTo(left + w * .11, bottom - 13)
      ..quadraticBezierTo(left + w * .14, bottom, left + w * .23, bottom)
      ..lineTo(right - w * .23, bottom)
      ..quadraticBezierTo(right - w * .14, bottom, right - w * .11, bottom - 13)
      ..lineTo(right, top);
    c.save();
    c.clipPath(Path.from(cup)..close());
    c.drawRect(
      Rect.fromLTRB(left, top, right, bottom),
      Paint()..color = Colors.white.withValues(alpha: .055),
    );
    final surface = bottom - (bottom - top) * level / 100;
    final liquid = Rect.fromLTRB(left, surface, right, math.max(bottom,surface+1));
    final wave= (pouring || sunk) ? math.sin(level*.65)*7 : 0.0;
    final waterPath=Path()..moveTo(left,surface)
      ..quadraticBezierTo(cx-w*.25,surface+wave,cx,surface)
      ..quadraticBezierTo(cx+w*.25,surface-wave,right,surface)
      ..lineTo(right,bottom)..lineTo(left,bottom)..close();
    c.drawPath(
      waterPath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xff72dfef), Color(0xff277bbd)],
        ).createShader(liquid),
    );
    if (level > 0)
      c.drawOval(
        Rect.fromCenter(center: Offset(cx, surface), width: w, height: 13),
        Paint()..color = const Color(0xffaaf4ff),
      );
    c.restore();
    c.drawPath(
      cup,
      Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    c.drawOval(
      Rect.fromCenter(center: Offset(cx, top), width: w, height: 18),
      Paint()
        ..color = Colors.white54
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    if (sunk) {
      for (var i=0;i<12;i++) {
        final a=i*math.pi/6;
        final p=Offset(cx+math.cos(a)*(w*.34+level*.10),surface-22+math.sin(a)*24);
        c.drawOval(Rect.fromCenter(center:p,width:5+i%3*2,height:9),Paint()..color=const Color(0xff72dfef));
      }
    }
    if (pouring) {
      c.drawLine(
        Offset(cx, top * .44),
        Offset(cx, surface),
        Paint()
          ..color = const Color(0xff72dfef)
          ..strokeWidth = 7
          ..strokeCap = StrokeCap.round,
      );
      c.drawCircle(
        Offset(cx, surface),
        10,
        Paint()..color = Colors.white.withValues(alpha: .6),
      );
    }
    for (int i = 1; i < 5; i++) {
      final yy = bottom - (bottom - top) * i / 5;
      c.drawLine(
        Offset(right + 5, yy),
        Offset(right + 17, yy),
        Paint()
          ..color = Colors.white38
          ..strokeWidth = 1.4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CupPainter old) =>
      old.level != level || old.pouring != pouring || old.sunk != sunk;
}

/// Stylized original fourteen-sided die with changing face value.
class DiceFace extends StatelessWidget {
  const DiceFace({super.key, required this.value});
  final int value;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(156, 156), painter: _DicePainter(value));
}

class _DicePainter extends CustomPainter {
  _DicePainter(this.value);
  final int value;
  @override
  void paint(Canvas c, Size s) {
    final center = Offset(s.width / 2, s.height / 2),
        r = math.min(s.width, s.height) * .46;
    final points = List.generate(
      6,
      (i) =>
          center +
          Offset(
                math.cos(-math.pi / 2 + i * math.pi / 3),
                math.sin(-math.pi / 2 + i * math.pi / 3),
              ) *
              r,
    );
    final shape = Path()..addPolygon(points, true);
    c.drawPath(
      shape.shift(const Offset(0, 7)),
      Paint()..color = Colors.black38,
    );
    c.drawPath(shape, Paint()..color = const Color(0xffe79f4f));
    for (int i = 0; i < 6; i++) {
      final tri = Path()
        ..addPolygon([center, points[i], points[(i + 1) % 6]], true);
      c.drawPath(
        tri,
        Paint()
          ..color = [
            const Color(0xffffdb8e),
            const Color(0xffefa95c),
            const Color(0xffda7544),
          ][i % 3],
      );
      c.drawPath(
        tri,
        Paint()
          ..color = const Color(0xff6f4651)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.3,
      );
    }
    final inner = Path()
      ..addPolygon(
        List.generate(6, (i) => center + (points[i] - center) * .53),
        true,
      );
    c.drawPath(inner, Paint()..color = const Color(0xfffff4c8));
    c.drawPath(
      inner,
      Paint()
        ..color = const Color(0xff6f4651)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    final tp = TextPainter(
      text: TextSpan(
        text: value == 0 ? '?' : '$value',
        style: TextStyle(
          fontSize: r * .65,
          fontWeight: FontWeight.w900,
          color: const Color(0xff592f4a),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  bool shouldRepaint(covariant _DicePainter old) => old.value != value;
}
