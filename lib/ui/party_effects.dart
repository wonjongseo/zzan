import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/services.dart';

/// Finite, non-blocking effects layered over gameplay. Never intercepts touches.
class FeedbackSurface extends StatefulWidget {
  const FeedbackSurface({
    super.key,
    required this.service,
    required this.child,
  });
  final FeedbackService service;
  final Widget child;
  @override
  State<FeedbackSurface> createState() => _FeedbackSurfaceState();
}

class _FeedbackSurfaceState extends State<FeedbackSurface>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(vsync: this);
  FeedbackKind? kind;

  @override
  void initState() {
    super.initState();
    widget.service.visual.addListener(_event);
  }

  void _event() {
    if (!mounted) return;
    final event = widget.service.visual.value;
    if (event == null ||
        widget.service.settings.reduced.value ||
        MediaQuery.maybeOf(context)?.disableAnimations == true) {
      controller.stop();
      controller.value = 1;
      return;
    }
    setState(() => kind = event.kind);
    controller.duration = Duration(
      milliseconds: switch (event.kind) {
        FeedbackKind.celebration || FeedbackKind.finish => 850,
        FeedbackKind.reveal ||
        FeedbackKind.wrong ||
        FeedbackKind.correct => 430,
        FeedbackKind.tap || FeedbackKind.tick => 170,
        _ => 300,
      },
    );
    controller.forward(from: 0);
  }

  @override
  void dispose() {
    widget.service.visual.removeListener(_event);
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: controller,
            builder: (context, _) => kind == null || controller.value >= 1
                ? const SizedBox.shrink()
                : CustomPaint(
                    painter: _FeedbackPainter(kind!, controller.value),
                  ),
          ),
        ),
      ),
    ],
  );
}

class _FeedbackPainter extends CustomPainter {
  _FeedbackPainter(this.kind, this.t);
  final FeedbackKind kind;
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final color = switch (kind) {
      FeedbackKind.wrong || FeedbackKind.finish => const Color(0xffff7897),
      FeedbackKind.countdown ||
      FeedbackKind.heartbeat => const Color(0xffffc465),
      FeedbackKind.reveal => const Color(0xffcbabff),
      FeedbackKind.impact => const Color(0xff72dfef),
      _ => const Color(0xffd6ff54),
    };
    final fade = (1 - t).clamp(0.0, 1.0).toDouble();
    final small = kind == FeedbackKind.tap || kind == FeedbackKind.tick;
    final inset = 2 + t * 8;
    final rect = Rect.fromLTWH(
      inset,
      inset,
      math.max(0.0, size.width - 2 * inset),
      math.max(0.0, size.height - 2 * inset),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(22)),
      Paint()
        ..color = color.withValues(alpha: fade * (small ? .22 : .7))
        ..style = PaintingStyle.stroke
        ..strokeWidth = small ? 2 : 6,
    );
    if (small) return;
    final burst =
        kind == FeedbackKind.celebration ||
        kind == FeedbackKind.finish ||
        kind == FeedbackKind.reveal ||
        kind == FeedbackKind.correct;
    if (burst) {
      final colors = [
        color,
        const Color(0xffffc465),
        const Color(0xffcbabff),
        const Color(0xff72dfef),
        const Color(0xffff9dc2),
      ];
      for (int i = 0; i < (kind == FeedbackKind.reveal ? 12 : 36); i++) {
        final angle = i * 2.39996;
        final speed = .45 + (i % 7) * .1;
        final radius = (24 + t * size.shortestSide * .68) * speed;
        final x = size.width / 2 + math.cos(angle) * radius;
        final y = size.height * .33 + math.sin(angle) * radius + t * t * 90;
        canvas.save();
        canvas.translate(x, y);
        canvas.rotate(angle + t * 5);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: 5 + (i % 4).toDouble(),
              height: 12,
            ),
            const Radius.circular(2),
          ),
          Paint()
            ..color = colors[i % colors.length].withValues(alpha: fade * .9),
        );
        canvas.restore();
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FeedbackPainter oldDelegate) =>
      oldDelegate.kind != kind || oldDelegate.t != t;
}

/// Local entrance motion without leaving previous secret content on screen.
class PartyEntrance extends StatelessWidget {
  const PartyEntrance({
    super.key,
    required this.child,
    this.token,
    this.flip = false,
    this.enabled = true,
  });
  final Widget child;
  final Object? token;
  final bool flip, enabled;
  @override
  Widget build(BuildContext context) {
    if (!enabled || MediaQuery.of(context).disableAnimations) return child;
    return TweenAnimationBuilder<double>(
      key: ValueKey(token),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: flip ? 380 : 200),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, v, content) => Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, .001)
          ..rotateY(flip ? (1 - v) * 1.25 : 0),
        child: Transform.scale(
          scale: .92 + .08 * v,
          child: Opacity(opacity: .55 + v * .45, child: content),
        ),
      ),
    );
  }
}
