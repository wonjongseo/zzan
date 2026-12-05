import '../ui/party_showpieces.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../core/services.dart';
import '../domain/game.dart';
import 'game_base.dart';
import '../ui/party_effects.dart';

class SocialGame extends StatefulWidget {
  const SocialGame(this.context, {super.key});
  final GameContext context;
  @override
  State<SocialGame> createState() => _SocialGameState();
}

class _SocialGameState extends GameState<SocialGame> {
  @override
  GameContext get ctx => widget.context;
  int stage = 0, odd = 0, lie = 0, round = 0, question = 0;
  bool visible = false, truth = true;
  late String word;
  final choices = <int, int>{}, votes = <int, int>{};
  final winners = <int>{}, losers = <int>{}, alive = <int>{};
  final statements = List.generate(3, (_) => TextEditingController());
  final answerController = TextEditingController();
  final answers = <int, String>{};
  List<String> get words => [
    tx('고양이', '猫', 'Cat'),
    tx('우산', '傘', 'Umbrella'),
    tx('딸기', 'イチゴ', 'Strawberry'),
    tx('기차', '電車', 'Train'),
    tx('카메라', 'カメラ', 'Camera'),
    tx('피자', 'ピザ', 'Pizza'),
    tx('달', '月', 'Moon'),
    tx('선풍기', '扇風機', 'Fan'),
    tx('케이크', 'ケーキ', 'Cake'),
    tx('책', '本', 'Book'),
    tx('바다', '海', 'Sea'),
    tx('로봇', 'ロボット', 'Robot'),
    tx("우주선", "宇宙船", "Spaceship"),
    tx("수박", "スイカ", "Watermelon"),
    tx("자전거", "自転車", "Bicycle"),
    tx("펭귄", "ペンギン", "Penguin"),
    tx("커피", "コーヒー", "Coffee"),
    tx("나침반", "コンパス", "Compass"),
    tx("연필", "鉛筆", "Pencil"),
    tx("시계", "時計", "Clock"),
    ...feedback.settings.customWords,
  ];
  List<String> get places => [
    tx('도서관', '図書館', 'Library'),
    tx('공항', '空港', 'Airport'),
    tx('캠핑장', 'キャンプ場', 'Campsite'),
    tx('영화관', '映画館', 'Cinema'),
    tx('카페', 'カフェ', 'Cafe'),
    tx('박물관', '博物館', 'Museum'),
    tx('수족관', '水族館', 'Aquarium'),
    tx("공원", "公園", "Park"),
    tx("기차역", "駅", "Train station"),
    tx("빵집", "パン屋", "Bakery"),
    tx("미술관", "美術館", "Art gallery"),
  ];
  List<String> get missions => [
    tx('칭찬 한 번 하기', '1回褒める', 'Give a compliment'),
    tx('동물 이야기를 꺼내기', '動物の話をする', 'Bring up an animal'),
    tx('누군가에게 질문하기', '誰かに質問する', 'Ask someone a question'),
    tx('여행 이야기하기', '旅行の話をする', 'Mention a trip'),
    tx('손으로 하트 만들기', '手でハート', 'Make a heart'),
    tx("추천 음식 소개하기", "おすすめの料理を紹介", "Recommend a dish"),
    tx("친구의 이야기에 질문하기", "友達の話に質問", "Ask a follow-up question"),
    tx("좋아하는 계절 이야기하기", "好きな季節を話す", "Mention your favorite season"),
    tx("공통 취미 찾기", "共通の趣味を探す", "Find a shared hobby"),
    ...feedback.settings.customMissions,
  ];
  List<String> get forbidden => [
    tx('진짜', '本当', 'Really'),
    tx('좋아', '好き', 'Like'),
    tx('오늘', '今日', 'Today'),
    tx('그래', 'そう', 'Yes'),
    tx('근데', 'でも', 'But'),
  ];
  List<String> get prompts => [
    tx('여행 계획을 잘 세울 사람', '旅行の計画が得意そうな人', 'Who would plan a great trip?'),
    tx('친구를 잘 웃게 하는 사람', '友達を笑顔にする人', 'Who would make everyone laugh?'),
    tx('새로운 취미에 도전할 사람', '新しい趣味に挑戦しそうな人', 'Who would try a new hobby?'),
    tx('요리를 즐길 사람', '料理が好きそうな人', 'Who would enjoy cooking?'),
  ];
  List<String> get pair => [
    tx('바다 여행', '海旅行', 'Beach trip'),
    tx('산 여행', '山旅行', 'Mountain trip'),
  ];
  @override
  void initState() {
    super.initState();
    odd = players[rng.nextInt(players.length)].id;
    alive.addAll(players.map((p) => p.id));
    word = (ctx.game.id == 37
        ? places
        : words)[rng.nextInt(ctx.game.id == 37 ? places.length : words.length)];
    question = rng.nextInt(prompts.length);
  }

  @override
  void dispose() {
    for (final c in statements) {
      c.dispose();
    }
    answerController.dispose();
    super.dispose();
  }

  void advance(int nextStage) {
    if (ended || paused) return;
    tap();
    refresh(() {
      visible = false;
      turn++;
      if (turn >= players.length) {
        turn = 0;
        stage = nextStage;
      }
    });
  }

  Widget secretCard(String text, {Widget? extra, VoidCallback? done}) => visible
      ? PartyEntrance(
          token: (stage, turn),
          flip: true,
          enabled: !reduced,
          child: card(
            Column(
              children: [
                PlayerAvatar(player: current, size: 66),
                const SizedBox(height: 10),
                Text(tx('나만 보는 비밀 카드','自分だけの秘密カード','Your private card'),
                  style: const TextStyle(color: Colors.white54,fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                heading(text),
                if (extra != null) ...[const SizedBox(height: 14), extra],
                const SizedBox(height: 20),
                if (done != null)
                  action(tx('숨기고 다음', '隠して次へ', 'Hide and pass'), done),
              ],
            ),
          ),
        )
      : handoff(current.name, () => refresh(() => visible = true));
  void vote(Player target, {bool mafia = false}) {
    if (ended || paused || !visible || votes.containsKey(current.id) ||
        target.id == current.id || (mafia && !alive.contains(target.id))) return;
    refresh(() => votes[current.id] = target.id);
    tap();
    if (mafia) {
      final voters = players.where((p) => alive.contains(p.id)).toList();
      if (votes.length == voters.length) {
        final counts = <int, int>{};
        for (final v in votes.values) {
          counts[v] = (counts[v] ?? 0) + 1;
        }
        final sorted = counts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        if (sorted.length > 1 && sorted[0].value == sorted[1].value) {
          refresh(() {
            votes.clear();
            stage = 3;
            turn = players.indexWhere((p) => alive.contains(p.id));
            visible = false;
          });
          return;
        }
        final out = sorted.first.key;
        refresh(() => alive.remove(out));
        if (mafiaOver()) return;
        refresh(() {
          stage = 1;
          votes.clear();
          visible = false;
          turn = players.indexWhere((p) => p.id == odd);
          round++;
        });
      } else {
        refresh(() {
          do {
            turn = (turn + 1) % players.length;
          } while (!alive.contains(current.id));
          visible = false;
        });
      }
      return;
    }
    if (votes.length == players.length) {
      final counts = <int, int>{};
      for (final v in votes.values) {
        counts[v] = (counts[v] ?? 0) + 1;
      }
      final ranked = GameResult.ranked(counts);
      if (ctx.game.id == 36) {
        finish(GameResult(winners: ranked.winners, scores: counts));
        return;
      }
      if (ranked.winners.length > 1) {
        refresh(() {
          votes.clear();
          turn = 0;
          visible = false;
          stage = 2;
        });
        return;
      }
      final found = ranked.winners.contains(odd);
      finish(
        GameResult(
          winners: found
              ? players.where((p) => p.id != odd).map((p) => p.id)
              : [odd],
          losers: found
              ? [odd]
              : players.where((p) => p.id != odd).map((p) => p.id),
          note: '${players.firstWhere((p) => p.id == odd).name} · $word',
        ),
      );
    } else {
      refresh(() {
        visible = false;
        turn++;
      });
    }
  }

  bool mafiaOver() {
    if (!alive.contains(odd)) {
      finish(
        GameResult(
          winners: players.where((p) => p.id != odd).map((p) => p.id),
          losers: [odd],
        ),
      );
      return true;
    }
    if (alive.length <= 2) {
      finish(
        GameResult(
          winners: [odd],
          losers: players.where((p) => p.id != odd).map((p) => p.id),
        ),
      );
      return true;
    }
    return false;
  }

  Widget voting({bool mafia = false}) => !visible
      ? handoff(current.name, () => refresh(() => visible = true))
      : card(
          Column(
            children: [
              heading(tx('투표하세요', '投票しよう', 'Cast your vote')),
              const SizedBox(height: 12),
              selectPlayers(
                (p) => vote(p, mafia: mafia),
                candidates: players.where(
                  (p) => p.id != current.id && (!mafia || alive.contains(p.id)),
                ),
              ),
            ],
          ),
        );
  @override
  Widget build(BuildContext context) {
    final id = ctx.game.id;
    if ([31, 37, 38].contains(id)) {
      return layout([
        heading(ctx.game.name, detail: '${turn + 1} / ${players.length}'),
        if (stage == 0)
          secretCard(
            id == 38
                ? (current.id == odd
                      ? tx('좋아하는 계절?', '好きな季節？', 'Favorite season?')
                      : tx('좋아하는 날씨?', '好きな天気？', 'Favorite weather?'))
                : current.id == odd
                ? tx('당신은 비밀 역할!', 'あなたは秘密役！', 'You are the outsider!')
                : word,
            extra: id == 38
                ? TextField(
                    controller: answerController,
                    decoration: InputDecoration(
                      labelText: tx('답변', '回答', 'Answer'),
                    ),
                  )
                : null,
            done: () {
              if (id == 38) {
                if (answerController.text.trim().isEmpty) return;
                answers[current.id] = answerController.text.trim();
                answerController.clear();
              }
              advance(1);
            },
          ),
        if (stage == 1) ...[
          heading(
            tx('토론 시간', '話し合い', 'Discussion'),
            detail: tx(
              '서로 질문하고 정체를 추리하세요',
              '質問して正体を推理',
              'Ask questions and find the outsider',
            ),
          ),
          if (id == 38)
            card(
              Column(
                children: [
                  for (final p in players)
                    ListTile(
                      title: Text(p.name),
                      subtitle: Text(answers[p.id] ?? ''),
                    ),
                ],
              ),
            ),
          if (seconds > 0) heading('$seconds'),
          action(
            seconds > 0
                ? tx('투표로 이동', '投票へ', 'Go to voting')
                : tx('60초 토론 시작', '60秒開始', 'Start 60-second discussion'),
            () {
              if (seconds > 0) {
                clearTimers();
                refresh(() => stage = 2);
              } else {
                clock(60, () => refresh(() => stage = 2));
                refresh(() {});
              }
            },
          ),
          TextButton(
            onPressed: () {
              clearTimers();
              refresh(() => stage = 2);
            },
            child: Text(tx('바로 투표', '今すぐ投票', 'Vote now')),
          ),
        ],
        if (stage == 2) voting(),
      ]);
    }
    if (id == 32) {
      return layout([
        heading(
          '🌙 ${tx('밤의 회의', '夜の会議', 'Night Council')}',
          detail: '${tx('생존', '生存', 'Alive')}: ${alive.length}',
        ),
        if (stage == 0)
          secretCard(
            current.id == odd
                ? tx('마피아', 'マフィア', 'Mafia')
                : tx('시민', '市民', 'Citizen'),
            done: () {
              advance(1);
              if (stage == 1) {
                refresh(() => turn = players.indexWhere((p) => p.id == odd));
              }
            },
          ),
        if (stage == 1) ...[
          if (!visible)
            handoff(
              tx('마피아 차례', 'マフィアの番', 'Mafia turn'),
              () => refresh(() => visible = true),
            )
          else
            card(
              Column(
                children: [
                  heading(tx('밤에 선택할 대상', '夜の対象', 'Choose a night target')),
                  const SizedBox(height: 12),
                  selectPlayers(
                    (p) {
                      refresh(() {
                        alive.remove(p.id);
                        visible = false;
                      });
                      if (mafiaOver()) return;
                      refresh(() {
                        stage = 2;
                        turn = players.indexWhere((p) => alive.contains(p.id));
                      });
                    },
                    candidates: players.where(
                      (p) => alive.contains(p.id) && p.id != odd,
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (stage == 2) ...[
          heading(tx('아침이 밝았습니다', '朝になりました', 'Morning has arrived')),
          card(
            Column(
              children: [
                for (final p in players)
                  ListTile(
                    title: Text(p.name),
                    trailing: Icon(
                      alive.contains(p.id) ? Icons.check_circle : Icons.close,
                      color: alive.contains(p.id)
                          ? Colors.greenAccent
                          : Colors.white38,
                    ),
                  ),
              ],
            ),
          ),
          action(
            tx('토론 후 투표', '話し合って投票', 'Discuss and vote'),
            () => refresh(() => stage = 3),
          ),
        ],
        if (stage == 3) voting(mafia: true),
      ]);
    }
    if ([33, 34].contains(id)) {
      return layout([
        heading(ctx.game.name),
        if (stage == 0)
          secretCard(
            (id == 33 ? missions : forbidden)[(turn + question) %
                (id == 33 ? missions.length : forbidden.length)],
            done: () => advance(1),
          ),
        if (stage == 1) ...[
          heading(tx('자유 대화', '自由トーク', 'Talk freely')),
          if (seconds > 0) heading('$seconds'),
          action(
            seconds > 0
                ? tx('결과 확인', '結果確認', 'Review')
                : tx('90초 시작', '90秒開始', 'Start 90 seconds'),
            () {
              if (seconds > 0) {
                clearTimers();
                refresh(() => stage = 2);
              } else {
                clock(90, () => refresh(() => stage = 2));
                refresh(() {});
              }
            },
          ),
        ],
        if (stage == 2) ...[
          currentPlayer(),
          heading(
            id == 33
                ? tx('미션 성공?', 'ミッション達成？', 'Mission complete?')
                : tx('금지어를 피했나요?', 'NGワードを避けた？', 'Avoided the forbidden word?'),
          ),
          action(tx('성공', '成功', 'Success'), () {
            winners.add(current.id);
            advance(3);
            if (stage == 3) {
              finish(GameResult(winners: winners, losers: losers));
            }
          }),
          action(tx('실패 또는 패스', '失敗/パス', 'Miss or pass'), () {
            losers.add(current.id);
            advance(3);
            if (stage == 3) {
              finish(GameResult(winners: winners, losers: losers));
            }
          }),
        ],
      ]);
    }
    if (id == 35) {
      return layout([
        heading(ctx.game.name),
        if (stage == 0) ...[
          if (!visible)
            handoff(players.first.name, () => refresh(() => visible = true))
          else ...[
            for (int i = 0; i < 3; i++)
              TextField(
                controller: statements[i],
                maxLength: 100,
                decoration: InputDecoration(labelText: '${i + 1}'),
              ),
            heading(tx('거짓 문장 선택', '嘘の文を選ぶ', 'Mark the lie')),
            Wrap(
              spacing: 8,
              children: [
                for (int i = 0; i < 3; i++)
                  ChoiceChip(
                    label: Text('${i + 1}'),
                    selected: lie == i,
                    onSelected: (_) => refresh(() => lie = i),
                  ),
              ],
            ),
            action(tx('다음', '次へ', 'Next'), () {
              final normalized = statements.map((c) => c.text.trim().toLowerCase()).toList();
              if (normalized.any((s) => s.isEmpty) || normalized.toSet().length != 3) {
                feedback.emit(FeedbackKind.wrong);
                return;
              }
              refresh(() {
                turn = 1;
                stage = 1;
                visible = false;
              });
            }),
          ],
        ],
        if (stage == 1) ...[
          if (!visible)
            handoff(current.name, () => refresh(() => visible = true))
          else ...[
            heading(tx('거짓말은 어느 것?', '嘘はどれ？', 'Which is the lie?')),
            for (int i = 0; i < 3; i++)
              action(statements[i].text, () {
                if (ended || paused || !visible || stage != 1) return;
                if (i == lie) {
                  winners.add(current.id);
                } else {
                  losers.add(current.id);
                }
                refresh(() {
                  turn++;
                  visible = false;
                });
                if (turn == players.length) {
                  finish(
                    GameResult(
                      winners: winners.isEmpty ? [players.first.id] : winners,
                      losers: losers,
                      note: statements[lie].text,
                    ),
                  );
                }
              }),
          ],
        ],
      ]);
    }
    if (id == 36) return layout([heading(prompts[question]), voting()]);
    if (id == 39) {
      return layout([
        heading(ctx.game.name),
        if (stage == 0)
          secretCard(
            tx('상대의 선택 예측', '相手の選択を予想', 'Predict their choice'),
            extra: Column(
              children: [
                for (int i = 0; i < 2; i++)
                  action(pair[i], () {
                    choices[current.id] = i;
                    advance(1);
                  }),
              ],
            ),
          ),
        if (stage == 1)
          secretCard(
            tx('내 선택', '自分の選択', 'Your own choice'),
            extra: Column(
              children: [
                for (int i = 0; i < 2; i++)
                  action(pair[i], () {
                    votes[current.id] = i;
                    advance(2);
                    if (stage == 2) {
                      final score = <int, num>{};
                      for (int j = 0; j < players.length; j++) {
                        score[players[j].id] =
                            choices[players[j].id] ==
                                votes[players[(j + 1) % players.length].id]
                            ? 1
                            : 0;
                      }
                      finish(GameResult.ranked(score));
                    }
                  }),
              ],
            ),
          ),
      ]);
    }
    return layout([
      heading(ctx.game.name),
      if (stage == 0) ...[
        if (!visible)
          handoff(players.first.name, () => refresh(() => visible = true))
        else ...[
          heading(word, detail: tx('상자 속 실제 물건', '本当の中身', 'Actual object')),
          for (final v in [true, false])
            action(
              v
                  ? tx('사실대로 설명', '本当の説明', 'Tell the truth')
                  : tx('거짓으로 설명', '嘘の説明', 'Bluff'),
              () {
                refresh(() {
                  truth = v;
                  stage = 1;
                  turn = 1;
                  visible = false;
                });
              },
            ),
        ],
      ],
      if (stage == 1) ...[
        heading(tx('설명을 듣고 판단', '説明を聞いて判断', 'Listen to the description')),
        if (!visible)
          handoff(current.name, () => refresh(() => visible = true))
        else
          for (final v in [true, false])
            action(v ? tx('사실', '本当', 'Truth') : tx('거짓', '嘘', 'Bluff'), () {
              if (ended || paused || !visible || stage != 1) return;
              (v == truth ? winners : losers).add(current.id);
              refresh(() {
                turn++;
                visible = false;
              });
              if (turn == players.length) {
                finish(
                  GameResult(
                    winners: winners.isEmpty ? [players.first.id] : winners,
                    losers: losers,
                    note: word,
                  ),
                );
              }
            }),
      ],
    ]);
  }
}
