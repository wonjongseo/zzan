import 'dart:math';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/services.dart';
import '../domain/game.dart';
import 'game_base.dart';

class ConversationGame extends StatefulWidget {
  const ConversationGame(this.context, {super.key});
  final GameContext context;
  @override
  State<ConversationGame> createState() => _ConversationGameState();
}

class _ConversationGameState extends GameState<ConversationGame> {
  @override
  GameContext get ctx => widget.context;
  int stage = 0, index = 0, round = 0, score = 0;
  final teamScores = [0, 0];
  bool visible = false, active = false;
  final values = <int, int>{}, selections = <int, int>{}, applies = <int>{};
  final used = <String>{};
  final input = TextEditingController();
  final chain = <Object>[];
  final strokes = <List<Offset>>[];
  bool strokeAccepted=false;
  String last = '';
  List<String> get conditions => [
    tx('오늘 커피를 마셨다', '今日コーヒーを飲んだ', 'Had coffee today'),
    tx('여행을 좋아한다', '旅行が好き', 'Likes traveling'),
    tx('반려동물을 좋아한다', '動物が好き', 'Likes pets'),
    tx('매운 음식을 좋아한다', '辛い物が好き', 'Likes spicy food'),
    tx('아침형 인간이다', '朝型だ', 'An early bird'),
    tx('오늘 음악을 들었다', '今日音楽を聴いた', 'Listened to music today'),
    tx('산책을 좋아한다', '散歩が好き', 'Likes walks'),
    tx('요리하는 것을 좋아한다', '料理が好き', 'Likes cooking'),
    tx("오늘 물을 마셨다", "今日水を飲んだ", "Drank water today"),
    tx("사진 찍기를 좋아한다", "写真が好き", "Likes taking photos"),
    tx("바다를 좋아한다", "海が好き", "Likes the sea"),
    tx("퍼즐을 좋아한다", "パズルが好き", "Likes puzzles"),
  ];
  List<String> get questions => [
    tx('최근 가장 즐거웠던 일은?', '最近一番楽しかったことは？', 'What was a recent highlight?'),
    tx('가고 싶은 여행지는?', '行きたい旅行先は？', 'Where would you love to travel?'),
    tx('좋아하는 음식은?', '好きな食べ物は？', 'Your favorite food?'),
    tx('배우고 싶은 취미는?', 'やりたい趣味は？', 'A hobby you want to learn?'),
    tx('최근 좋아한 영화는?', '最近好きな映画は？', 'A movie you enjoyed?'),
    tx('어릴 적 꿈은?', '子どもの頃の夢は？', 'Your childhood dream?'),
    tx("요즘 가장 자주 듣는 음악은?", "最近よく聴く音楽は？", "What music have you listened to lately?"),
    tx("다시 가고 싶은 장소는?", "また行きたい場所は？", "Where would you revisit?"),
    tx("하루를 자유롭게 보내면?", "自由な一日なら何をする？", "How would you spend a free day?"),
    tx("추천하고 싶은 책은?", "おすすめの本は？", "A book you'd recommend?"),
    tx("최근 배운 것은?", "最近学んだことは？", "What have you learned lately?"),
    tx("좋아하는 계절과 이유는?", "好きな季節と理由は？", "Favorite season and why?"),
    tx("좋아하는 간식은?", "好きなおやつは？", "Favorite snack?"),
    tx("만들고 싶은 것은?", "作ってみたいものは？", "What would you like to make?"),
    tx("기억에 남는 풍경은?", "印象に残る景色は？", "A memorable view?"),
    tx("가보고 싶은 박물관은?", "行きたい博物館は？", "A museum you'd visit?"),
    ...feedback.settings.customQuestions,
  ];
  List<List<String>> get pairs => [
    [tx('바다', '海', 'Beach'), tx('산', '山', 'Mountains')],
    [tx('아침', '朝', 'Morning'), tx('밤', '夜', 'Night')],
    [tx('고양이', '猫', 'Cats'), tx('강아지', '犬', 'Dogs')],
    [tx('영화', '映画', 'Movies'), tx('책', '本', 'Books')],
    [
      tx('계획 여행', '計画旅行', 'Planned trip'),
      tx('즉흥 여행', '気ままな旅', 'Spontaneous trip'),
    ],
  ];
  List<String> get topics => [
    tx('과일', '果物', 'Fruit'),
    tx('동물', '動物', 'Animals'),
    tx('도시', '都市', 'Cities'),
    tx('국가', '国', 'Countries'),
    tx('스포츠', 'スポーツ', 'Sports'),
    tx('음식', '食べ物', 'Food'),
    tx('악기', '楽器', 'Instruments'),
    tx('교통수단', '乗り物', 'Transport'),
    tx('서울 지하철 2호선', '山手線の駅', 'Train stations'),
    tx("색깔", "色", "Colors"),
    tx("직업", "職業", "Jobs"),
    tx("꽃", "花", "Flowers"),
    tx("가전제품", "家電", "Appliances"),
    tx("디저트", "デザート", "Desserts"),
  ];
  List<String> get nouns => [
    tx('코끼리', 'ゾウ', 'Elephant'),
    tx('기타', 'ギター', 'Guitar'),
    tx('축구', 'サッカー', 'Football'),
    tx('로봇', 'ロボット', 'Robot'),
    tx('비행기', '飛行機', 'Airplane'),
    tx('펭귄', 'ペンギン', 'Penguin'),
    tx('요리사', '料理人', 'Chef'),
    tx('피아노', 'ピアノ', 'Piano'),
    tx('낚시', '釣り', 'Fishing'),
    tx('고양이', '猫', 'Cat'),
    tx('우산', '傘', 'Umbrella'),
    tx('아이스크림', 'アイスクリーム', 'Ice cream'),
    tx("우주선", "宇宙船", "Spaceship"),
    tx("수영", "水泳", "Swimming"),
    tx("해바라기", "ひまわり", "Sunflower"),
    tx("사자", "ライオン", "Lion"),
    tx("달팽이", "カタツムリ", "Snail"),
    tx("빵집", "パン屋", "Bakery"),
    tx("산책", "散歩", "Walking"),
    tx("자전거", "自転車", "Bicycle"),
    tx("기린", "キリン", "Giraffe"),
    tx("눈사람", "雪だるま", "Snowman"),
    ...feedback.settings.customWords,
  ];
  @override
  void initState() {
    super.initState();
    final size=switch(ctx.game.id){41=>conditions.length,42||47=>pairs.length,43=>questions.length,44||50=>topics.length,46||49=>nouns.length,_=>5};
    index = rng.nextInt(size);
    for (final p in players) {
      values[p.id] = ctx.game.id == 41 ? 5 : 0;
    }
    if (ctx.game.id == 48) chain.add(nouns[rng.nextInt(nouns.length)]);
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void advance() {
    tap();
    refresh(() {
      visible = false;
      turn++;
      if (turn == players.length) {
        turn = 0;
        stage++;
      }
    });
  }

  void nextCard() {
    refresh(() {
      index++;
      round++;
      active = false;
    });
  }

  void countSuccess(bool correct) {
    if (!active || ended || paused) return;
    clearTimers();
    if (correct) {
      values[current.id] = (values[current.id] ?? 0) + 1;
      feedback.emit(FeedbackKind.correct);
    } else {
      feedback.emit(FeedbackKind.wrong);
    }
    refresh(() {
      turn++;
      active = false;
      index++;
    });
    if (turn >= players.length) {
      finish(GameResult.ranked(values));
    }
  }

  Widget actions(VoidCallback correct, VoidCallback miss) => Row(
    children: [
      Expanded(child: action(tx('성공', '成功', 'Correct'), correct)),
      const SizedBox(width: 8),
      Expanded(
        child: action(tx('패스', 'パス', 'Pass'), miss, color: Colors.red.shade700),
      ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final id = ctx.game.id;
    switch (id) {
      case 41:
        return layout([
          heading(conditions[index % conditions.length]),
          card(
            Column(
              children: [
                for (final p in players)
                  CheckboxListTile(
                    title: Text(p.name),
                    subtitle: Text('✋ ${values[p.id]}'),
                    value: applies.contains(p.id),
                    onChanged: (v) => refresh(
                      () =>
                          v == true ? applies.add(p.id) : applies.remove(p.id),
                    ),
                  ),
              ],
            ),
          ),
          action(tx('확정', '確定', 'Confirm'), () {
            final lost = <int>[];
            for (final p in applies) {
              values[p] = max(0, values[p]! - 1);
              if (values[p] == 0) lost.add(p);
            }
            if (lost.isNotEmpty) {
              finish(
                GameResult(
                  losers: lost,
                  winners: players
                      .where((p) => !lost.contains(p.id))
                      .map((p) => p.id),
                  scores: values,
                ),
              );
              return;
            }
            refresh(() {
              applies.clear();
              index++;
            });
          }),
          TextButton(
            onPressed: () => finish(GameResult.ranked(values)),
            child: Text(tx('여기까지', 'ここまで', 'Finish now')),
          ),
        ]);
      case 42:
      case 47:
        final pair = pairs[index % pairs.length];
        return layout([
          heading(
            id == 42
                ? tx('어느 쪽?', 'どちら？', 'Which would you choose?')
                : tx('마음이 통할까?', '気が合うかな？', 'Can you match?'),
          ),
          if (stage == 0) ...[
            if (!visible)
              handoff(current.name, () => refresh(() => visible = true))
            else ...[
              for (int i = 0; i < 2; i++)
                action(pair[i], () {
                  selections[current.id] = i;
                  advance();
                }),
            ],
          ],
          if (stage == 1) ...[
            card(
              Column(
                children: [
                  for (final p in players)
                    ListTile(
                      title: Text(p.name),
                      trailing: Text(pair[selections[p.id]!]),
                    ),
                ],
              ),
            ),
            action(tx('결과', '結果', 'Finish'), () {
              if (id == 42) {
                finish(GameResult(note: pair.join(' / ')));
                return;
              }
              final s = <int, num>{};
              for (final p in players) {
                s[p.id] =
                    selections.values
                        .where((v) => v == selections[p.id])
                        .length -
                    1;
              }
              finish(GameResult.ranked(s));
            }),
          ],
        ]);
      case 43:
        return layout([
          currentPlayer(),
          heading(questions[index % questions.length]),
          action(tx('답변 완료', '回答完了', 'Answered'), () {
            values[current.id] = 1;
            advance();
            nextCard();
            if (stage > 0) {
              finish(
                GameResult(note: tx('대화 완료', 'トーク完了', 'Conversation complete')),
              );
            }
          }),
          TextButton(
            onPressed: () {
              advance();
              nextCard();
              if (stage > 0) finish(GameResult());
            },
            child: Text(tx('건너뛰기', 'パス', 'Skip')),
          ),
        ]);
      case 44:
      case 45:
        return layout([
          currentPlayer(),
          heading(
            id == 44
                ? topics[index % topics.length]
                : (last.isEmpty ? tx('첫 단어', '最初の言葉', 'First word') : last),
            detail: tx('중복 없이 단어를 입력하세요', '重複しない言葉を入力', 'Enter a unique word'),
          ),
          TextField(
            controller: input,
            maxLength:160,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(labelText: tx('단어', '言葉', 'Word')),
          ),
          if (active) heading('$seconds'),
          if (!active)
            action(tx('10초 시작', '10秒開始', 'Start 10 seconds'), () {
              refresh(() => active = true);
              clock(10, fail);
            }),
          if (active)
            action(tx('단어 제출', '提出', 'Submit'), () {
              if (!active || ended || paused) return;
              final v = input.text.trim().toLowerCase();
              if (v.isEmpty) return;
              if (used.contains(v) ||
                  (id == 45 &&
                      last.isNotEmpty &&
                      !v.startsWith(last.characters.last))) {
                feedback.emit(FeedbackKind.wrong);
                return;
              }
              if(id==45&&(v.endsWith('ん')||v.endsWith('ン'))){fail();return;}
              used.add(v);
              last = v;
              input.clear();
              clearTimers();
              refresh(() {
                active = false;
                turn = (turn + 1) % players.length;
              });
              tap();
              if (used.length >= 20) {
                finish(GameResult(winners: players.map((p) => p.id)));
              }
            }),
          TextButton(
            onPressed: () => fail(),
            child: Text(tx('오답/포기', '不正解/パス', 'Wrong / give up')),
          ),
          card(
            Wrap(
              spacing: 7,
              children: used.map((w) => Chip(label: Text(w))).toList(),
            ),
          ),
        ]);
      case 46:
        return layout([
          heading(
            '${tx('팀', 'チーム', 'Team')} ${stage + 1}',
            detail: players
                .where((p) => players.indexOf(p) % 2 == stage)
                .map((p) => p.name)
                .join(' · '),
          ),
          heading(
            active ? nouns[index % nouns.length] : ctx.game.name,
            detail: active
                ? tx(
                    '한 명은 몸짓, 팀원은 정답을 추측하세요.',
                    '1人はジェスチャー、仲間が答える。',
                    'One acts; teammates guess.',
                  )
                : ctx.game.rules,
          ),
          heading('${teamScores[0]} : ${teamScores[1]}'),
          if (!active)
            action(tx('시작', '開始', 'Start'), () {
              refresh(() => active = true);
              clock(30, () {
                if (stage == 0) {
                  refresh(() {
                    stage = 1;
                    active = false;
                    index++;
                  });
                } else {
                  finish(
                    GameResult.ranked({
                      for (int i = 0; i < players.length; i++)
                        players[i].id: teamScores[i % 2],
                    }),
                  );
                }
              });
            })
          else ...[
            heading('$seconds'),
            actions(
              () {
                refresh(() {
                  teamScores[stage]++;
                  index++;
                });
                feedback.emit(FeedbackKind.correct);
              },
              () {
                refresh(() => index++);
                tap();
              },
            ),
          ],
        ]);
      case 49:
      case 50:
        return layout([
          currentPlayer(),
          heading(
            active
                ? (id == 50
                      ? topics[index % topics.length]
                      : nouns[index % nouns.length])
                : ctx.game.name,
            detail: active
                ? (id == 50
                      ? tx('3개 말하기', '3つ言う', 'Name three')
                      : tx(
                          '정답을 보여주지 마세요',
                          '答えを見せないで',
                          'Keep the prompt from the guesser',
                        ))
                : ctx.game.rules,
          ),
          if (!active)
            action(tx('시작', '開始', 'Start'), () {
              if (active || ended || paused) return;
              refresh(() => active = true);
              clock(id == 50 ? 5 : 30, () {
                countSuccess(false);
              });
            }),
          if (active) ...[
            heading('$seconds'),
            actions(() => countSuccess(true), () => countSuccess(false)),
          ],
        ]);
      case 48:
        if (chain.length <= players.length && visible && chain.last is String) {
          return arena(
            header: heading(
              chain.last as String,
              detail: tx('손가락으로 그림을 그리세요', '指で絵を描こう', 'Draw with your finger'),
            ),
            board: LayoutBuilder(
              builder: (_, box) {
                Offset normalized(Offset p) => Offset(
                  (p.dx / box.maxWidth).clamp(0.0, 1.0).toDouble(),
                  (p.dy / box.maxHeight).clamp(0.0, 1.0).toDouble(),
                );
                return GestureDetector(
                  key: const ValueKey('draw-relay-arena'),
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (d) {
                    strokeAccepted=strokes.length<128&&strokes.fold<int>(0,(n,s)=>n+s.length)<4096;
                    if(!strokeAccepted)return;
                    refresh(() => strokes.add([normalized(d.localPosition)]));
                  },
                  onPanUpdate: (d) {
                    if(!strokeAccepted||strokes.isEmpty||strokes.fold<int>(0,(n,s)=>n+s.length)>=4096)return;
                    final next=normalized(d.localPosition);
                    if((next-strokes.last.last).distance<.003)return;
                    refresh(()=>strokes.last.add(next));
                  },
                  onPanEnd:(_)=>strokeAccepted=false,
                  onPanCancel:()=>strokeAccepted=false,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: ColoredBox(
                      color: Colors.white,
                      child: CustomPaint(
                        painter: StrokePainter(strokes),
                        size: Size.infinite,
                      ),
                    ),
                  ),
                );
              },
            ),
            footer: Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => refresh(strokes.clear),
                    child: Text(tx('지우기', '消す', 'Clear')),
                  ),
                ),
                Expanded(
                  child: action(
                    tx('그림 전달', '絵を渡す', 'Pass drawing'),
                    strokes.isEmpty
                        ? null
                        : () {
                            refresh(() {
                              chain.add(
                                strokes
                                    .map((s) => List<Offset>.from(s))
                                    .toList(),
                              );
                              strokes.clear();
                              visible = false;
                            });
                          },
                  ),
                ),
              ],
            ),
          );
        }
        return layout([
          heading(
            tx('그림 전달', 'お絵描き伝言', 'Draw relay'),
            detail: '${chain.length - 1} / ${players.length}',
          ),
          if (chain.length <= players.length) ...[
            if (!visible)
              handoff(
                players[chain.length - 1].name,
                () => refresh(() => visible = true),
              )
            else ...[
              Container(
                color: Colors.white,
                height: 270,
                child: CustomPaint(
                  painter: StrokePainter(chain.last as List<List<Offset>>),
                  size: Size.infinite,
                ),
              ),
              TextField(
                controller: input,
                decoration: InputDecoration(
                  labelText: tx('무슨 그림일까?', '何の絵？', 'What is this drawing?'),
                ),
              ),
              action(tx('전달', '渡す', 'Pass'), () {
                if (input.text.trim().isEmpty) return;
                refresh(() {
                  chain.add(input.text.trim());
                  input.clear();
                  visible = false;
                });
              }),
            ],
          ] else ...[
            for (final v in chain)
              if (v is String)
                heading(v)
              else
                Container(
                  height: 180,
                  color: Colors.white,
                  child: CustomPaint(
                    painter: StrokePainter(v as List<List<Offset>>),
                    size: Size.infinite,
                  ),
                ),
            action(
              tx('완료', '完了', 'Finish'),
              () => finish(
                GameResult(note: tx('그림 전달 완료', '伝言完了', 'Relay complete')),
              ),
            ),
          ],
        ]);
      default:
        return const SizedBox.shrink();
    }
  }
}

class StrokePainter extends CustomPainter {
  StrokePainter(this.strokes);
  final List<List<Offset>> strokes;
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xff33264f)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (final s in strokes) {
      Offset point(Offset q) => Offset(q.dx * size.width, q.dy * size.height);
      if (s.isNotEmpty) canvas.drawCircle(point(s.first), 2.5, p);
      for (int i = 1; i < s.length; i++) {
        canvas.drawLine(point(s[i - 1]), point(s[i]), p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant StrokePainter old) => true;
}
