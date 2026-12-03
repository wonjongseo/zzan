import 'dart:math';
import '../core/l10n.dart';

class GameDef {
  const GameDef(
    this.id,
    this.minPlayers,
    this.icon,
    this.ko,
    this.ja,
    this.en,
    this.ruleKo,
    this.ruleJa,
    this.ruleEn, {
    this.assisted = false,
  });
  final int id, minPlayers;
  final String icon, ko, ja, en, ruleKo, ruleJa, ruleEn;
  final bool assisted;
  int get category => (id - 1) ~/ 10;
  String get name => tx(ko, ja, en);
  String get rules => tx(ruleKo, ruleJa, ruleEn);
  bool supports(int count) => count >= minPlayers && count <= 10;
}

class Player {
  const Player(this.id, this.name, this.color);
  final int id;
  final String name;
  final int color;
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'color': color};
  factory Player.fromJson(Map<String, dynamic> json) =>
      Player(json['id'] as int, json['name'] as String, json['color'] as int);
}

class GameResult {
  GameResult({
    Iterable<int> winners = const [],
    Iterable<int> losers = const [],
    Map<int, num> scores = const {},
    this.note = '',
    this.skipped = false,
  }) : winners = Set.unmodifiable(winners),
       losers = Set.unmodifiable(losers),
       scores = Map.unmodifiable(scores);
  final Set<int> winners, losers;
  final Map<int, num> scores;
  final String note;
  final bool skipped;
  factory GameResult.ranked(Map<int, num> scores, {bool lowerWins = false}) {
    if (scores.isEmpty) return GameResult();
    final values = scores.values.toList()..sort();
    final best = lowerWins ? values.first : values.last;
    final worst = lowerWins ? values.last : values.first;
    return GameResult(
      scores: scores,
      winners: scores.keys.where((id) => scores[id] == best),
      losers: best == worst
          ? []
          : scores.keys.where((id) => scores[id] == worst),
    );
  }
  factory GameResult.loser(int id, List<Player> players, {String note = ''}) =>
      GameResult(
        losers: [id],
        winners: players.where((p) => p.id != id).map((p) => p.id),
        note: note,
      );
}

List<GameDef> chooseGames(
  List<GameDef> games,
  int count,
  int rounds,
  Random random,
) {
  final pool = games.where((g) => g.supports(count)).toList();
  if (pool.isEmpty) return [];
  final result = <GameDef>[];
  while (result.length < rounds) {
    final shuffled = [...pool]..shuffle(random);
    if (result.isNotEmpty &&
        shuffled.length > 1 &&
        shuffled.first.id == result.last.id) {
      shuffled.add(shuffled.removeAt(0));
    }
    result.addAll(shuffled.take(rounds - result.length));
  }
  return result;
}

class SessionScores {
  SessionScores(List<Player> players)
    : scores = {for (final p in players) p.id: 0},
      streaks = {for (final p in players) p.id: 0};
  final Map<int, int> scores;
  final Map<int, int> streaks;
  final Set<int> _settled = {};
  Set<int> lastStreak = {};
  int? lastComeback;
  int? _lastUniqueLeader;
  void restore(Map<int,int> savedScores,Map<int,int> savedStreaks,int completedRounds){
    for(final id in scores.keys.toList()){scores[id]=savedScores[id]??0;streaks[id]=savedStreaks[id]??0;}
    _settled.addAll(List.generate(completedRounds,(i)=>i));
    _lastUniqueLeader=uniqueLeader;
  }
  int? get uniqueLeader {
    if (scores.isEmpty) return null;
    final best = scores.values.reduce((a,b) => a>b?a:b);
    final leaders = scores.keys.where((id) => scores[id]==best).toList();
    return leaders.length==1 ? leaders.single : null;
  }
  bool settle(int round, GameResult result, Iterable<Player> participants) {
    if (!_settled.add(round)) return false;
    lastStreak = {};
    lastComeback = null;
    if (!result.skipped) {
      final previousLeader = _lastUniqueLeader;
      final previous = Map<int,int>.of(scores);
      for (final p in participants) {
        // A skipped or purely conversational round does not break streaks.
        if (result.winners.isNotEmpty || result.losers.isNotEmpty) {
          final wins = result.winners.contains(p.id);
          streaks[p.id] = wins ? (streaks[p.id] ?? 0) + 1 : 0;
          if (wins && streaks[p.id]! >= 2) lastStreak.add(p.id);
        }
        scores[p.id] =
            (scores[p.id] ?? 0) +
            (result.winners.contains(p.id)
                ? 3
                : result.losers.contains(p.id)
                ? 0
                : 1);
      }
      final leader = uniqueLeader;
      if (leader != null && previousLeader != null && leader != previousLeader &&
          result.winners.contains(leader) &&
          (previous[leader] ?? 0) <= (previous[previousLeader] ?? 0)) {
        lastComeback = leader;
      }
      if (leader != null) _lastUniqueLeader = leader;
    }
    return true;
  }
}

int clapCount(int n) => '$n'.split('').where((c) => '369'.contains(c)).length;
