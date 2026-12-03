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
  bool get finite => [x,y,dx,dy,vx,vy].every((v)=>v.isFinite);
  bool get meaningful => finite && distance >= .04 && (speed >= .3 || distance >= .12);
  bool get upward => meaningful && dy < -.04 && dy.abs() > dx.abs() * .65;
  bool get horizontal => meaningful && dx.abs() >= .075 && dx.abs() >= dy.abs();
  int get direction => (dx == 0 ? vx : dx) < 0 ? -1 : 1;
  int get rotationDirection {
    final cross = (x - .5) * dy - (y - .5) * dx;
    return cross.abs() > .006 ? (cross < 0 ? -1 : 1) : direction;
  }
}

class CapShot {
  const CapShot(this.x, this.y, this.power, {this.path = const [], this.bounces = const []});
  final List<double> bounces;
  final List<({double x, double y})> path;

  /// The same sampled trajectory drives motion, trail and final scoring.
  ({double x, double y}) positionAt(double progress) {
    final t = progress.clamp(0.0, 1.0).toDouble();
    if (path.isEmpty) {
      return (x: startX + (x-startX)*t, y: startY + (y-startY)*t);
    }
    final index = t * (path.length - 1);
    final a = path[index.floor()], b = path[index.ceil()];
    final dt = index - index.floor();
    return (x: a.x+(b.x-a.x)*dt, y: a.y+(b.y-a.y)*dt);
  }
  final double x, y, power;
  static const startX = .5, startY = .84, targetX = .5, targetY = .22;
  int get score =>
      (math.sqrt(math.pow((x - targetX) * .72, 2) + math.pow(y - targetY, 2)) *
              1000)
          .round();

  static CapShot? from(FlickInput input, {bool challenge = false}) {
    if (!input.upward) return null;
    final velocity = math.max(0.0, -input.vy).clamp(0.0, 5.0).toDouble();
    final distance = (-input.dy).clamp(0.0, 1.0).toDouble();
    final power = (.08 + velocity * .17 + distance * .55)
        .clamp(.08, 1.10)
        .toDouble();
    final side = (input.dx.clamp(-1.0,1.0) * .48 + input.vx.clamp(-3.0, 3.0) * .055) * power;
    // The disc slows naturally inside the animation. Reflect remaining
    // movement at the rails; challenge mode adds one cushioned bumper.
    var x = startX, y = startY;
    const steps = 72;
    // Normalize a decreasing velocity profile so unobstructed travel distance
    // stays identical while the rendered cap genuinely decelerates.
    const friction=.985;
    final distanceScale=(1-math.pow(friction,steps))/(1-friction);
    var dx = side / distanceScale, dy = -power * .76 / distanceScale;
    final path = <({double x, double y})>[(x:x,y:y)];
    final bounces = <double>[];
    for (var i=0;i<steps;i++) {
      var nx=x+dx, ny=y+dy;
      var bounced = false;
      if (nx < .10 || nx > .90) {
        final edge=nx < .10 ? .10 : .90;
        nx=edge+(edge-nx)*.65;
        dx=-dx*.65;
        bounced = true;
      }
      if (ny < .09 || ny > startY) {
        final edge=ny < .09 ? .09 : startY;
        ny=edge+(edge-ny)*.55;
        dy=-dy*.55;
        bounced = true;
      }
      // Bumper's rendered rectangle is .40–.60 × .44–.48; the
      // collision region includes a small allowance for the cap radius.
      if (challenge && dy<0 && y>=.51 && ny<.51 && nx>.36 && nx<.64) {
        ny=.51+(.51-ny)*.55;
        dy=-dy*.55;
        bounced = true;
      }
      x=nx.clamp(.10,.90).toDouble(); y=ny.clamp(.09,startY).toDouble();
      dx*=friction;dy*=friction;
      path.add((x:x,y:y));
      if (bounced) bounces.add((i+1)/steps);
    }
    return CapShot(x,y,power,path:List.unmodifiable(path),bounces:List.unmodifiable(bounces));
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
    (3 + milliseconds ~/ 120).clamp(3, 100).toInt();
