import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zzan/core/audio_palette.dart';
import 'package:zzan/domain/gesture_physics.dart';
import 'package:zzan/ui/gesture_boards.dart';

void main() {
  FlickInput flick({
    double dx = 0,
    double dy = -.24,
    double vx = 0,
    double vy = -2,
  }) => FlickInput(x: .5, y: .84, dx: dx, dy: dy, vx: vx, vy: vy);

  test(
    'cap physics rejects taps and downward strokes, controls distance and aim',
    () {
      expect(CapShot.from(flick(dy: 0, vy: 0)), isNull);
      expect(CapShot.from(flick(dy: .2, vy: 2)), isNull);
      final slow = CapShot.from(flick(vy: -.8))!;
      final strong = CapShot.from(flick(vy: -4.6))!;
      final angled = CapShot.from(flick(dx: .12, vx: .8, vy: -2.4))!;
      expect(slow.y, greaterThan(strong.y));
      expect(angled.x, greaterThan(.5));
      expect(strong.y, lessThan(CapShot.targetY));
      expect(strong.score, greaterThanOrEqualTo(0));
    },
  );
  test('cap trajectories are finite, bounded and finish at the scored point',(){
    final random=math.Random(72);
    for(var i=0;i<1000;i++){
      final input=flick(dx:(random.nextDouble()-.5)*.8,dy:-.1-random.nextDouble()*.9,vx:(random.nextDouble()-.5)*8,vy:-random.nextDouble()*6);
      final shot=CapShot.from(input,challenge:i.isEven);if(shot==null)continue;
      expect(shot.path.every((p)=>p.x.isFinite&&p.y.isFinite&&p.x>=.10&&p.x<=.90&&p.y>=.09&&p.y<=CapShot.startY),isTrue);
      expect(shot.positionAt(1),(x:shot.x,y:shot.y));expect(shot.score,greaterThanOrEqualTo(0));
    }
    expect(CapShot.from(flick(dx:double.nan)),isNull);expect(CapShot.from(flick(vy:double.infinity)),isNull);
  });
  test('wheel pointer lands on the picked player for every participant and direction', () {
    for (int count = 2; count <= 10; count++) {
      for (int pick = 0; pick < count; pick++) {
        for (final direction in [-1, 1]) {
          for (final initial in [-17.2, .3, 9.7]) {
            final end = wheelDestination(initial, count, pick, direction);
            final angle =
                ((-math.pi / 2 - end) % (2 * math.pi) + 2 * math.pi) %
                (2 * math.pi);
            expect((angle / (2 * math.pi / count)).floor(), pick);
            expect((end - initial).sign, direction);
          }
        }
      }
    }
    expect(
      wheelDuration(4, reduced: false),
      greaterThan(wheelDuration(1, reduced: false)),
    );
  });
  test(
    'pour amount caps without exposing the secret, flick direction checks',
    () {
      expect([0, 120, 480, 1080, 3000].map(pourAmount), [3, 4, 7, 12, 28]);
      expect(flick(dx: .2, dy: 0, vx: 2, vy: 0).horizontal, true);
      expect(flick(dx: -.2, dy: 0, vx: -2, vy: 0).direction, -1);
    },
  );
  test(
    'audio mapping includes game-specific sounds, variants and five themes',
    () {
      expect(allEffects.length, 39);
      expect(resolveSound('tap', 12, 0), 'tap');
      expect(resolveSound('tap', 12, 1), 'tap_alt');
      expect(resolveSound('tick', 21, 3), 'ratchet');
      expect(resolveSound('finish', 22, 0), 'bomb');
      expect(resolveSound('reveal', 31, 0), 'card');
      expect(resolveSound('tick', 15, 5, cue: 'note7'), 'note7');
      expect(
        [
          1,
          11,
          21,
          31,
          41,
        ].map((id) => resolveMusic(id, 'auto')).toSet().length,
        5,
      );
      expect(resolveMusic(20, 'chill'), 'party_chill');
      expect(gameAllowsMusic(16), false);
      expect(gameAllowsMusic(17), true);
    },
  );
  testWidgets('flick surface delivers normalized direction and rejects tap', (
    t,
  ) async {
    final inputs = <FlickInput>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              height: 300,
              child: FlickSurface(
                key: const ValueKey('flick'),
                onFlick: inputs.add,
                child: const ColoredBox(color: Colors.blue),
              ),
            ),
          ),
        ),
      ),
    );
    final area = find.byKey(const ValueKey('flick'));
    await t.tap(area);
    expect(inputs, isEmpty);
    await t.flingFrom(
      t.getCenter(area) + const Offset(0, 95),
      const Offset(30, -160),
      850,
    );
    await t.pump();
    expect(inputs, hasLength(1));
    expect(inputs.single.upward, true);
    expect(inputs.single.dx, greaterThan(0));
  });
  testWidgets(
    'hold previews amount, release commits and cancellation discards',
    (t) async {
      final commits = <int>[];
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                height: 300,
                child: PourCup(
                  key: const ValueKey('cup'),
                  water: 0,
                  enabled: true,
                  reduced: true,
                  onCommit: commits.add,
                  onPour: () {},
                ),
              ),
            ),
          ),
        ),
      );
      final center = t.getCenter(find.byKey(const ValueKey('cup')));
      final first = await t.startGesture(center);
      await t.pump(const Duration(milliseconds: 480));
      expect(commits, isEmpty);
      await first.up();
      await t.pump();
      expect(commits, [7]);
      final second = await t.startGesture(center);
      await t.pump(const Duration(milliseconds: 240));
      await second.cancel();
      await t.pump();
      expect(commits, [7]);
    },
  );
}
