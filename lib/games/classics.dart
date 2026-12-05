// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/services.dart';
import '../domain/game.dart';
import '../domain/rhythm.dart';
import 'game_base.dart';

class ClassicGame extends StatefulWidget {
  const ClassicGame(this.context, {super.key});
  final GameContext context;
  @override
  State<ClassicGame> createState() => _ClassicGameState();
}

class _ClassicGameState extends GameState<ClassicGame> {
  @override
  GameContext get ctx => widget.context;
  int number = 1, taps = 0, beat = 0, step = 0, direction = 1;
  bool started = false, reveal = false, awaiting = false;
  final stack = <int>[];
  final pressed = <int>{};
  int? lastTapId;
  Stopwatch? tapClock;
  String prompt = '';
  List<int> targets = [];
  @override
  void initState() {
    super.initState();
    initialPrompt();
    if (ctx.game.id == 3) {
      clock(30, () => finish(GameResult(
        winners: pressed,
        losers: players.where((p) => !pressed.contains(p.id)).map((p) => p.id),
      )));
    }
  }

  void initialPrompt() {
    const initial = [
      'ㄱㄴ',
      'ㅅㅁ',
      'ㄷㅂ',
      'ㅈㄱ',
      'ㅂㅅ',
      'ㅇㅈ',
      'ㅊㅅ',
      'ㅁㄹ',
      'ㅎㄱ',
      'ㄱㅅ',
    ];
    const kana = ['あ', 'か', 'さ', 'た', 'な', 'は', 'ま', 'や', 'ら', 'わ'];
    const letters = ['B', 'C', 'D', 'F', 'G', 'M', 'P', 'S', 'T', 'W'];
    prompt = tx(
      initial[rng.nextInt(initial.length)],
      kana[rng.nextInt(kana.length)],
      letters[rng.nextInt(letters.length)],
    );
    final order=List.generate(players.length,(i)=>i)..shuffle(rng);
    targets = order.take(2).toList();
  }

  final rhythm=RhythmClock();
  int bpm=60;
  bool strictRhythm=false,rhythmConfigured=false;
  final hitSlots=<int>{};
  int rhythmErrors=0;
  BeatGrid get grid=>BeatGrid(bpm);
  @override void clearTimers(){rhythm.stop();super.clearTimers();}
  Widget rhythmOptions()=>Column(children:[
    Text('$bpm BPM'),
    Slider(min:50,max:160,divisions:22,value:bpm.toDouble(),onChanged:rhythmConfigured?null:(v)=>refresh(()=>bpm=v.round())),
    if(ctx.game.id==7)SwitchListTile(title:Text(tx('정밀 박자 판정','拍の精密判定','Precise rhythm scoring')),subtitle:Text(tx('준비 1박자 뒤 첫 칸부터 반 박자마다 한 번씩 터치','準備1拍の後、最初から半拍ごとに1回タップ','One count-in beat, then tap the first slots at half-beat intervals')),value:strictRhythm,onChanged:rhythmConfigured?null:(v)=>refresh(()=>strictRhythm=v)),
  ]);
  void strawberryTap(){
    if(!rhythm.running||!started)return;
    tap();refresh((){
      taps++;
      if(strictRhythm){
        final time=rhythm.elapsedMicros-grid.at(1);
        if(time < -100000){rhythmErrors++;return;}
        final slot=grid.nearest(time);
        if(slot<0||slot>=number||!grid.matches(time,slot)||!hitSlots.add(slot))rhythmErrors++;
      }
    });
  }
  void beatStart() {
    if (started) return;
    refresh(() {started=true;rhythmConfigured=true;beat=0;hitSlots.clear();rhythmErrors=0;});
    final precise=ctx.game.id==7&&strictRhythm;
    rhythm.start(grid,(index){refresh(()=>beat=precise?index-1:index+1);feedback.emit(FeedbackKind.tick,cue:index==0?'clap':'tick');},beats:precise?5:4,divisions:precise?2:1,onDone:() {
      if (ctx.game.id == 7) {
        if (taps == number && (!strictRhythm || (hitSlots.length==number&&rhythmErrors==0))) {
          feedback.emit(FeedbackKind.correct);
          refresh(() {
            taps = 0;
            started = false;
            turn = (turn + 1) % players.length;
            if (number == 8) direction = -1;
            if (number == 1) direction = 1;
            number += direction;
          });
        } else {
          fail();
        }
      } else {
        refresh(() {
          awaiting = true;
          started = false;
        });
      }
    });
  }

  void correct({String? cue}) {
    feedback.emit(FeedbackKind.correct, cue: cue);
    refresh(() {
      turn = (turn + 1) % players.length;
      number++;
      awaiting = false;
      beat = 0;
      initialPrompt();
    });
    if ([5, 6, 8, 9, 10].contains(ctx.game.id) && number > 12) {
      finish(GameResult(winners: players.map((p) => p.id)));
    }
  }

  Widget ruleMode() {
    return [1, 3, 4, 7].contains(ctx.game.id)
        ? Text(
            tx('디지털 규칙', 'デジタルルール', 'Digital rules'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white54),
          )
        : const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    switch (ctx.game.id) {
      case 1:
        final expected = clapCount(number);
        return layout([
          currentPlayer(),
          heading(
            '$number',
            detail: tx(
              '올바른 박수 횟수 선택',
              '拍手の回数を選ぶ',
              'Choose the correct number of claps',
            ),
          ),
          ruleMode(),
          if (!started)
            action(tx('시작', '開始', 'Start'), () {
              refresh(() => started = true);
              clock(5, fail);
            })
          else ...[
            LinearProgressIndicator(value: seconds / (ctx.challenge ? 3 : 5)),
            for (final c in [0, 1, 2, 3])
              action(
                c == 0 ? tx('숫자 말하기', '数字を言う', 'Say number') : '👏 × $c',
                () {
                  clearTimers();
                  if (c != expected) {
                    fail();
                    return;
                  }
                  if (number >= 99) {
                    finish(GameResult(winners: players.map((p) => p.id)));
                    return;
                  }
                  correct(cue: c > 0 ? 'clap' : null);
                  clock(5, fail);
                },
              ),
          ],
        ]);
      case 2:
        return layout([
          currentPlayer(),
          heading(
            '${number - 1} / 31',
            detail: tx('31을 피하세요!', '31を避けよう！', 'Avoid 31!'),
          ),
          LinearProgressIndicator(value: (number - 1) / 31),
          for (final n in [1, 2, 3])
            action(
              List.generate(n, (i) => '${number + i}').join(' · '),
              number + n - 1 > 31
                  ? null
                  : () {
                      if (number + n - 1 == 31) {
                        fail();
                        return;
                      }
                      tap();
                      refresh(() {
                        number += n;
                        turn = (turn + 1) % players.length;
                      });
                    },
            ),
        ]);
      case 3:
        return layout([
          heading(
            '${pressed.length} / ${players.length}',
            detail: tx(
              '눈치를 보며 한 번만!',
              'タイミングを見て1回！',
              'Watch the timing, tap once!',
            ),
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              for (final p in players)
                SizedBox(
                  width: 130,
                  height: 70,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Color(p.color),
                      foregroundColor: Colors.black,
                    ),
                    onPressed: pressed.contains(p.id)
                        ? null
                        : () {
                            if (ended || paused || pressed.contains(p.id)) return;
                            final old = tapClock?.elapsedMilliseconds ?? 1000;
                            if (lastTapId != null && old <= 180) {
                              finish(
                                GameResult(
                                  losers: [lastTapId!, p.id],
                                  winners: players
                                      .where(
                                        (e) =>
                                            e.id != lastTapId && e.id != p.id,
                                      )
                                      .map((e) => e.id),
                                ),
                              );
                              return;
                            }
                            tapClock = Stopwatch()..start();
                            lastTapId = p.id;
                            tap();
                            refresh(() => pressed.add(p.id));
                            if (pressed.length == players.length - 1) {
                              later(const Duration(milliseconds: 181), () {
                                final remaining = players.where(
                                  (p) => !pressed.contains(p.id),
                                );
                                if (remaining.isNotEmpty) {
                                  fail(remaining.first.id);
                                }
                              });
                            }
                            if (pressed.length == players.length) fail(p.id);
                          },
                    child: Text(p.name),
                  ),
                ),
            ],
          ),
          Text(
            tx(
              '동시 입력 허용 범위: 180ms',
              '同時判定: 180ms',
              'Simultaneous window: 180 ms',
            ),
            textAlign: TextAlign.center,
          ),
        ]);
      case 4:
        return layout([
          heading(
            '${stack.length} / ${players.length * 2}',
            detail: reveal
                ? tx('선택된 층', '選ばれた階', 'Selected floor')
                : tx('손을 쌓으세요', '手を積んでください', 'Stack your hands'),
          ),
          card(
            Column(
              children: [
                for (final id in stack.reversed)
                  Container(
                    height: 28,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    decoration: BoxDecoration(
                      color: Color(players.firstWhere((p) => p.id == id).color),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      players.firstWhere((p) => p.id == id).name,
                      style: const TextStyle(color: Colors.black),
                    ),
                  ),
              ],
            ),
          ),
          if (stack.length < players.length * 2) ...[
            currentPlayer(),
            action('✋ ${tx('손 올리기', '手を重ねる', 'Stack hand')}', () {
              tap();
              refresh(() {
                stack.add(current.id);
                turn = (turn + 1) % players.length;
              });
            }),
          ] else
            action(tx('층 뽑기', '階を引く', 'Draw floor'), reveal?null:() {
              final index = rng.nextInt(stack.length);
              refresh(() {
                reveal = true;
                number = index + 1;
              });
              feedback.emit(FeedbackKind.reveal);
              later(
                const Duration(milliseconds: 900),
                () => fail(stack[index]),
              );
            }),
          if (reveal) heading('$number F'),
        ]);
      case 7:
        return layout([
          currentPlayer(),
          heading(
            '🍓 × $number',
            detail: tx(
              '네 박자 동안 정확한 횟수',
              '4拍の間に正確な回数',
              'Exact taps within four beats',
            ),
          ),
          if (started) ...[
            heading(strictRhythm?(beat<=0?tx('준비','準備','Ready'):'$beat / 8'):'$beat / 4'),
            if(strictRhythm)Wrap(alignment:WrapAlignment.center,spacing:5,children:[for(var i=0;i<8;i++) CircleAvatar(radius:13,backgroundColor:hitSlots.contains(i)?Colors.green:beat==i+1?Colors.amber:Colors.white12,child:Text('${i+1}',style:const TextStyle(color:Colors.white,fontSize:10)))]),
            if(strictRhythm)Text('${hitSlots.length} / $number · ${tx('실수','ミス','Misses')} $rhythmErrors'),
            action('🍓  $taps', strictRhythm&&beat<=0?null:strawberryTap),
          ] else ...[
            rhythmOptions(),
            action(tx('박자 시작', 'リズム開始', 'Start beat'), beatStart),
          ],
        ]);
      case 9:
        return layout([
          currentPlayer(),
          heading(
            prompt,
            detail: tx('이 초성의 단어를 말해요', 'この頭文字の単語を言おう', 'Say a matching word'),
          ),
          if (!started && !awaiting)
            action(tx('5초 시작', '5秒開始', 'Start 5 seconds'), () {
              refresh(() => started = true);
              clock(5, () {
                refresh(() {
                  started = false;
                  awaiting = true;
                });
              });
            }),
          if (started) heading('$seconds'),
          if (started || awaiting) ...[
            action(tx('성공', '成功', 'Correct'), () {
              clearTimers();
              refresh(() => started = false);
              correct();
            }),
            action(tx('실패', '失敗', 'Miss'), fail, color: Colors.redAccent),
          ],
        ]);
      default:
        final target = targets.first;
        final left = (target + players.length - 1) % players.length;
        final right = (target + 1) % players.length;
        final instruction = switch (ctx.game.id) {
          5 =>
            '🐰 ${players[target].name}\n🥕 ${players[left].name} · ${players[right].name}',
          6 => '🌿 ${players[targets[0]].name} → ${players[targets[1]].name}',
          8 => '${players[target].name} × ${number % 4 + 1}',
          _ => '0 → 0 → 7 → ⚡\n${players[target].name}',
        };
        return layout([
          heading(
            instruction,
            detail: tx(
              '박자에 맞춰 함께 진행',
              'リズムに合わせて進めよう',
              'Play together on the beat',
            ),
          ),
          if (started) heading('$beat / 4'),
          if (!started && !awaiting) ...[
            rhythmOptions(),
            action(tx('박자 시작', 'リズム開始', 'Start rhythm'), beatStart),
          ],
          if (awaiting) ...[
            action(
              tx('모두 성공 · 다음', '全員成功・次へ', 'Everyone correct · next'),
              correct,
            ),
            Text(tx('실수한 참가자 선택', 'ミスした人を選ぶ', 'Choose who missed')),
            selectPlayers((p) => fail(p.id)),
          ],
        ]);
    }
  }
}
