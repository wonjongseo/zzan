/// Shared asset naming and semantic routing. Game logic never depends on audio.
const baseEffects = [
  'tap',
  'tick',
  'impact',
  'correct',
  'wrong',
  'countdown',
  'heartbeat',
  'reveal',
  'finish',
  'celebration',
];
const variedEffects = [
  'tap',
  'tick',
  'impact',
  'correct',
  'wrong',
  'reveal',
  'celebration',
];
const specialEffects = [
  'clap',
  'ratchet',
  'flick',
  'land',
  'dice',
  'spin',
  'card',
  'pour',
  'splash',
  'bomb',
  'shake',
  'hit',
  'ready',
  'note0',
  'note1',
  'note2',
  'note3',
  'note4',
  'note5',
  'note6',
  'note7',
  'note8',
];
final allEffects = <String>{
  ...baseEffects,
  ...variedEffects.map((s) => '${s}_alt'),
  ...specialEffects,
};
const musicThemes = ['retro', 'arcade', 'groove', 'mystery', 'chill'];

String resolveMusic(int gameId, String theme) {
  if (musicThemes.contains(theme)) return 'party_$theme';
  final category = gameId >= 1 && gameId <= 50 ? (gameId - 1) ~/ 10 : 0;
  return 'party_${musicThemes[category]}';
}

/// Hidden stopwatch must not expose a rhythmic time cue.
bool gameAllowsMusic(int gameId) => gameId != 16;

String resolveSound(String event, int gameId, int occurrence, {String? cue}) {
  if (cue != null && allEffects.contains(cue)) return cue;
  if (gameId == 21 && event == 'tick') return 'ratchet';
  if (gameId == 22 && event == 'finish') return 'bomb';
  if ([5, 6, 7, 8].contains(gameId) && event == 'tick') return 'clap';
  if (gameId == 13 && event == 'correct') return 'hit';
  if (gameId == 11 && event == 'reveal') return 'ready';
  if (gameId >= 31 && gameId <= 40 && event == 'reveal') return 'card';
  if (variedEffects.contains(event) && occurrence.isOdd) return '${event}_alt';
  return baseEffects.contains(event) ? event : 'tap';
}
