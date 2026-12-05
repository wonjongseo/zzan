import 'dart:async';
import 'dart:math';

import 'package:flame/components.dart' hide Timer;
import 'package:flame/events.dart';
import 'package:flame/game.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../core/l10n.dart';
import '../core/services.dart';
import '../domain/game.dart';
import '../domain/rhythm.dart';
import 'game_base.dart';
import '../ui/gesture_boards.dart';

class SkillGame extends StatefulWidget {
  const SkillGame(this.context, {super.key});
  final GameContext context;
  @override
  State<SkillGame> createState() => _SkillGameState();
}

class _SkillGameState extends GameState<SkillGame> {
  @override
  GameContext get ctx => widget.context;
  final scores = <int, num>{};
  final reactionTrials=<int>[];
  static const trialCount=3;
  bool symbolMode=false;
  bool modesLocked=false;
  static const symbols=['●','▲','■','◆'];
  List<String> get symbolsNames=>[tx('원','丸','Circle'),tx('삼각형','三角','Triangle'),tx('사각형','四角','Square'),tx('마름모','ひし形','Diamond')];
  void finishReaction(int value){
    if(!active||ended||paused)return;
    reactionTrials.add(value.clamp(0,10000).toInt());
    if(reactionTrials.length==trialCount){final result=medianReaction(reactionTrials);reactionTrials.clear();finishPlayer(result);return;}
    clearTimers();watch.stop();refresh(()=>prepare());
  }
  bool active = false, ready = false, showMemory = false, tilt = false;
  int count = 0,
      expected = 1,
      ink = 0,
      word = 0,
      target = 0,
      errors = 0,
      sequenceIndex = 0,
      lit = -1;
  List<int> sequence = [], numbers = [];
  bool sensorAvailable = true;
  double ball = 0, stable = 0, drift = 0;
  int lastSwipe = 0;
  int lastBalanceMicros=0;
  double shakeOffset = 0;
  final watch = Stopwatch();
  TargetFlame? flame;
  final colorValues = [
    Colors.redAccent,
    Colors.blueAccent,
    Colors.greenAccent,
    Colors.amberAccent,
  ];
  List<String> get colorNames => [
    tx('빨강', '赤', 'Red'),
    tx('파랑', '青', 'Blue'),
    tx('초록', '緑', 'Green'),
    tx('노랑', '黄', 'Yellow'),
  ];
  @override
  void initState() {
    super.initState();
    prepare();
  }

  void prepare() {
    count = 0;
    expected = 1;
    errors = 0;
    active = false;
    ready = false;
    sequenceIndex = 0;
    lit = -1;
    ball = 0;
    stable = 0;
    drift = 0;
    lastSwipe = 0;
    lastBalanceMicros=0;
    shakeOffset = 0;
    tilt = false;
    showMemory = false;
    numbers = List.generate(9, (i) => i + 1)..shuffle(rng);
    sequence = List.generate(ctx.challenge ? 7 : 5, (_) => rng.nextInt(9));
    ink = rng.nextInt(4);
    word = rng.nextInt(4);
    target = rng.nextInt(9);
    flame = null;
    watch.reset();
  }

  bool get fast => [11, 16, 18].contains(ctx.game.id);
  void finishPlayer(num value) {
    if (!active || ended || paused) return;
    clearTimers();
    watch.stop();
    for (final s in subscriptions) {
      unawaited(s.cancel());
    }
    subscriptions.clear();
    feedback.emit(FeedbackKind.correct);
    scores[current.id] = value;
    if (scores.length == players.length) {
      finish(GameResult.ranked(scores, lowerWins: fast));
      return;
    }
    refresh(() {
      turn++;
      prepare();
    });
  }

  void newColor() {
    ink = rng.nextInt(4);
    word = rng.nextInt(4);
  }

  void start() {
    if(active||ended||paused)return;
    refresh(() {active=true;modesLocked=true;});
    tap();
    watch
      ..reset()
      ..start();
    switch (ctx.game.id) {
      case 11:
        later(Duration(milliseconds: 1200 + rng.nextInt(2600)), () {
          refresh(() => ready = true);
          watch
            ..reset()
            ..start();
          feedback.emit(FeedbackKind.reveal);
        });
        clock(10, () => finishReaction(10000));
        break;
      case 12:
        clock(ctx.challenge ? 3 : 5, () => finishPlayer(count));
        break;
      case 13:
        refresh(
          () => flame = TargetFlame(rng, () {
            if (active && !ended && !paused) {
              refresh(() => count++);
              feedback.emit(FeedbackKind.impact, cue: 'hit');
            }
          }, challenge: ctx.challenge),
        );
        clock(8, () => finishPlayer(count));
        break;
      case 14:
        clock(ctx.challenge ? 8 : 12, () => finishPlayer(count));
        break;
      case 15:
        refresh(() => showMemory = true);
        showNext();
        break;
      case 16:
        clock(20, () => finishPlayer(15000));
        break;
      case 17:
        clock(ctx.challenge ? 4 : 6, () => finishPlayer(count));
        if (tilt) {
          try {
            subscriptions.add(
              accelerometerEventStream().listen(
                (e) {
                  if (!active || paused) return;
                  final force = sqrt(e.x * e.x + e.y * e.y + e.z * e.z);
                  if (force > 12 && watch.elapsedMilliseconds > 350) {
                    watch
                      ..reset()
                      ..start();
                    refresh(() => count++);
                    feedback.emit(FeedbackKind.impact, cue: 'shake');
                  }
                },
                onError: (_) {
                  refresh(() {
                    sensorAvailable = false;
                    tilt = false;
                  });
                },
              ),
            );
          } catch (_) {
            refresh(() {
              sensorAvailable = false;
              tilt = false;
            });
          }
        }
        break;
      case 18:
        clock(ctx.challenge ? 20 : 30, () => finishPlayer(min(120000,(ctx.challenge ? 20000 : 30000) + errors * 1000)));
        break;
      case 19:
        clock(10, () => finishPlayer(max(0, count - errors * 2)));
        timers.add(
          Timer.periodic(Duration(milliseconds: ctx.challenge ? 320 : 500), (t) {
            if (!mounted || !active || paused) return;
            refresh(() => target = rng.nextInt(9));
          }),
        );
        break;
      case 20:
        clock(8, () => finishPlayer(stable.round()));
        timers.add(
          Timer.periodic(const Duration(milliseconds: 100), (t) {
            if (!active || paused) return;
            final now=watch.elapsedMicroseconds;
            final dt=((now-lastBalanceMicros)/1000).clamp(0.0,200.0).toDouble();
            lastBalanceMicros=now;
            refresh(() {
              if (!tilt) {
                drift = (drift + (rng.nextDouble() - .5) * (ctx.challenge ? .23 : .14)).clamp(
                  -.19,
                  .19,
                ).toDouble();
                // Sustained unstable motion, not a slider whose center always wins.
                ball = (ball + drift + (rng.nextDouble() - .5) * (ctx.challenge ? .08 : .045)).clamp(
                  -1,
                  1,
                ).toDouble();
              }
              if (ball.abs() < .24) stable=(stable+dt).clamp(0.0,8000.0).toDouble();
            });
          }),
        );
        if (tilt) {
          try {
            subscriptions.add(
              accelerometerEventStream().listen(
                (e) {
                  if (active && !paused) {
                    refresh(() => ball = (e.x / 7).clamp(-1, 1).toDouble());
                  }
                },
                onError: (_) {
                  refresh(() {
                    tilt = false;
                    sensorAvailable = false;
                  });
                },
              ),
            );
          } catch (_) {
            refresh(() {
              tilt = false;
              sensorAvailable = false;
            });
          }
        }
        break;
    }
  }

  void showNext() {
    if (sequenceIndex >= sequence.length) {
      refresh(() {
        showMemory = false;
        sequenceIndex = 0;
        lit = -1;
      });
      clock(ctx.challenge ? 12 : 15, () => finishPlayer(count));
      return;
    }
    refresh(() => lit = sequence[sequenceIndex]);
    feedback.emit(FeedbackKind.tick, cue: 'note${sequence[sequenceIndex]}');
    later(const Duration(milliseconds: 550), () {
      refresh(() => lit = -1);
      later(const Duration(milliseconds: 170), () {
        sequenceIndex++;
        showNext();
      });
    });
  }

  Widget tiles(int n, Widget Function(int) builder) => GridView.count(
    crossAxisCount: 3,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    mainAxisSpacing: 8,
    crossAxisSpacing: 8,
    children: List.generate(n, builder),
  );
  Widget tile(String label, VoidCallback? handler, {Color? color}) =>
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color ?? const Color(0xff30324d),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        onPressed: handler,
        child: Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 22),
        ),
      );
  Widget shakeArena() => arena(
    header: Column(
      children: [
        currentPlayer(),
        const SizedBox(height: 6),
        heading(
          '$seconds s · $count',
          detail: tilt
              ? tx('작고 안전하게 움직이세요', '小さく安全に動かそう', 'Small safe movements')
              : tx(
                  '손가락을 좌우로 번갈아 튕기세요',
                  '左右交互にフリック',
                  'Flick left and right alternately',
                ),
        ),
      ],
    ),
    board: FlickSurface(
      key: const ValueKey('shake-flick-arena'),
      enabled: !tilt,
      onDrag: (f) => refresh(() => shakeOffset = (f.dx * 150).clamp(-75, 75).toDouble()),
      onCancel: () => refresh(() => shakeOffset = 0),
      onFlick: (f) {
        refresh(() {
          shakeOffset = 0;
          if (f.horizontal && f.direction != lastSwipe) {
            lastSwipe = f.direction;
            count++;
            feedback.emit(FeedbackKind.impact, cue: 'shake');
          }
        });
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: ColoredBox(
          color: const Color(0xff29304d),
          child: Center(
            child: Transform.translate(
              offset: Offset(shakeOffset, 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    tilt ? Icons.vibration : Icons.swap_horiz_rounded,
                    size: 72,
                    color: const Color(0xff72dfef),
                  ),
                  Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    tilt
                        ? tx('센서 모드', 'センサー', 'Motion')
                        : lastSwipe > 0
                        ? tx('다음: 왼쪽', '次は左', 'Next: left')
                        : lastSwipe < 0
                        ? tx('다음: 오른쪽', '次は右', 'Next: right')
                        : tx('어느 쪽이든 시작', 'どちらからでも', 'Either direction'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
    footer: gestureHint(
      tilt
          ? tx(
              '기기를 단단히 잡으세요.',
              '端末をしっかり持って。',
              'Keep a firm grip on your phone.',
            )
          : tx(
              '같은 방향을 연속으로 튕기면 점수가 오르지 않아요.',
              '同じ方向を連続しても加点されません。',
              'Only alternating flicks count.',
            ),
    ),
  );

  Widget balanceArena() => arena(
    header: Column(
      children: [
        currentPlayer(),
        const SizedBox(height: 6),
        heading(
          '$seconds s',
          detail:
              '${(stable / 1000).toStringAsFixed(1)} s · ${tx('중앙 유지', '中央キープ', 'Centered')}',
        ),
      ],
    ),
    board: LayoutBuilder(
      builder: (_, box) => GestureDetector(
        key: const ValueKey('balance-drag-arena'),
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: tilt
            ? null
            : (d) {
                final previous = ball;
                refresh(() {
                  ball = (ball + d.delta.dx / max(1.0, box.maxWidth) * 2.5)
                      .clamp(-1.0, 1.0).toDouble();
                  drift *= .65;
                });
                if (previous.abs() >= .24 && ball.abs() < .24) {
                  feedback.emit(FeedbackKind.tick, cue: 'hit', gain: .6);
                }
              },
        child: BalanceTrack(ball: ball),
      ),
    ),
    footer: gestureHint(
      tilt
          ? tx('기기를 살짝 기울여 공을 조절하세요.', '端末を軽く傾けて調整。', 'Tilt the phone gently.')
          : tx(
              '공을 화면에서 직접 좌우로 밀어 가운데 초록 영역에 유지하세요.',
              '画面でボールを左右に動かし、緑の範囲に保ちます。',
              'Drag the ball left or right to keep it in the green zone.',
            ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final id = ctx.game.id;
    if (active && id == 17) return shakeArena();
    if (active && id == 20) return balanceArena();
    return layout([
      currentPlayer(),
      if (!active) ...[
        heading(ctx.game.name, detail: ctx.game.rules),
        if (scores.isNotEmpty)
          card(
            Column(
              children: [
                for (final p in players.where((p) => scores.containsKey(p.id)))
                  Text('${p.name}: ${scores[p.id]}'),
              ],
            ),
          ),
        if(id==11)Text('${tx('시행','試行','Trial')} ${reactionTrials.length+1}/$trialCount · ${tx('중앙값','中央値','Median')}: ${reactionTrials.isEmpty?'—':medianReaction(reactionTrials)} ms'),
        if(id==14)SwitchListTile(title:Text(tx('도형 모드','図形モード','Shape mode')),subtitle:Text(tx('색상 대신 도형으로 판정 (전체 참가자 공통)','色の代わりに図形で判定（全員共通）','Judge shapes instead of colors (all players)')),value:symbolMode,onChanged:!modesLocked?(v)=>refresh(()=>symbolMode=v):null),
        if ([17, 20].contains(id))
          SwitchListTile(
            title: Text(tx('센서 모드', 'センサー', 'Motion input')),
            value: tilt,
            onChanged: sensorAvailable ? (v) => refresh(() => tilt = v) : null,
          ),
        action(tx('시작', '開始', 'Start'), start),
      ] else ...[
        if (id != 16)
          heading(
            seconds > 0 ? '$seconds s' : '…',
            detail: '${tx('점수', 'スコア', 'Score')} $count',
          ),
        switch (id) {
          11 => SizedBox(
            height: 280,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ready ? Colors.green : Colors.red.shade900,
                foregroundColor: Colors.white,
              ),
              onPressed: () =>
                  finishReaction(ready ? watch.elapsedMilliseconds : 10000),
              child: Text(
                ready ? tx('지금!', '今！', 'NOW!') : tx('기다려', '待って', 'WAIT'),
                style: const TextStyle(
                  fontSize: 35,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          12 => SizedBox(
            height: 250,
            child: FilledButton(
              onPressed: () {
                tap();
                refresh(() => count++);
              },
              child: Text(
                '$count\nTAP',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          13 => SizedBox(
            height: 320,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: GameWidget(game: flame!),
            ),
          ),
          14 => Column(
            children: [
              Text(
                symbolMode?'${symbols[ink]}  ${symbolsNames[word]}':colorNames[word],
                style: TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  color: symbolMode?Colors.white:colorValues[ink],
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (int i = 0; i < 4; i++)
                    FilledButton(
                      onPressed: () {
                        if (i == ink) {
                          feedback.emit(FeedbackKind.correct);
                          refresh(() => count++);
                        } else {
                          feedback.emit(FeedbackKind.wrong);
                          refresh(() => count = max(0, count - 1));
                        }
                        refresh(newColor);
                      },
                      child: Text(symbolMode?'${symbols[i]} ${symbolsNames[i]}':colorNames[i]),
                    ),
                ],
              ),
            ],
          ),
          15 => Column(
            children: [
              Text(
                showMemory
                    ? tx('기억하세요', '覚えて', 'Memorize')
                    : tx('순서대로 탭', '順番にタップ', 'Repeat the order'),
              ),
              const SizedBox(height: 12),
              tiles(
                9,
                (i) => tile(
                  '●',
                  showMemory
                      ? null
                      : () {
                          if (sequence[sequenceIndex] != i) {
                            finishPlayer(count);
                            return;
                          }
                          feedback.emit(FeedbackKind.tap, cue: 'note$i');
                          refresh(() {
                            count++;
                            sequenceIndex++;
                          });
                          if (sequenceIndex == sequence.length) {
                            finishPlayer(count);
                          }
                        },
                  color: lit == i ? Colors.lightGreen : const Color(0xff30324d),
                ),
              ),
            ],
          ),
          16 => Column(
            children: [
              heading(
                '⏱️',
                detail: tx('뇌 속으로 세어 보세요', '頭の中で数えよう', 'Count in your head'),
              ),
              const SizedBox(height: 28),
              action(
                tx('정지', '停止', 'STOP'),
                () => finishPlayer((watch.elapsedMilliseconds - 5000).abs()),
              ),
            ],
          ),
          18 => tiles(
            9,
            (i) => tile(
              numbers[i] < expected ? '✓' : '${numbers[i]}',
              numbers[i] < expected
                  ? null
                  : () {
                      if (numbers[i] == expected) {
                        tap();
                        refresh(() => expected++);
                        if (expected == 10) {
                          finishPlayer(
                            min(120000,watch.elapsedMilliseconds + errors * 1000),
                          );
                        }
                      } else {
                        feedback.emit(FeedbackKind.wrong);
                        refresh(() => errors++);
                      }
                    },
            ),
          ),
          19 => tiles(
            9,
            (i) => tile(i == target ? '●' : '×', () {
              if (i == target) {
                tap();
                refresh(() {
                  count++;
                  target = rng.nextInt(9);
                });
              } else {
                feedback.emit(FeedbackKind.wrong);
                refresh(() => errors++);
              }
            }, color: i == target ? Colors.green : Colors.red.shade800),
          ),
          _ => const SizedBox.shrink(),
        },
      ],
    ]);
  }
}

class TargetFlame extends FlameGame {
  TargetFlame(this.random, this.onHit, {this.challenge = false});
  final bool challenge;
  final Random random;
  final VoidCallback onHit;
  @override
  Color backgroundColor() => const Color(0xff14162c);
  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(MovingTarget(random, onHit, challenge: challenge));
  }
}

class MovingTarget extends CircleComponent
    with TapCallbacks, HasGameReference<TargetFlame> {
  MovingTarget(this.random, this.hit, {this.challenge = false})
    : super(
        radius: challenge ? 19 : 25,
        anchor: Anchor.center,
        paint: Paint()..color = const Color(0xffD6FF54),
      );
  final Random random;
  final VoidCallback hit;
  final bool challenge;
  double time = 0;
  @override
  void update(double dt) {
    super.update(dt);
    time += dt * (challenge ? 1.5 : 1);
    final w = max(0.0, game.size.x - 60), h = max(0.0, game.size.y - 60);
    position = Vector2(
      30 + w * (.5 + .45 * sin(time * 2.9)),
      30 + h * (.5 + .42 * cos(time * 2.2)),
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    hit();
    time += .7 + random.nextDouble();
  }
}
