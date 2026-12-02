// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/l10n.dart';
import '../core/services.dart';
import '../domain/game.dart';
import '../domain/game_variant.dart';
import '../ui/party_showpieces.dart';
import '../ui/party_art.dart';
import '../ui/party_effects.dart';
import '../ui/game_guide_view.dart';
import 'game_base.dart';
import 'classics.dart';
import 'skill_games.dart';
import 'random_games.dart';
import 'social_games.dart';
import 'conversation_games.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.game, required this.players});
  final GameDef game;
  final List<Player> players;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  bool started = false, finished = false;
  GameResult? result;
  bool practicing = false, challenge = false;
  GameContext? gameContext;
  int roundEpoch = 0;
  List<Player> get activePlayers => gameContext?.players ?? widget.players;

  void startRound({required bool practice}) {
    fx.stopNarration();
    final epoch = ++roundEpoch;
    final roster = practice
        ? [for (var i=0; i<widget.players.length; i++)
            Player(i, '${tx('연습','練習','Practice')} ${i+1}', widget.players[i].color)]
        : widget.players;
    setState(() {
      practicing = practice;
      started = true;
      finished = false;
      result = null;
      gameContext = GameContext(widget.game, roster, (r) {
        if (epoch == roundEpoch) complete(r);
      }, challenge: challenge);
    });
    fx.emit(FeedbackKind.reveal);
    fx.startMusic();
  }

  void returnToGuide() {
    roundEpoch++;
    fx.stop();
    setState(() {
      practicing = false;
      started = false;
      finished = false;
      result = null;
      gameContext = null;
    });
  }
  FeedbackService get fx => Get.find<FeedbackService>();
  @override
  void initState() {
    super.initState();
    fx.setGame(widget.game.id);
    fx.preload();
  }

  void complete(GameResult r) {
    if (finished || !mounted) return;
    finished = true;
    setState(() => result = r);
    fx.stopMusic();
    fx.stopNarration();
    if (!r.skipped) {
      fx.emit(
        r.scores.isNotEmpty || r.losers.isEmpty
            ? FeedbackKind.celebration
            : FeedbackKind.finish,
      );
    }
  }

  @override
  void dispose() {
    fx.stop();
    fx.setGame(0);
    super.dispose();
  }

  Widget game() {
    final c = gameContext!;
    return switch (widget.game.category) {
      0 => ClassicGame(c),
      1 => SkillGame(c),
      2 => RandomGame(c),
      3 => SocialGame(c),
      _ => ConversationGame(c),
    };
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.game;
    return PopScope(
      canPop: !practicing,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && practicing) returnToGuide();
      },
      child: Scaffold(
      appBar: AppBar(
        leading: practicing ? BackButton(onPressed: returnToGuide) : null,
        title: Row(
          children: [
            PartyArt(id: g.id, width: 38, height: 38, compact: true, radius: 9),
            const SizedBox(width: 9),
            Expanded(
              child: Text(practicing ? tx("연습 · ", "練習 · ", "Practice · ") + g.name : g.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: practicing ? tx('연습 끝내기','練習終了','End practice') : tx('라운드 건너뛰기', 'ラウンドをスキップ', 'Skip round'),
            onPressed: practicing ? returnToGuide : () => complete(GameResult(skipped: true)),
            icon: const Icon(Icons.skip_next_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: FeedbackSurface(
          service: fx,
          child: !started && !finished
              ? Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        children: [
                          if (challengeGames.contains(g.id)) ...[
                            Text(tx('게임 난이도','難易度','Difficulty'), style: const TextStyle(fontWeight: FontWeight.bold)),
                            Wrap(spacing: 8, children: [
                              ChoiceChip(label: Text(tx('기본','基本','Standard')), selected: !challenge, onSelected: (_) => setState(() => challenge = false)),
                              ChoiceChip(label: Text(tx('도전','チャレンジ','Challenge')), selected: challenge, onSelected: (_) => setState(() => challenge = true)),
                            ]),
                            if (challenge) Text(challengeDescription(g.id)),
                            const SizedBox(height: 8),
                          ],
                          GameGuideView(game: g),
                          const SizedBox(height: 12),
                          Text(
                            '${widget.players.length} ${tx('명', '人', 'players')}',
                          ),
                          Wrap(
                            spacing: 6,
                            children: widget.players
                                .map(
                                  (p) => Chip(
                                    avatar: PlayerAvatar(player: p, size: 25),
                                    label: Text(p.name),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                      child: Row(
                        children: [
                          Expanded(child: OutlinedButton.icon(
                            key: const ValueKey('start-practice'),
                            onPressed: () => startRound(practice: true),
                            icon: const Icon(Icons.sports_esports_outlined),
                            label: Text(tx('연습','練習','Practice')),
                          )),
                          const SizedBox(width: 8),
                          Expanded(child: FilledButton.icon(
                            onPressed: () => startRound(practice: false),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: Text(tx('게임 시작', 'ゲーム開始', 'Start game')),
                          )),
                        ],
                      ),
                    ),
                  ],
                )
              : result != null
              ? resultView(result!)
              : game(),
        ),
      ),
    ));
  }

  Widget resultView(GameResult r) => SingleChildScrollView(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        RoundCelebration(
          gameId: widget.game.id,
          players: activePlayers.where((p) => r.winners.contains(p.id)).toList(),
          skipped: r.skipped,
          reduced: fx.settings.reduced.value,
        ),
        Text(
          practicing ? tx('연습 결과 · 점수 미반영','練習結果・得点なし','Practice result · not scored') : r.skipped
              ? tx('라운드 건너뜀', 'スキップ', 'Round skipped')
              : tx('결과 발표', '結果発表', 'Round results'),
          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        if (r.note.isNotEmpty) Text(r.note, textAlign: TextAlign.center),
        for (final p in activePlayers)
          Card(
            child: ListTile(
              leading: PlayerAvatar(player: p, size: 45, happy: r.winners.contains(p.id)),
              title: Text(p.name),
              subtitle: r.scores.containsKey(p.id)
                  ? Text('${r.scores[p.id]}')
                  : null,
              trailing: Text(
                r.winners.contains(p.id)
                    ? '🏆'
                    : r.losers.contains(p.id)
                    ? tx('선택됨', '選出', 'Selected')
                    : '—',
              ),
            ),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: practicing ? returnToGuide : () => Get.back(result: r),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(practicing ? tx('가이드로 돌아가기','ガイドへ戻る','Return to guide') : tx('계속', '続ける', 'Continue')),
          ),
        ),
      ],
    ),
  );
}
