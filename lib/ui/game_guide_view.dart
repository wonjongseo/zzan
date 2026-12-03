import 'package:flutter/material.dart';

import '../core/l10n.dart';
import '../domain/game.dart';
import '../domain/game_guide.dart';
import '../domain/party_discovery.dart';
import 'party_art.dart';
import 'tutorial_player.dart';
import 'rule_share.dart';

class GameGuideView extends StatelessWidget {
  const GameGuideView({super.key, required this.game, this.artwork = true});
  final GameDef game;
  final bool artwork;
  @override
  Widget build(BuildContext context) {
    final accent = gameAccent(game.id);
    final steps = gameGuides[game.id]!.steps;
    final labels = [
      tx('준비', '準備', 'Get ready'),
      tx('진행', '遊び方', 'Play'),
      tx('결과', '結果', 'Result'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (artwork) ...[
          TutorialPlayer(game: game),
          const SizedBox(height: 14),
        ],
        Text(
          game.name,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 6),
        Text(
          game.rules,
          style: const TextStyle(
            fontSize: 16,
            height: 1.45,
            color: Colors.white70,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          children: [
            Chip(
              avatar: Icon(Icons.people_outline, size: 17, color: accent),
              label: Text('${game.minPlayers}–10 ${tx('명', '人', 'players')}'),
            ),
            Chip(label:Text('~${estimatedMinutes(game.id)} ${tx('분','分','min')}')),
            Chip(label:Text(difficultyLabel(difficultyOf(game.id)))),
            Chip(
              avatar: Icon(
                game.assisted ? Icons.groups : Icons.bolt,
                size: 17,
                color: accent,
              ),
              label: Text(
                game.assisted
                    ? tx('함께 판정', 'みんなで判定', 'Group judge')
                    : tx('자동 판정', '自動判定', 'Auto result'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          tx('앱에서 플레이하는 방법', 'スマホ版の遊び方', 'Phone variant rules'),
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 10),
        Align(alignment:Alignment.centerRight,child:RuleShareButton(game:game,steps:steps,digital:true)),
        for (int i = 0; i < steps.length; i++)
          Container(
            margin: const EdgeInsets.only(bottom: 9),
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xff202139),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: accent.withValues(alpha: .16)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 15,
                  backgroundColor: accent,
                  foregroundColor: Colors.black,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        labels[i],
                        style: TextStyle(
                          color: accent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        steps[i],
                        style: const TextStyle(fontSize: 15, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

void openGameGuide(BuildContext context, GameDef game) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: .88,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [GameGuideView(game: game)],
        ),
      ),
    );
