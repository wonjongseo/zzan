import '../core/l10n.dart';

List<(String,String)> houseRules(int id)=>switch(id){
  1=>[(tx('느린 박자','ゆっくり','Slow beat'),tx('숫자와 박수 규칙은 유지하고 2초마다 한 차례 진행해요.','数字と拍手のルールは同じ、2秒に1回。','Keep the clap rules, take a turn every two seconds.'))],
  2=>[(tx('1~2개 변형','1〜2個','One or two'),tx('차례마다 연속된 숫자 1개 또는 2개만 말해요. 31은 그대로 패배예요.','1人1〜2個だけ。31で負け。','Say only one or two consecutive numbers per turn; 31 still loses.'))],
  4=>[(tx('양손 쌓기','両手','Two hands'),tx('각자 양손을 겹쳐 넣고 맨 아래 손을 하나씩 위로 옮겨 층수를 세요.','両手を重ね、一番下の手を1つずつ上へ。','Stack both hands per player and move one bottom hand at a time.'))],
  5||6||8||10=>[(tx('초보 연습','初心者練習','Beginner practice'),tx('60 BPM에서 시작하고 실패하면 같은 차례를 다시 연습해요.','60 BPMで始め、ミスしたら同じ場面を練習。','Start at 60 BPM; repeat a missed turn instead of eliminating anyone.'))],
  7=>[(tx('4회까지','最大4回','Maximum four'),tx('1→2→3→4→3→2→1 순서로 말해요.','1→2→3→4→3→2→1の順。','Say the word 1→2→3→4→3→2→1 times.')),(tx('8회까지','最大8回','Maximum eight'),tx('1에서 8까지 늘렸다 다시 1까지 줄여요.','1から8まで増やし1に戻す。','Increase from one to eight and back to one.'))],
  9||44||45=>[(tx('시간 제한 5초','制限5秒','Five-second limit'),tx('차례당 5초를 넘기면 종료해요. 타이머는 선택 사항이에요.','1人5秒。タイマーは任意。','End the turn after five seconds; a timer is optional.'))],
  31||37||38=>[(tx('토론 2분','議論2分','Two-minute discussion'),tx('힌트 후 2분간 토론하고 투표해요.','ヒント後2分話し合い投票。','Discuss for two minutes after clues, then vote.'))],
  46||49=>[(tx('30초 도전','30秒チャレンジ','Thirty-second challenge'),tx('각 팀 또는 참가자에게 동일하게 30초를 줘요.','全員または各チームに同じ30秒。','Give each participant or team an equal thirty seconds.'))],
  _=>[],
};
