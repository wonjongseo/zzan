import '../core/l10n.dart';
import 'game.dart';
import 'face_guide.dart';

enum PartyMood { any, icebreaker, energetic, thoughtful, luck }
enum PartyDifficulty { any, easy, medium, hard }
const rhythmGameIds = {1,5,6,7,8,10};
PartyDifficulty difficultyOf(int id) => const {5,6,7,8,10,15,32,37,38,45,46,48}.contains(id)
    ? PartyDifficulty.hard
    : const {1,4,9,13,14,17,18,19,20,25,27,29,30,31,33,34,39,40,44,47,49,50}.contains(id)
        ? PartyDifficulty.medium : PartyDifficulty.easy;
PartyMood moodOf(int id) => const {3,35,36,41,42,43,47,48,49}.contains(id) ? PartyMood.icebreaker
    : id >= 31 && id <= 40 ? PartyMood.thoughtful
    : id >= 21 && id <= 30 ? PartyMood.luck : PartyMood.energetic;
int estimatedMinutes(int id) => const {31,32,33,34,37,38,40,46,48}.contains(id) ? 10
    : const {4,5,6,7,8,9,10,25,29,30,35,36,41,43,44,45,49}.contains(id) ? 5 : 2;
String difficultyLabel(PartyDifficulty value) => switch(value) {
  PartyDifficulty.any => tx('모든 난이도','全難易度','Any difficulty'),
  PartyDifficulty.easy => tx('쉬움','簡単','Easy'),
  PartyDifficulty.medium => tx('보통','普通','Medium'),
  PartyDifficulty.hard => tx('어려움','難しい','Hard'),
};
String moodLabel(PartyMood value) => switch(value) {
  PartyMood.any => tx('모든 분위기','すべての雰囲気','Any mood'),
  PartyMood.icebreaker => tx('친목·대화','交流・会話','Icebreaker'),
  PartyMood.energetic => tx('신나는 게임','盛り上がる','Energetic'),
  PartyMood.thoughtful => tx('추리·심리','推理・心理','Deduction'),
  PartyMood.luck => tx('운·추첨','運・抽選','Luck'),
};
class PartyFilter {
  const PartyFilter({this.players=0,this.minutes=0,this.difficulty=PartyDifficulty.any,this.mood=PartyMood.any,this.faceOnly=false});
  final int players,minutes;
  final PartyDifficulty difficulty;
  final PartyMood mood;
  final bool faceOnly;
  bool matches(GameDef game) =>
      (players == 0 || game.supports(players)) &&
      (minutes == 0 || estimatedMinutes(game.id) <= minutes) &&
      (difficulty == PartyDifficulty.any || difficultyOf(game.id) == difficulty) &&
      (mood == PartyMood.any || moodOf(game.id) == mood) &&
      (!faceOnly || faceGuides.containsKey(game.id));
}
