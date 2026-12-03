import 'dart:async';
import 'dart:math';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/services.dart';
import '../domain/game.dart';
import 'game_base.dart';
import '../ui/party_showpieces.dart';
import '../ui/gesture_boards.dart';
import '../domain/gesture_physics.dart';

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
  double angle = 0, water = 0;
  double capProgress = 0, diceProgress = 0;
  double? wheelDragBase;
  CapShot? shot;
  FlickInput? capAim, diceInput;
  bool capLanded = false;
  bool busy = false, started = false;
  int low = 1, high = 100, guess = 50, mission = 0, heartBeat = 0;
  final selected = <int>{}, chain = <int, int>{};
  final fingers = <int, Offset>{};
  Timer? drawTimer;
  Offset? chosenFinger;
  void scheduleFingerDraw() {
    drawTimer?.cancel();
    timers.removeWhere((t)=>!t.isActive);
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
      30 => (ctx.challenge ? 50 : 65) + rng.nextInt(31),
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
  void didChangeAppLifecycleState(AppLifecycleState state){
    super.didChangeAppLifecycleState(state);
    if(state!=AppLifecycleState.resumed&&wheel.isAnimating)wheel.stop();
  }
  @override
  void dispose() {
    ended = true;
    wheel.dispose();
    super.dispose();
  }

  void spin([FlickInput? input]) {
    if (busy || paused || ended) return;
    wheelDragBase = null;
    final pick = rng.nextInt(players.length);
    final segment = 2 * pi / players.length;
    final speed = input?.speed ?? 2;
    final direction = input?.rotationDirection ?? 1;
    final initial = angle;
    final destination = wheelDestination(
      initial,
      players.length,
      pick,
      direction,
      turns: (3 + speed.clamp(0.0, 5.0)).round(),
    );
    int prev = (angle / segment).floor();
    refresh(() => busy = true);
    feedback.emit(FeedbackKind.reveal, cue: 'spin');
    wheel.duration = Duration(
      milliseconds: wheelDuration(speed, reduced: reduced),
    );
    wheel.reset();
    void listen() {
      final value =
          initial +
          (destination - initial) * Curves.easeOutQuart.transform(wheel.value);
      final now = (value / segment).floor();
      if (now != prev) {
        feedback.emit(FeedbackKind.tick);
        prev = now;
      }
      refresh(() => angle = value);
    }

    wheel.addListener(listen);
    wheel.forward().whenCompleteOrCancel(() {
      wheel.removeListener(listen);
      if (!mounted || ended) return;
      if (!paused) {
        refresh(() => busy = false);
        fail(players[pick].id);
      }
    });
  }

  void flickCap(FlickInput input) {
    if (busy || paused || ended) return;
    final result = CapShot.from(input, challenge: ctx.challenge);
    if (result == null) {
      refresh(() => capAim = null);
      return;
    }
    refresh(() {
      capAim = null;
      busy = true;
      capLanded = false;
      shot = result;
      capProgress = 0;
    });
    feedback.emit(FeedbackKind.impact, cue: 'flick');
    wheel.duration = Duration(
      milliseconds: reduced ? 80 : (420 + 450 * result.power).round(),
    );
    wheel.reset();
    var nextBounce = 0;
    void listen() {
      final progress = wheel.value; // friction already lives in the sampled trajectory
      while (nextBounce < result.bounces.length && progress >= result.bounces[nextBounce]) {
        if (!paused && !ended) feedback.emit(FeedbackKind.impact, cue: 'land', gain: .65);
        nextBounce++;
      }
      refresh(() => capProgress = progress);
    }
    wheel.addListener(listen);
    wheel.forward().whenCompleteOrCancel(() {
      wheel.removeListener(listen);
      if (!mounted || ended) return;
      if (paused) return;
      refresh(() {
        capProgress = 1;
        capLanded = true;
        scores[current.id] = result.score;
      });
      feedback.emit(FeedbackKind.impact, cue: 'land');
      later(const Duration(milliseconds: 600), () {
        if (scores.length == players.length) {
          finish(GameResult.ranked(scores, lowerWins: true));
        } else {
          refresh(() {
            turn++;
            busy = false;
            shot = null;
            capLanded = false;
            capProgress = 0;
          });
        }
      });
    });
  }

  void rollDice([FlickInput? input]) {
    if (busy || paused || ended) return;
    refresh(() {
      busy = true;
      mission = 1 + rng.nextInt(14);
      diceProgress = 0;
      diceInput = input;
    });
    feedback.emit(FeedbackKind.impact, cue: 'dice');
    wheel.duration = Duration(
      milliseconds: reduced
          ? 80
          : (620 + (input?.speed ?? 1).clamp(0.0, 4.0) * 90).round(),
    );
    wheel.reset();
    void listen() => refresh(() => diceProgress = wheel.value);
    wheel.addListener(listen);
    wheel.forward().whenCompleteOrCancel(() {
      wheel.removeListener(listen);
      if (!mounted || ended) return;
      if (paused) return;
      refresh(() {
        busy = false;
        diceProgress = 1;
      });
      feedback.emit(FeedbackKind.reveal, cue: 'land');
    });
  }

  void commitPour(int amount) {
    if (busy || paused || ended) return;
    refresh(() => water += amount);
    if (water >= secret) {
      refresh(() => busy = true);
      feedback.emit(FeedbackKind.impact, cue: 'splash');
      later(const Duration(milliseconds: 520), fail);
    } else {
      feedback.emit(FeedbackKind.tick, cue: 'land', gain: .7);
      refresh(() => turn = (turn + 1) % players.length);
    }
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
        return arena(
          header: heading(
            tx('룰렛을 튕겨요', 'ルーレットを弾こう', 'Flick the wheel'),
            detail: tx(
              '휠을 원하는 방향으로 쓸어 돌리세요',
              '好きな方向へスワイプ',
              'Swipe the wheel in either direction',
            ),
          ),
          board: FlickSurface(
            key: const ValueKey('wheel-flick-arena'),
            enabled: !busy,
            onDrag: (input) {
              if (reduced) return;
              wheelDragBase ??= angle;
              refresh(
                () => angle =
                    wheelDragBase! +
                    input.rotationDirection * input.distance * 4,
              );
            },
            onCancel: () {
              wheelDragBase = null;
            },
            onFlick: spin,
            child: LayoutBuilder(
              builder: (_, constraints) {
                final diameter = min(
                  constraints.maxWidth,
                  constraints.maxHeight,
                );
                return Center(
                  child: SizedBox.square(
                    dimension: diameter,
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
                        if (!busy)
                          const Icon(
                            Icons.touch_app_rounded,
                            size: 28,
                            color: Colors.white70,
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          footer: Column(
            children: [
              gestureHint(
                tx(
                  '속도는 회전 연출에만 영향을 줘요. 추첨은 공평해요.',
                  '速さは演出のみ。抽選は公平です。',
                  'Speed affects animation only. The draw is fair.',
                ),
              ),
              TextButton(
                onPressed: busy ? null : () => spin(),
                child: Text(tx('간편하게 돌리기', '簡単に回す', 'Quick spin')),
              ),
            ],
          ),
        );
      case 22:
        return layout([
          currentPlayer(),
          BombStage(beat: heartBeat, active: started, reduced: reduced),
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
        return arena(
          header: heading(
            tx('손가락을 올리세요', '指を置こう', 'Place fingers'),
            detail: tx(
              '손가락을 유지한 채 추첨',
              '指を置いたまま抽選',
              'Keep fingers down for selection',
            ),
          ),
          board: Listener(
            onPointerDown: (e) {
              if (chosenFinger != null || paused || ended) return;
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
          footer: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (chosenFinger != null) ...[
                heading(
                  tx(
                    '선택된 손가락의 주인은?',
                    '選ばれた指の人は？',
                    'Who owns the chosen finger?',
                  ),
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
            ],
          ),
        );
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
        final position = shot?.positionAt(capProgress);
        final x = position?.x ?? CapShot.startX;
        final y = position?.y ?? CapShot.startY;
        return arena(
          header: Column(
            children: [
              currentPlayer(),
              const SizedBox(height: 6),
              heading(
                tx('병뚜껑을 튕겨요', 'キャップを弾こう', 'Flick the cap'),
                detail: capLanded
                    ? '${tx('오차', '誤差', 'Error')} ${shot!.score}'
                    : tx(
                        '아래 뚜껑에서 위로 쓸어 보내세요',
                        '下のキャップから上へスワイプ',
                        'Swipe up from the cap',
                      ),
              ),
            ],
          ),
          board: FlickSurface(
            key: const ValueKey('cap-flick-arena'),
            enabled: !busy,
            acceptStart: (p) =>
                (p.dx - CapShot.startX).abs() < .25 && p.dy > .65,
            onDrag: (input) => refresh(() => capAim = input),
            onCancel: () => refresh(() => capAim = null),
            onFlick: flickCap,
            child: CapTrack(
              x: x,
              y: y,
              progress: capProgress,
              aim: capAim,
              landed: capLanded,
              shot: shot,
              challenge: ctx.challenge,
            ),
          ),
          footer: gestureHint(
            tx(
              '방향·거리·속도가 경로를 결정해요. 강하면 목표를 지나칠 수 있어요.',
              '方向・距離・速度で進み方が変化。強すぎると通過します。',
              'Direction, distance and speed matter. Too strong can overshoot.',
            ),
          ),
        );
      case 28:
        final t = diceProgress;
        final offset = busy && !reduced
            ? Offset(
                (diceInput?.dx ?? .5).clamp(-1.0, 1.0) * 80 * sin(pi * t),
                (diceInput?.dy ?? -.65).clamp(-1.0, 1.0) * 100 * sin(pi * t),
              )
            : Offset.zero;
        return arena(
          header: Column(
            children: [
              currentPlayer(),
              const SizedBox(height: 6),
              heading(
                busy
                    ? tx('굴리는 중…', '振っています…', 'Rolling…')
                    : mission == 0
                    ? tx('주사위를 던져요', 'サイコロを投げよう', 'Flick the die')
                    : '$mission / 14',
                detail: !busy && mission > 0
                    ? missions[mission - 1]
                    : tx(
                        '주사위를 손가락으로 튕기세요',
                        '指でサイコロを弾く',
                        'Flick it with your finger',
                      ),
              ),
            ],
          ),
          board: FlickSurface(
            key: const ValueKey('dice-flick-arena'),
            enabled: !busy,
            onFlick: rollDice,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(26),
              child: ColoredBox(
                color: const Color(0xff303047),
                child: Center(
                  child: Transform.translate(
                    offset: offset,
                    child: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, .0018)
                        ..rotateX(busy && !reduced ? sin(t*pi)*pi*1.4 : 0)
                        ..rotateY(busy && !reduced ? sin(t*pi*2)*1.2 : 0)
                        ..rotateZ(busy && !reduced ? (diceInput?.direction ?? 1)*t*pi*5 : 0),
                      child: DiceFace(
                        value: busy ? (t * 40).floor() % 14 + 1 : mission,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          footer: Column(
            children: [
              if (!busy && mission > 0)
                action(
                  tx('완료 또는 건너뛰기', '完了またはパス', 'Done or pass'),
                  () => finish(GameResult(note: missions[mission - 1])),
                ),
              TextButton(
                onPressed: busy ? null : () => rollDice(),
                child: Text(tx('간편하게 굴리기', '簡単に振る', 'Quick roll')),
              ),
            ],
          ),
        );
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
        return arena(
          header: Column(
            children: [
              currentPlayer(),
              const SizedBox(height: 6),
              heading(
                '${water.round()} ml',
                detail: tx(
                  '컵을 누르고 유지해 물을 추가하세요',
                  'カップを長押しして水を追加',
                  'Press and hold the cup to pour',
                ),
              ),
            ],
          ),
          board: PourCup(
            key: const ValueKey('pour-cup-arena'),
            water: water,
            sunk: busy,
            enabled: !busy,
            reduced: reduced,
            onPour: () => feedback.emit(FeedbackKind.tick, cue: 'pour'),
            onCommit: commitPour,
          ),
          footer: gestureHint(
            tx(
              '누르는 동안 계속 물이 들어가요. 손을 떼면 차례가 끝나요.',
              '押している間は注ぎ続けます。指を離すと交代。',
              'Keep holding to pour; release to end your turn.',
            ),
          ),
        );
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
    c.drawCircle(center.translate(0, 5), r+4, Paint()..color=Colors.black54);
    c.drawCircle(center, r+3, Paint()..color=const Color(0xffdce3f6));
    for (int i = 0; i < players.length; i++) {
      final a = angle + i * arc;
      c.drawArc(
        Rect.fromCircle(center: center, radius: r),
        a,
        arc,
        true,
        Paint()..shader = RadialGradient(
          colors: [Color.lerp(Color(players[i].color), Colors.white, .35)!, Color(players[i].color), Color.lerp(Color(players[i].color), Colors.black, .18)!],
          stops: const [0, .67, 1],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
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
    for (var i=0;i<players.length*4;i++) {
      final a=angle+i*2*pi/(players.length*4);
      final p=center+Offset(cos(a),sin(a))*(r-4);
      c.drawCircle(p,2.4,Paint()..color=Colors.black45);
      c.drawCircle(p.translate(-.7,-.8),1.5,Paint()..color=Colors.white70);
    }
    c.drawCircle(center, 15, Paint()..color = const Color(0xff1c2034));
    c.drawCircle(center, 10, Paint()..shader=const RadialGradient(colors:[Colors.white,Color(0xff9ea5c7)]).createShader(Rect.fromCircle(center:center,radius:10)));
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
