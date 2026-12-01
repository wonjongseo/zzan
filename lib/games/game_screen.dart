// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/l10n.dart';
import '../core/services.dart';
import '../domain/game.dart';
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
  late final GameContext gameContext = GameContext(
    widget.game,
    widget.players,
    complete,
  );
  FeedbackService get fx => Get.find<FeedbackService>();
  void complete(GameResult r) {
    if (finished || !mounted) return;
    finished = true;
    setState(() => result = r);
    fx.stop().then((_) {
      if (mounted && !r.skipped) {
        fx.emit(
          r.losers.isEmpty ? FeedbackKind.celebration : FeedbackKind.finish,
        );
      }
    });
  }

  @override
  void dispose() {
    fx.stop();
    super.dispose();
  }

  Widget game() {
    final c = gameContext;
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
    return Scaffold(
      appBar: AppBar(
        title: Text(g.name),
        actions: [
          IconButton(
            tooltip: tx('라운드 건너뛰기', 'ラウンドをスキップ', 'Skip round'),
            onPressed: () => complete(GameResult(skipped: true)),
            icon: const Icon(Icons.skip_next_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: !started && !finished
            ? Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        g.icon,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 92),
                      ),
                      Text(
                        g.name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        g.rules,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 19,
                          height: 1.5,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        '${widget.players.length} ${tx('명', '人', 'players')}',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        alignment: WrapAlignment.center,
                        children: widget.players
                            .map((p) => Chip(label: Text(p.name)))
                            .toList(),
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: () {
                          setState(() => started = true);
                          fx.emit(FeedbackKind.reveal);
                          fx.startMusic();
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(tx('게임 시작', 'ゲーム開始', 'Start game')),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            : result != null
            ? resultView(result!)
            : game(),
      ),
    );
  }

  Widget resultView(GameResult r) => SingleChildScrollView(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Text(
          r.skipped
              ? '⏭️'
              : r.winners.isEmpty
              ? '✨'
              : '🏆',
          style: const TextStyle(fontSize: 92),
          textAlign: TextAlign.center,
        ),
        Text(
          r.skipped
              ? tx('라운드 건너뜀', 'スキップ', 'Round skipped')
              : tx('결과 발표', '結果発表', 'Round results'),
          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        if (r.note.isNotEmpty) Text(r.note, textAlign: TextAlign.center),
        for (final p in widget.players)
          Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Color(p.color),
                child: Text(
                  '${p.id + 1}',
                  style: const TextStyle(color: Colors.black),
                ),
              ),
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
          onPressed: () => Get.back(result: r),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(tx('계속', '続ける', 'Continue')),
          ),
        ),
      ],
    ),
  );
}
