// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../core/l10n.dart';
import '../core/services.dart';
import '../domain/game.dart';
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
  late final GameContext gameContext = GameContext(
    widget.game,
    widget.players,
    complete,
  );
  FeedbackService get fx => Get.find<FeedbackService>();
  @override
  void initState() {
    super.initState();
    fx.preload();
  }

  void complete(GameResult r) {
    if (finished || !mounted) return;
    finished = true;
    setState(() => result = r);
    fx.stopMusic();
    if (!r.skipped) {
      fx.emit(
        r.losers.isEmpty ? FeedbackKind.celebration : FeedbackKind.finish,
      );
    }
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
        title: Row(
          children: [
            PartyArt(id: g.id, width: 38, height: 38, compact: true, radius: 9),
            const SizedBox(width: 9),
            Expanded(
              child: Text(g.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: tx('라운드 건너뛰기', 'ラウンドをスキップ', 'Skip round'),
            onPressed: () => complete(GameResult(skipped: true)),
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
                                    avatar: CircleAvatar(
                                      backgroundColor: Color(p.color),
                                      radius: 9,
                                      child: const SizedBox.shrink(),
                                    ),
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
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            setState(() => started = true);
                            fx.emit(FeedbackKind.reveal);
                            fx.startMusic();
                          },
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(tx('게임 시작', 'ゲーム開始', 'Start game')),
                        ),
                      ),
                    ),
                  ],
                )
              : result != null
              ? resultView(result!)
              : Listener(
                  onPointerDown: (_) => fx.emit(FeedbackKind.tap),
                  child: game(),
                ),
        ),
      ),
    );
  }

  Widget resultView(GameResult r) => SingleChildScrollView(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        PartyEntrance(
          enabled: !fx.settings.reduced.value,
          child: const PartyArt(id: 0, height: 160),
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
