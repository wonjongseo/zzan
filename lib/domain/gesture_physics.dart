import 'dart:math' as math;

/// Distances and velocities are normalized to the playing field, so a small
/// phone and a large phone require approximately the same physical gesture.
class FlickInput {
  const FlickInput({
    required this.x,
    required this.y,
    required this.dx,
    required this.dy,
    required this.vx,
    required this.vy,
  });
  final double x, y, dx, dy, vx, vy;
  double get distance => math.sqrt(dx * dx + dy * dy);
  double get speed => math.sqrt(vx * vx + vy * vy);
  bool get meaningful => distance >= .04 && (speed >= .3 || distance >= .12);
  bool get upward => meaningful && dy < -.04 && dy.abs() > dx.abs() * .65;
  bool get horizontal => meaningful && dx.abs() >= .075 && dx.abs() >= dy.abs();
  int get direction => (dx == 0 ? vx : dx) < 0 ? -1 : 1;
  int get rotationDirection {
    final cross = (x - .5) * dy - (y - .5) * dx;
    return cross.abs() > .006 ? (cross < 0 ? -1 : 1) : direction;
  }
}

class CapShot {
  const CapShot(this.x, this.y, this.power);
  final double x, y, power;
  static const startX = .5, startY = .84, targetX = .5, targetY = .22;
  int get score =>
      (math.sqrt(math.pow((x - targetX) * .72, 2) + math.pow(y - targetY, 2)) *
              1000)
          .round();

  static CapShot? from(FlickInput input) {
    if (!input.upward) return null;
    final velocity = math.max(0.0, -input.vy).clamp(0.0, 5.0).toDouble();
    final distance = (-input.dy).clamp(0.0, 1.0).toDouble();
    final power = (.08 + velocity * .17 + distance * .55)
        .clamp(.08, 1.10)
        .toDouble();
    final side = (input.dx * .48 + input.vx.clamp(-3.0, 3.0) * .055) * power;
    return CapShot(
      (startX + side).clamp(.10, .90).toDouble(),
      (startY - power * .76).clamp(.09, startY).toDouble(),
      power,
    );
  }
}

/// A uniformly drawn result is independent of gesture direction or strength.
/// The gesture controls animation, not the probability of choosing a player.
double wheelDestination(
  double current,
  int count,
  int picked,
  int direction, {
  int turns = 5,
}) {
  final full = 2 * math.pi;
  final desired = -math.pi / 2 - (picked + .5) * full / count;
  final correction = direction >= 0
      ? ((desired - current) % full + full) % full
      : -(((current - desired) % full + full) % full);
  return current +
      (direction >= 0 ? 1 : -1) * math.max(2, turns) * full +
      correction;
}

int wheelDuration(double speed, {required bool reduced}) =>
    reduced ? 100 : (1700 + speed.clamp(.0, 5.0) * 290).round();

int pourAmount(int milliseconds) =>
    (3 + milliseconds ~/ 120).clamp(3, 12).toInt();
