import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:zzan/domain/catalog.dart';
import 'package:zzan/domain/game.dart';

void main() {
  test('all 50 games have unique IDs, localizations, valid player ranges', () {
    expect(
      games.map((g) => g.id).toSet(),
      Set.of(List.generate(50, (i) => i + 1)),
    );
    for (final g in games) {
      expect(g.minPlayers, inInclusiveRange(2, 10));
      expect(g.supports(g.minPlayers - 1), isFalse);
      expect(g.supports(10), isTrue);
      expect(g.supports(11), isFalse);
      expect(
        [
          g.ko,
          g.ja,
          g.en,
          g.ruleKo,
          g.ruleJa,
          g.ruleEn,
        ].every((s) => s.isNotEmpty),
        isTrue,
      );
    }
    for (var i = 0; i < 5; i++) {
      expect(games.where((g) => g.category == i).length, 10);
    }
  });
  test(
    'random queue respects participants and avoids repeats within a cycle',
    () {
      final queue = chooseGames(games, 2, 200, Random(42));
      expect(queue.length, 200);
      expect(queue.every((g) => g.supports(2)), isTrue);
      for (var i = 1; i < queue.length; i++) {
        expect(queue[i].id, isNot(queue[i - 1].id));
      }
      expect(chooseGames(games, 1, 5, Random(1)), isEmpty);
    },
  );
  test('count and clap rules', () {
    expect(clapCount(1), 0);
    expect(clapCount(3), 1);
    expect(clapCount(33), 2);
    expect(clapCount(369), 3);
    expect(clapCount(90), 1);
  });
  test('ranking handles ties and lower score wins', () {
    final tie = GameResult.ranked({0: 2, 1: 2});
    expect(tie.winners, {0, 1});
    expect(tie.losers, isEmpty);
    final result = GameResult.ranked({0: 11, 1: 7, 2: 7}, lowerWins: true);
    expect(result.winners, {1, 2});
    expect(result.losers, {0});
  });
  test('round settlement is idempotent and skip earns no points', () {
    const players = [Player(0, 'A', 0), Player(1, 'B', 0), Player(2, 'C', 0)];
    final ledger = SessionScores(players);
    final result = GameResult(winners: [0], losers: [2]);
    expect(ledger.settle(0, result, players), isTrue);
    expect(ledger.settle(0, result, players), isFalse);
    expect(ledger.settle(1, GameResult(skipped: true), players), isTrue);
    expect(ledger.scores, {0: 3, 1: 1, 2: 0});
  });
}
