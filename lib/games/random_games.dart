import 'dart:async';
import 'dart:math';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/services.dart';
import '../domain/game.dart';
import 'game_base.dart';
import '../ui/party_art.dart';
import '../ui/party_effects.dart';

class RandomGame extends StatefulWidget {
  const RandomGame(this.context, {super.key});
  final GameContext context;
  @override
  State<RandomGame> createState() => _RandomGameState();
}

class _RandomGameState extends GameState<RandomGame>
    with SingleTickerProviderStateMixin {
  @override
  GameContext get ctx => widget.context;
  late final AnimationController wheel;
  late int secret, floor;
  double angle = 0, water = 0, cap = .1;
  bool busy = false, started = false;
  int low = 1,
      high = 100,
      guess = 50,
      mission = 0,
      rollNumber = 0,
      heartBeat = 0;
  final selected = <int>{}, chain = <int, int>{};
  final fingers = <int, Offset>{};
  Timer? drawTimer;
  Offset? chosenFinger;
  void scheduleFingerDraw() {
    drawTimer?.cancel();
    if (fingers.length < 2 || chosenFinger != null) return;
    drawTimer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted || ended || paused || fingers.length < 2) return;
      refresh(
        () => chosenFinger = fingers.values.elementAt(
          rng.nextInt(fingers.length),
        ),
      );
      feedback.emit(FeedbackKind.reveal);
    });
    timers.add(drawTimer!);
  }

  final ladder = <List<int>>[];
  final paths = <int, int>{};
  final scores = <int, num>{};
  List<String> get missions => [
    tx('칭찬하기', '褒める', 'Give a compliment'),
    tx('동물 흉내', '動物のまね', 'Imitate an animal'),
    tx('웃긴 표정', '面白い顔', 'Make a funny face'),
    tx('좋아하는 음식 소개', '好きな食べ物', 'Share a favorite food'),
    tx('짧은 이야기', '短い話', 'Tell a short story'),
    tx('손으로 하트', 'ハートのポーズ', 'Make a heart'),
    tx('좋아하는 여행지', '好きな旅行先', 'Share a favorite place'),
    tx('박수 3번', '拍手3回', 'Clap three times'),
    tx('함께 포즈', '一緒にポーズ', 'Strike a pose'),
    tx('좋아하는 색', '好きな色', 'Name a favorite color'),
    tx('재미있는 단어', '面白い言葉', 'Say a funny word'),
    tx('오늘의 좋은 일', '今日の良いこと', 'Share something good today'),
    tx('가상의 별명', 'ニックネーム', 'Invent a nickname'),
    tx('패스', 'パス', 'Pass'),
  ];
  @override
  void initState() {
    super.initState();
    secret = switch (ctx.game.id) {
      23 => rng.nextInt(16),
      26 => 1 + rng.nextInt(100),
      30 => 65 + rng.nextInt(31),
      _ => rng.nextInt(players.length),
    };
    floor = rng.nextInt(players.length);
    wheel = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    for (int row = 0; row < 7; row++) {
      final bars = <int>[];
      for (int i = 0; i < players.length - 1; i++) {
        if (rng.nextBool()) {
          bars.add(i);
          i++;
        }
      }
      ladder.add(bars);
    }
    for (int start = 0; start < players.length; start++) {
      int x = start;
      for (final bars in ladder) {
        if (bars.contains(x)) {
          x++;
        } else if (bars.contains(x - 1)) {
          x--;
        }
      }
      paths[start] = x;
    }
  }

  @override
  void dispose() {
    wheel.dispose();
    super.dispose();
  }

  void spin() {
    if (busy) return;
    final pick = rng.nextInt(players.length);
    final size = 2 * pi / players.length;
    final destination =
        angle +
        6 * 2 * pi +
        (((-pi / 2 - (pick + .5) * size - angle) % (2 * pi)) + 2 * pi) %
            (2 * pi);
    final initial = angle;
    int prev = -1;
    refresh(() => busy = true);
    wheel.duration = Duration(milliseconds: reduced ? 100 : 2600);
    wheel.reset();
    void listen() {
      final value =
          initial +
          (destination - initial) * Curves.easeOutQuart.transform(wheel.value);
      final now = (value / size).floor();
      if (now != prev) {
        feedback.emit(FeedbackKind.tick);
        prev = now;
      }
      refresh(() => angle = value);
    }

    wheel.addListener(listen);
    wheel.forward().whenCompleteOrCancel(() {
      wheel.removeListener(listen);
      if (mounted && !ended && !paused) {
        refresh(() => busy = false);
        fail(players[pick].id);
      }
    });
  }

  void hotPotato() {
    if (started) return;
    refresh(() => started = true);
    final duration = Duration(milliseconds: 9000 + rng.nextInt(15000));
    later(duration, () => fail());
    timers.add(
      Timer.periodic(const Duration(milliseconds: 800), (t) {
        if (!mounted || ended) {
          t.cancel();
          return;
        }
        if (!paused) {
          feedback.emit(FeedbackKind.heartbeat);
          refresh(() => heartBeat++);
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final id = ctx.game.id;
    switch (id) {
      case 21:
        return layout([
          heading(tx('누구일까?', '誰かな？', 'Who will it be?')),
          AspectRatio(
            aspectRatio: 1,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  painter: WheelPainter(players, angle),
                  size: Size.infinite,
                ),
                const Align(
                  alignment: Alignment.topCenter,
                  child: Icon(
                    Icons.arrow_drop_down,
                    size: 54,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          action(tx('룰렛 돌리기', '回す', 'Spin'), busy ? null : spin),
        ]);
      case 22:
        return layout([
          currentPlayer(),
          PartyEntrance(
            token: heartBeat,
            enabled: !reduced,
            child: const PartyArt(id: 22, height: 180),
          ),
          heading(
            tx('폭탄 돌리기', '爆弾回し', 'Hot potato'),
            detail: started
                ? tx('폰을 안전하게 전달하세요', '安全にスマホを渡そう', 'Pass the phone safely')
                : tx('남은 시간은 비밀', '残り時間は秘密', 'The timer is hidden'),
          ),
          if (!started)
            action(tx('시작', '開始', 'Start'), hotPotato)
          else ...[
            const Center(
              child: Icon(Icons.favorite, color: Colors.redAccent, size: 32),
            ),
            action(tx('다음 사람에게 전달', '次の人へ', 'Pass'), next),
          ],
        ]);
      case 23:
        return layout([
          currentPlayer(),
          heading('${selected.length} / 16'),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            children: List.generate(
              16,
              (i) => FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xff30324d),
                ),
                onPressed: selected.contains(i)
                    ? null
                    : () {
                        tap();
                        if (i == secret) {
                          fail();
                          return;
                        }
                        refresh(() => selected.add(i));
                        next();
                      },
                child: Text(selected.contains(i) ? '✓' : '${i + 1}'),
              ),
            ),
          ),
        ]);
      case 24:
        return layout([
          heading(
            tx('손가락을 올리세요', '指を置こう', 'Place fingers'),
            detail: tx(
              '손가락을 유지한 채 추첨',
              '指を置いたまま抽選',
              'Keep fingers down for selection',
            ),
          ),
          Listener(
            onPointerDown: (e) {
              if (chosenFinger != null) return;
              refresh(() => fingers[e.pointer] = e.localPosition);
              tap();
              scheduleFingerDraw();
            },
            onPointerMove: (e) {
              if (chosenFinger == null && fingers.containsKey(e.pointer)) {
                refresh(() => fingers[e.pointer] = e.localPosition);
              }
            },
            onPointerUp: (e) {
              refresh(() => fingers.remove(e.pointer));
              scheduleFingerDraw();
            },
            onPointerCancel: (e) {
              refresh(() => fingers.remove(e.pointer));
              scheduleFingerDraw();
            },
            child: Container(
              height: 290,
              decoration: BoxDecoration(
                color: const Color(0xff22243c),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Stack(
                children: [
                  for (final item in fingers.entries)
                    if (chosenFinger == null)
                      Positioned(
                        left: item.value.dx - 32,
                        top: item.value.dy - 32,
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xffD6FF54).withValues(alpha: .65),
                          ),
                        ),
                      ),
                  if (chosenFinger != null)
                    Positioned(
                      left: chosenFinger!.dx - 40,
                      top: chosenFinger!.dy - 40,
                      child: const CircleAvatar(
                        radius: 40,
                        backgroundColor: Color(0xffD6FF54),
                        foregroundColor: Colors.black,
                        child: Icon(Icons.check, size: 42),
                      ),
                    )
                  else
                    Center(
                      child: IgnorePointer(
                        child: Text(
                          '${fingers.length}',
                          style: const TextStyle(
                            fontSize: 44,
                            color: Colors.white54,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (chosenFinger != null) ...[
            heading(
              tx('선택된 손가락의 주인은?', '選ばれた指の人は？', 'Who owns the chosen finger?'),
            ),
            selectPlayers((p) => fail(p.id)),
          ] else
            action(
              tx('참가자 중 무작위 추첨', '参加者から抽選', 'Draw from participants'),
              () => fail(players[rng.nextInt(players.length)].id),
            ),
          Text(
            tx(
              '손가락 대신 이름으로 추첨할 수 있어요.',
              '名前でも抽選できます。',
              'Names provide a reliable fallback.',
            ),
            textAlign: TextAlign.center,
          ),
        ]);
      case 25:
        return layout([
          heading(tx('사다리 타기', 'あみだくじ', 'Ladder Draw')),
          SizedBox(
            height: 320,
            child: CustomPaint(
              painter: LadderPainter(players, ladder, floor, busy),
              size: Size.infinite,
            ),
          ),
          action(
            tx('결과 확인', '結果を見る', 'Reveal'),
            busy
                ? null
                : () {
                    refresh(() => busy = true);
                    feedback.emit(FeedbackKind.reveal);
                    later(
                      const Duration(seconds: 1),
                      () => fail(
                        players[paths.keys.firstWhere((i) => paths[i] == floor)]
                            .id,
                      ),
                    );
                  },
          ),
        ]);
      case 26:
        return layout([
          currentPlayer(),
          heading(
            '$low – $high',
            detail: tx('숫자를 추측하세요', '数字を予想しよう', 'Guess the hidden number'),
          ),
          heading('$guess'),
          Slider(
            min: low.toDouble(),
            max: high.toDouble(),
            value: guess.clamp(low, high).toDouble(),
            divisions: max(1, high - low),
            onChanged: low == high
                ? null
                : (v) => refresh(() => guess = v.round()),
          ),
          action(tx('선택', '選ぶ', 'Guess'), () {
            if (guess == secret) {
              finish(GameResult(winners: [current.id]));
              return;
            }
            feedback.emit(FeedbackKind.tick);
            refresh(() {
              if (guess < secret) {
                low = guess + 1;
              } else {
                high = guess - 1;
              }
              guess = (low + high) ~/ 2;
              turn = (turn + 1) % players.length;
            });
          }),
        ]);
      case 27:
        return layout([
          currentPlayer(),
          heading(
            tx('목표를 향해 밀기', '目標へフリック', 'Flick toward the target'),
            detail: tx(
              '손가락을 위로 밀어 강도를 조절',
              '上へスワイプして強さ調整',
              'Swipe upward to control strength',
            ),
          ),
          GestureDetector(
            onVerticalDragEnd: (d) {
              if (busy) return;
              final speed = -(d.primaryVelocity ?? 0);
              final distance = (speed / 1800).clamp(0.0, 1.3);
              final end = (.1 + distance).clamp(0.0, 1.0);
              refresh(() {
                busy = true;
                cap = end;
              });
              feedback.emit(FeedbackKind.impact);
              later(const Duration(milliseconds: 700), () {
                scores[current.id] = ((cap - .82).abs() * 1000).round();
                if (scores.length == players.length) {
                  finish(GameResult.ranked(scores, lowerWins: true));
                } else {
                  refresh(() {
                    turn++;
                    cap = .1;
                    busy = false;
                  });
                }
              });
            },
            child: card(
              SizedBox(
                height: 320,
                child: Stack(
                  children: [
                    Align(
                      alignment: const Alignment(0, -.64),
                      child: Container(
                        width: 200,
                        height: 8,
                        color: Colors.lightGreenAccent,
                      ),
                    ),
                    AnimatedAlign(
                      duration: Duration(milliseconds: reduced ? 0 : 600),
                      curve: Curves.easeOut,
                      alignment: Alignment(0, 1 - cap * 2),
                      child: const CircleAvatar(
                        radius: 24,
                        backgroundColor: Colors.amber,
                        child: Icon(Icons.adjust, color: Colors.black),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ]);
      case 28:
        return layout([
          currentPlayer(),
          TweenAnimationBuilder<double>(
            key: ValueKey(rollNumber),
            tween: Tween(begin: 0, end: 1),
            duration: Duration(
              milliseconds: reduced || rollNumber == 0 ? 0 : 500,
            ),
            curve: Curves.easeOutCubic,
            child: const PartyArt(id: 28, height: 172, width: 172),
            builder: (_, v, child) => Center(
              child: Transform.rotate(
                angle: busy ? sin(v * pi * 4) * (1 - v) * .65 : 0,
                child: child,
              ),
            ),
          ),
          heading(
            busy
                ? tx('굴리는 중…', '振っています…', 'Rolling…')
                : mission == 0
                ? tx('14면 미션 주사위', '14面ミッション', '14-sided mission die')
                : '$mission / 14',
            detail: !busy && mission > 0 ? missions[mission - 1] : null,
          ),
          action(
            tx('주사위 굴리기', '振る', 'Roll'),
            busy
                ? null
                : () {
                    refresh(() {
                      busy = true;
                      mission = 1 + rng.nextInt(14);
                      rollNumber++;
                    });
                    feedback.emit(FeedbackKind.tick);
                    later(Duration(milliseconds: reduced ? 0 : 500), () {
                      refresh(() => busy = false);
                      feedback.emit(FeedbackKind.reveal);
                    });
                  },
          ),
          if (mission > 0 && !busy)
            action(
              tx('완료 또는 건너뛰기', '完了またはパス', 'Done or pass'),
              () => finish(GameResult(note: missions[mission - 1])),
            ),
        ]);
      case 29:
        return layout([
          heading(
            tx('지목 체인', '指名チェーン', 'Pointer Chain'),
            detail: '${chain.length} / ${players.length}',
          ),
          if (chain.length < players.length) ...[
            currentPlayer(),
            selectPlayers((p) {
              refresh(() => chain[current.id] = p.id);
              next();
            }, candidates: players.where((p) => p.id != current.id)),
          ] else
            action(tx('체인 따라가기', 'チェーンをたどる', 'Follow chain'), () {
              int id = players[rng.nextInt(players.length)].id;
              final steps = 4 + rng.nextInt(12);
              for (int i = 0; i < steps; i++) {
                id = chain[id]!;
              }
              feedback.emit(FeedbackKind.reveal);
              fail(id);
            }),
        ]);
      case 30:
        return layout([
          currentPlayer(),
          heading(
            '${water.round()} ml',
            detail: tx('가상의 물을 더하세요', '仮想の水を足そう', 'Add virtual water'),
          ),
          card(
            SizedBox(
              height: 230,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Container(
                    height: 210,
                    width: 170,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white54, width: 3),
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(30),
                        bottomRight: Radius.circular(30),
                      ),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    height: water.clamp(0, 100) * 2,
                    width: 158,
                    decoration: BoxDecoration(
                      color: Colors.blueAccent.withValues(alpha: .7),
                      borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(25),
                        bottomRight: Radius.circular(25),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          for (final amount in [3, 7, 12])
            action('+$amount ml', () {
              refresh(() => water += amount);
              if (water >= secret) {
                feedback.emit(FeedbackKind.impact);
                fail();
              } else {
                next();
              }
            }),
        ]);
      default:
        return const SizedBox.shrink();
    }
  }
}

class WheelPainter extends CustomPainter {
  WheelPainter(this.players, this.angle);
  final List<Player> players;
  final double angle;
  @override
  void paint(Canvas c, Size s) {
    final center = Offset(s.width / 2, s.height / 2),
        r = min(s.width, s.height) * .46,
        arc = 2 * pi / players.length;
    for (int i = 0; i < players.length; i++) {
      final a = angle + i * arc;
      c.drawArc(
        Rect.fromCircle(center: center, radius: r),
        a,
        arc,
        true,
        Paint()..color = Color(players[i].color),
      );
      final p = TextPainter(
        text: TextSpan(
          text: players[i].name,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: r * .8);
      final x = center + Offset(cos(a + arc / 2), sin(a + arc / 2)) * r * .65;
      p.paint(c, x - Offset(p.width / 2, p.height / 2));
    }
    c.drawCircle(center, 13, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(WheelPainter old) =>
      old.angle != angle || old.players != players;
}

class LadderPainter extends CustomPainter {
  LadderPainter(this.players, this.bars, this.floor, this.reveal);
  final List<Player> players;
  final List<List<int>> bars;
  final int floor;
  final bool reveal;
  @override
  void paint(Canvas c, Size s) {
    final dx = (s.width - 32) / (players.length - 1);
    final p = Paint()
      ..color = Colors.white54
      ..strokeWidth = 3;
    for (int i = 0; i < players.length; i++) {
      final x = 16 + i * dx;
      c.drawLine(Offset(x, 20), Offset(x, s.height - 20), p);
      c.drawCircle(Offset(x, 14), 9, Paint()..color = Color(players[i].color));
      c.drawCircle(
        Offset(x, s.height - 12),
        9,
        Paint()
          ..color = reveal && i == floor ? Colors.redAccent : Colors.white38,
      );
    }
    for (int row = 0; row < bars.length; row++) {
      final y = 36 + (row + 1) * (s.height - 70) / (bars.length + 1);
      for (final i in bars[row]) {
        c.drawLine(Offset(16 + i * dx, y), Offset(16 + (i + 1) * dx, y), p);
      }
    }
  }

  @override
  bool shouldRepaint(LadderPainter old) => old.reveal != reveal;
}
