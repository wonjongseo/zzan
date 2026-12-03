import '../core/l10n.dart';

/// The instructions describe the actual digital variation, not just the
/// traditional real-world game. Each triple contains preparation, play, result.
class GameGuide {
  const GameGuide(this.ko, this.ja, this.en);
  final String ko, ja, en;
  List<String> get steps => tx(ko, ja, en).split('|');
}

const gameGuides = <int, GameGuide>{
  1: GameGuide(
    '1부터 차례대로 진행해요. 시작을 누르면 각 차례는 5초예요.|숫자에 3·6·9가 없으면 숫자 말하기, 있으면 해당 숫자 개수만큼 박수 버튼을 눌러요. 예: 13은 1번, 33은 2번.|잘못 누르거나 시간이 끝나면 그 사람이 지고, 99까지 성공하면 모두 승리해요.',
    '1から順番に進みます。開始後は1人5秒です。|3・6・9を含まない数字は数字、含む個数だけ拍手を選びます。13は1回、33は2回。|間違いや時間切れで負け。99まで成功すれば全員勝利。',
    'Count up from 1 with five seconds per turn.|Say the number if it has no 3, 6 or 9; otherwise select the number of claps. Example: 13 = one, 33 = two.|A wrong choice or timeout loses. Reach 99 and everyone wins.',
  ),
  2: GameGuide(
    '첫 참가자부터 숫자 1을 시작해요.|매 차례 연속된 숫자 1개, 2개 또는 3개 중 하나를 선택해 다음 사람에게 넘겨요. 예: 1·2·3 다음은 4부터.|31을 선택할 수밖에 없는 사람이 패배해요. 30까지 가도록 숫자를 전략적으로 조절하세요.',
    '最初の人が1から始めます。|順番に連続した数字を1〜3個選びます。1・2・3の次は4です。|31を選んだ人が負け。30で止めるよう工夫しよう。',
    'Begin with number 1.|On your turn choose one, two or three consecutive numbers. After 1·2·3, the next player begins at 4.|Whoever reaches 31 loses. Plan ahead to leave 30 to your opponent.',
  ),
  3: GameGuide(
    '모두 화면의 자기 이름 버튼을 찾아요. 정해진 순서는 없어요.|눈치를 보다가 각자 한 번만 터치하세요. 두 사람이 180ms 이내에 누르면 동시 입력이에요.|동시에 누른 사람 또는 마지막까지 누르지 않은 사람이 패배해요.',
    '自分の名前のボタンを確認します。順番は自由。|タイミングを見て1回だけ押します。180ms以内の2人は同時と判定。|同時に押した人、または最後の1人が負け。',
    'Find your own name button; there is no turn order.|Tap once whenever you like. Two taps within 180ms are simultaneous.|The simultaneous players or the last remaining player lose.',
  ),
  4: GameGuide(
    '참가자들이 차례대로 가상 아파트에 손을 올려요.|각자 두 번씩 손을 쌓으면 층 뽑기 버튼이 나타나요.|무작위로 선택된 층의 손 주인이 이번 라운드에 선택돼요.',
    '順番に仮想アパートへ手を重ねます。|1人2回ずつ積むと階を引くボタンが出ます。|ランダムに選ばれた階の手の持ち主が選出されます。',
    'Take turns stacking virtual hands.|After every player stacks twice, draw a floor.|The owner of the hand on the randomly selected floor is chosen.',
  ),
  5: GameGuide(
    '화면의 토끼 역할과 양옆 두 사람을 확인해요.|박자 시작 후 네 박자 동안 토끼는 입 앞에서 손을 오므렸다 펴고, 양옆 사람은 당근을 먹는 동작을 박자에 맞춰 하세요.|진행자가 실수한 사람을 누르거나 모두 성공으로 다음 차례를 진행해요. 12번 성공하면 공동 승리예요.',
    'ウサギ役と両隣の人を確認します。|4拍のリズムでウサギは口元で手を開閉、両隣はニンジンを食べるジェスチャー。|ミスした人を選ぶか全員成功で次へ。12回成功で全員勝利。',
    'Check the rabbit and their two neighbors.|For four beats the rabbit opens and closes hands near the mouth, while the neighbors mime eating carrots.|The group marks a missed player, or continues if all succeed. Twelve successful rounds are a shared win.',
  ),
  6: GameGuide(
    '화면에 표시된 두 사람을 확인해요.|네 박자에 맞춰 두 사람이 상대를 가리켜요. 같은 사람을 지목하면 함께 손동작을 하세요.|다 함께 성공 여부를 판단해요. 실수한 사람을 선택하면 종료, 12번 성공하면 공동 승리예요.',
    '表示された2人を確認。|4拍のリズムで相手を指します。同じ相手なら一緒にジェスチャー。|みんなで判定し、ミスした人を選ぶか12回成功で全員勝利。',
    'Check the two called players.|During four beats they point to someone else. If they point at the same person, make a gesture together.|Judge together; a missed player loses, or all win after twelve successes.',
  ),
  7: GameGuide(
    '현재 참가자에게 필요한 딸기 횟수가 표시돼요.|박자 시작 후 네 박자 안에 화면을 정확히 그 횟수만큼 터치해요. 횟수는 1→8→1로 변해요.|부족하거나 초과하면 패배, 정확하면 다음 사람 차례예요. 정밀 모드는 한 박자 준비 후 반 박자씩 타이밍도 판정해요.',
    '必要なタップ回数を確認。|開始から4拍以内に指定回数だけ押します。回数は1→8→1と変化。|多すぎても少なすぎても負け。正確なら次の人。精密モードは準備1拍の後、半拍ごとのタイミングも判定。',
    'Check the requested strawberry count.|Tap exactly that many times within four beats. The count rises to eight and falls again.|Too many or too few loses; a correct count passes the turn. Precision mode adds one count-in beat and checks half-beat timing.',
  ),
  8: GameGuide(
    '화면의 이름과 반복 횟수를 확인해요.|네 박자에 맞춰 지목된 이름을 해당 횟수만큼 말해요.|그룹이 성공 또는 실수를 판정해요. 실수하면 선택되고, 12번 성공하면 모두 승리해요.',
    '表示された名前と回数を確認。|4拍のリズムに合わせ、その名前を指定回数繰り返します。|みんなで判定。ミスした人が負け。12回成功で全員勝利。',
    'Check the called name and repetition count.|Repeat the name that many times within the four-beat window.|The group judges success or a miss. Twelve successes make everyone a winner.',
  ),
  9: GameGuide(
    '한국어 초성(또는 선택 언어의 첫 글자)이 나와요.|5초 안에 맞는 단어를 말해요. 예: ㄱㄴ → 그네.|친구들이 정답을 판정해 성공/실패를 누르세요. 실패하면 패배, 12번 성공하면 공동 승리예요.',
    '頭文字が表示されます。|5秒以内にその文字から始まる言葉を言います。|みんなで成功・失敗を判定。失敗で負け、12回成功で全員勝利。',
    'A starting letter or initial pattern appears.|Say a matching word within five seconds, e.g. B → banana.|Friends judge the answer. A miss loses; twelve successes produce a shared win.',
  ),
  10: GameGuide(
    '0→0→7→빵의 순서와 지목 대상을 확인해요.|네 박자에 맞춰 각 구호와 지목 동작을 하고, 지목된 사람 주변은 알맞게 반응해요.|진행자가 실수한 사람을 선택하거나 모두 성공을 눌러요. 12번 성공하면 공동 승리예요.',
    '0→0→7→リアクションと指名先を確認。|4拍のリズムで掛け声と指名を行い、周囲は反応します。|ミスした人を選ぶか全員成功で次へ。12回成功で全員勝利。',
    'Check the 0→0→7→reaction sequence and called player.|Follow the calls and gestures in a four-beat window; neighbors react appropriately.|The group names a missed player or continues. Twelve successes earn a shared win.',
  ),
  11: GameGuide(
    '참가자가 한 명씩 시작을 누르고 화면을 준비해요.|빨간 신호가 초록으로 바뀌는 순간 터치하세요. 너무 빨리 누르거나 10초를 넘기면 벌점 기록이에요.|각자 3회 시행하고 가운데 기록(중앙값)이 가장 짧은 사람이 승리해요.',
    '1人ずつ開始します。|赤から緑になった瞬間にタップ。早押しや10秒の時間切れはペナルティ。|1人3回の測定の中央値が最短の人が勝ち。',
    'Each player starts in turn.|Tap immediately when red changes to green. An early tap or ten-second timeout receives a penalty time.|Each player takes three trials; the lowest median reaction time wins.',
  ),
  12: GameGuide(
    '한 명씩 화면의 시작 버튼을 눌러요.|5초 동안 큰 TAP 버튼을 최대한 많이 누르세요. 화면에 횟수가 누적돼요.|모든 사람의 횟수를 비교하고 가장 많이 누른 사람이 승리해요.',
    '参加者は1人ずつ開始ボタンを押します。|5秒間、大きなTAPボタンをできるだけたくさん押します。|全員の回数を比較し、最多が勝ち。',
    'Start one player at a time.|Tap the large button as many times as possible during five seconds.|The highest tap count wins.',
  ),
  13: GameGuide(
    '각 참가자가 8초씩 도전해요.|움직이는 과녁을 터치하면 점수가 오르고 과녁이 다시 이동해요.|가장 많이 명중시킨 사람이 승리해요.',
    '1人ずつ8秒間挑戦。|動く的をタップするたび得点し、的は移動します。|最も多く当てた人が勝ち。',
    'Every player gets eight seconds.|Tap moving targets to score as they move around the arena.|The player with the most hits wins.',
  ),
  14: GameGuide(
    '한 사람씩 12초 동안 도전해요.|글자의 의미가 아니라 실제로 보이는 글자 색을 선택하세요. 예: 파랑이라는 글자가 빨간색이면 빨강을 선택해요.|색상 구분이 어렵다면 전체 참가자가 도형 모드로 실제 기호를 선택할 수 있어요. 맞으면 +1, 틀리면 -1(최소 0). 최고점이 승리해요.',
    '参加者は1人ずつ12秒間チャレンジします。|単語の意味ではなく文字色を選びます。青という文字が赤なら赤。|色の識別が難しい場合は全員が図形モードで実際の記号を選べます。正解+1、不正解-1（最低0）。最高得点が勝ち。',
    'Each player gets twelve seconds.|Select the actual ink color, not the meaning of the word. If BLUE is printed in red, choose red.|For color accessibility, all players can choose shape mode and match the symbol rather than its written name. Correct +1, wrong -1 (minimum zero). Highest score wins.',
  ),
  15: GameGuide(
    '3×3 칸에서 다섯 번 불빛이 켜지는 순서를 봐요.|표시가 끝나면 같은 순서로 칸을 터치하세요. 입력은 15초 안에 해야 해요.|오답 또는 완료 시 점수가 기록되고 맞힌 개수가 가장 큰 사람이 승리해요.',
    '3×3のマスで5回光る順番を覚えます。|表示後、15秒以内に同じ順番でタップ。|正解数を記録。最多の人が勝ち。',
    'Watch five highlighted tiles on a 3×3 grid.|After the sequence, repeat it within fifteen seconds.|Your correct sequence length is recorded. Highest score wins.',
  ),
  16: GameGuide(
    '시작 버튼을 누르면 보이지 않는 스톱워치가 시작돼요.|속으로 5초를 세고 STOP을 누르세요. 실제 시간은 보이지 않아요.|목표 5초와 오차가 가장 작은 사람이 승리해요.',
    '開始で見えない時計が動きます。|心の中で5秒を数えSTOP。時間表示は見えません。|5秒との差が最小の人が勝ち。',
    'Start a hidden stopwatch.|Count five seconds in your head and press STOP without a displayed clock.|The smallest absolute error from five seconds wins.',
  ),
  17: GameGuide(
    '스와이프 또는 센서 모드를 선택해요. 기기를 단단히 잡고 안전한 자세로 진행하세요.|6초 동안 화면을 좌우로 번갈아 튕기거나, 센서 모드에서는 작은 움직임을 반복해요.|유효한 움직임으로 얻은 점수가 가장 높은 사람이 승리해요. 센서가 안 되면 스와이프로 플레이하세요.',
    'フリックかセンサーモードを選びます。端末をしっかり持ちます。|6秒間、左右交互にフリックするか、小さな安全な動きで得点。|最高得点が勝ち。センサーが使えない場合は左右フリックで遊べます。',
    'Choose flick or motion mode and hold the phone safely.|For six seconds, flick left and right alternately or make small controlled motions.|Highest valid movement score wins. Use flicks if motion input is unavailable.',
  ),
  18: GameGuide(
    '1부터 9까지 무작위 배열을 확인해요.|30초 안에 1→2→…→9 순서대로 터치해요. 이미 맞힌 숫자는 체크로 바뀌어요.|오답에는 1초 벌점이 붙어요. 가장 짧은 기록이 승리해요.',
    '1〜9のランダム配置を確認。|30秒以内に1→2→…→9の順でタップ。正解はチェックになります。|間違いは1秒加算。最短記録が勝ち。',
    'Look at the shuffled numbers 1–9.|Tap them in order within thirty seconds; completed numbers become checks.|Wrong taps add a one-second penalty. Shortest time wins.',
  ),
  19: GameGuide(
    '3×3 칸의 초록 과녁 하나를 찾아요.|10초 동안 초록 원만 터치하세요. 빨간 ×는 피하고 과녁 위치가 바뀌면 따라가요.|정답 수에서 오답 두 배를 뺀 점수(최소 0)로 순위를 정해요.',
    '3×3の緑の的を探します。|10秒間、緑の丸だけを押し、赤い×を避けます。|正解数−誤答数×2（最低0）で順位を決定。',
    'Find the green target in the grid.|For ten seconds, tap only green circles and avoid red crosses as the target changes position.|Score = hits minus twice the errors, minimum zero. Highest wins.',
  ),
  20: GameGuide(
    '센서 모드 또는 직접 드래그 모드를 선택해요.|8초 동안 공을 좌우로 밀거나 기기를 살짝 기울여 가운데 녹색 영역에 유지해요. 공은 계속 흔들려요.|공이 중앙에 있었던 누적 시간이 가장 긴 사람이 승리해요.',
    'センサーかドラッグを選びます。|8秒間、左右にドラッグするか軽く傾けてボールを緑の範囲に保ちます。|中央にいた累計時間が最長の人が勝ち。',
    'Choose motion input or direct drag.|For eight seconds, drag left or right or gently tilt to keep the drifting ball in the green zone.|The longest accumulated time in the center wins.',
  ),
  21: GameGuide(
    '룰렛의 칸에 참가자 이름이 표시돼요.|휠을 원하는 방향으로 쓸어 튕겨요. 빠르게 튕기면 더 오래 회전해요. 간편 돌리기도 가능해요.|화살표가 가리키는 참가자가 선택돼요. 방향과 속도는 추첨 확률에 영향을 주지 않아요.',
    'ルーレットに参加者名が並びます。|好きな方向にフリックして回します。速いほど長く回転。簡単操作も可能。|矢印が指す人を選出。方向や速さで確率は変わりません。',
    'Player names appear on the wheel.|Flick in either direction; faster gestures spin longer. A quick-spin alternative is available.|The person indicated by the pointer is chosen uniformly; direction and speed do not change the odds.',
  ),
  22: GameGuide(
    '첫 참가자가 폭탄 타이머를 시작해요. 남은 시간은 비밀이에요.|폰을 안전하게 건네고 다음 사람 버튼을 눌러 차례를 바꿔요.|9~24초 사이에 폭탄이 끝나면 그때 화면에 표시된 참가자가 선택돼요.',
    '最初の人が爆弾を開始。残り時間は秘密。|安全に端末を渡し、次の人ボタンで交代。|9〜24秒の間に終了した時の参加者が選ばれます。',
    'The first player starts a hidden timer.|Pass the phone safely and press Pass to advance the current player.|When the timer expires after 9–24 seconds, the active player is selected.',
  ),
  23: GameGuide(
    '16개의 버튼 중 한 개에 무작위 꽝이 숨어 있어요.|차례대로 아직 누르지 않은 스위치를 선택해요. 안전하면 다음 참가자에게 넘겨요.|꽝 버튼을 누르면 그 사람이 선택돼요.',
    '16個のボタンの1つにハズレがあります。|未使用のスイッチを順番に押し、安全なら交代。|ハズレを引いた人が選ばれます。',
    'One of sixteen switches is a hidden trap.|Take turns selecting an unused switch; safe choices advance the turn.|The player who finds the trap is selected.',
  ),
  24: GameGuide(
    '화면의 추첨 영역에 두 명 이상이 손가락을 올려요.|손을 잠시 유지하면 무작위 손가락이 강조돼요. 손의 주인을 선택하거나 이름 추첨을 사용해요.|강조된 손의 주인 또는 이름 추첨 결과가 이번 참가자로 선정돼요.',
    '2人以上が抽選エリアに指を置きます。|少し待つと1本が光ります。指の持ち主を選ぶか名前抽選を使います。|選出された人が今回の対象です。',
    'Two or more players place fingers on the draw area.|Hold briefly to highlight a random finger, then confirm its owner; alternatively draw by name.|The selected finger’s owner or random name is chosen.',
  ),
  25: GameGuide(
    '각 참가자 위치에 무작위 가로 연결이 만들어져요.|결과 확인을 누르면 사다리의 가로선 연결을 따라 경로가 정해져요.|선택된 도착점과 연결되는 출발점의 참가자가 선정돼요.',
    '参加者の位置にランダムな横線が生成されます。|結果を見ると横線に従った経路が決まります。|選ばれたゴールにつながる出発点の人が選出。',
    'A ladder with random crossbars is created for the players.|Press Reveal to follow each route across the ladder.|The player whose starting line reaches the selected endpoint is chosen.',
  ),
  26: GameGuide(
    '1~100 사이의 숫자가 비밀로 정해져요.|슬라이더에서 숫자를 골라 제출하세요. 틀리면 범위가 업 또는 다운으로 좁혀져요.|숨겨진 숫자를 정확히 맞힌 사람이 승리해요.',
    '1〜100の秘密の数字が決まります。|スライダーで予想。外れると範囲が上下に狭まります。|正確に当てた人が勝ち。',
    'A secret number from 1 to 100 is chosen.|Guess a number with the slider; the remaining range shrinks after a miss.|Whoever guesses the exact number wins.',
  ),
  27: GameGuide(
    '한 사람씩 아래 병뚜껑에서 시작해 목표를 향해 튕겨요.|뚜껑 위에서 손가락을 위로 쓸어 보내세요. 방향·거리·속도가 도착 지점을 정하고 너무 강하면 지나쳐요.|1인 1회 발사하고 목표와 오차가 가장 작은 사람이 승리해요.',
    '1人ずつ下のキャップを目標へ弾きます。|キャップから上方向にフリック。方向・距離・速度で着地点が変わり、強すぎると通過します。|1人1ショットで目標との差が最小の人が勝ち。',
    'Players take turns flicking the cap from the bottom toward the target.|Swipe upward from the cap. Direction, distance and speed determine the landing; too hard can overshoot.|Each player gets one shot. Closest to the target wins.',
  ),
  28: GameGuide(
    '14면 주령구를 굴릴 참가자를 확인해요.|손가락으로 주사위를 튕기면 굴러가며 무작위 면과 가벼운 미션을 공개해요. 간편 굴리기도 가능해요.|미션은 자발적으로 완료하거나 건너뛰세요. 음주나 벌칙은 강제하지 않아요.',
    '14面サイコロを振る人を確認。|指で弾くと転がり、ランダムな面と任意のミッションを公開。簡単操作も可能。|ミッションは自由に実行・パス。飲酒や罰を強制しません。',
    'Check whose turn it is to roll the fourteen-sided die.|Flick it to roll and reveal a random face and a friendly optional challenge; quick roll is available.|Complete it if you want or pass; drinking or penalties are never required.',
  ),
  29: GameGuide(
    '모든 참가자가 자신 이외의 한 명을 선택해요.|모두 선택하면 체인 따라가기를 눌러요. 앱이 임의의 출발점과 이동 횟수를 정해 연결을 따라가요.|마지막에 도착한 사람이 선정돼요.',
    '全員が自分以外の1人を指名。|全員選択後にチェーンをたどります。開始点と移動回数はランダム。|最後に到達した人が選出。',
    'Everyone selects one other player.|After all choices, follow the chain from a random start for a random number of steps.|The final reached player is selected.',
  ),
  30: GameGuide(
    '가상의 컵과 숨겨진 침몰 한계가 정해져요.|컵을 누르는 동안 물이 계속 차오르고 손을 떼면 그 양이 확정돼요.|숨겨진 한계를 넘긴 참가자가 패배해요.',
    '仮想カップに隠れた沈没ラインがあります。|カップを押す間は水が増え続け、指を離して確定。|隠れたラインを超えた人が負け。',
    'A virtual cup has a hidden sinking threshold.|Hold the cup to keep pouring; release to commit the amount.|The player who crosses the hidden threshold loses.',
  ),
  31: GameGuide(
    '차례대로 휴대폰을 받아 자신의 비밀 카드만 확인해요. 한 사람만 제시어를 모릅니다.|제시어를 직접 말하지 않고 60초 동안 힌트를 나누고 토론해요. 다른 사람 몰래 투표하세요.|라이어를 맞히면 시민이 승리, 못 맞히면 라이어가 승리해요. 동점이면 다시 투표해요.',
    '順番に秘密カードを確認。1人だけお題を知りません。|60秒間、答えを直接言わずヒントで話し合い、秘密投票。|ライアーを見つければ市民、違えばライアーが勝利。同票は再投票。',
    'Pass the phone privately; one player does not know the shared word.|Discuss indirect clues for sixty seconds, then vote privately.|The group wins if it identifies the outsider; otherwise the outsider wins. Ties are revoted.',
  ),
  32: GameGuide(
    '모두 비밀 역할을 확인해요. 마피아 한 명과 시민으로 구성돼요.|밤에는 다른 사람들이 보지 않는 상태에서 마피아가 대상 한 명을 선택해요. 낮에는 생존자들이 토론 후 투표해요.|마피아를 탈락시키면 시민 승리, 생존자가 2명 이하가 되면 마피아 승리예요. 동점은 재투표.',
    '秘密カードでマフィア1人と市民に分かれます。|夜は他の人が見ない状態でマフィアが1人選び、昼は生存者が議論して投票。|マフィアを追放すれば市民勝利。生存2人以下でマフィア勝利。同票は再投票。',
    'Privately reveal one mafia member and the citizens.|At night others look away while mafia chooses a target. During the day survivors discuss and vote.|Citizens win if mafia is eliminated; mafia wins with two or fewer survivors. Ties are revoted.',
  ),
  33: GameGuide(
    '각자 비밀 카드에서 자신의 미션을 확인해요.|90초 동안 자유롭게 대화하면서 부담 없는 미션을 시도해요. 다른 사람에게 카드를 보여주지 마세요.|마지막에 각자의 성공 또는 패스를 정직하게 기록해요.',
    '各自で秘密ミッションを確認。|90秒間の自由な会話で気軽なミッションを試します。カードは秘密。|最後に達成またはパスを記録。',
    'Privately reveal your mission card.|During ninety seconds of conversation, try your friendly task without revealing it.|Honestly report success or pass at the end.',
  ),
  34: GameGuide(
    '각자 자신의 금지어 카드를 비밀로 확인해요.|90초 동안 자유롭게 대화하되 자신의 단어를 말하지 않도록 조심하세요.|대화 뒤 금지어를 피했는지 서로 정직하게 판단해 기록해요.',
    '自分のNGワードを秘密で確認。|90秒間会話し、自分の単語を言わないよう注意。|会話後、避けられたか正直に判定します。',
    'Read your own forbidden word privately.|Chat for ninety seconds without using your assigned word.|At the end, honestly report whether you avoided it.',
  ),
  35: GameGuide(
    '첫 사람이 세 문장을 입력해요. 두 개는 사실, 하나는 거짓으로 만들고 거짓 문장을 비밀로 표시해요.|다른 참가자가 차례로 세 문장을 읽고 거짓으로 생각하는 하나를 선택해요.|올바르게 맞힌 사람은 승리, 모두 틀렸다면 첫 사람이 승리해요.',
    '最初の人が真実2つ、嘘1つを書き、嘘を秘密に指定。|他の人が順番に3文を読み、嘘を選択。|正解者が勝利。全員不正解なら出題者が勝ち。',
    'The first player enters two true statements and one lie, marking the lie privately.|Everyone else reads them and secretly guesses which is false.|Correct guessers win; if nobody guesses, the author wins.',
  ),
  36: GameGuide(
    '화면에 긍정적인 질문이 표시돼요. 예: 여행 계획을 잘 세울 사람은?|각자 자기 자신을 제외하고 질문에 가장 어울리는 한 명을 비밀리에 선택해요.|가장 많은 표를 받은 사람이 승리하며 동점은 공동 승리예요. 누구도 비난하지 않아요.',
    '前向きなお題が出ます。例：旅行の計画が得意そうな人は？|自分以外で最も合う1人に秘密投票。|最多票が勝ち、同票は共同勝利。誰も傷つけないよう遊びます。',
    'Read a positive prompt, e.g. who would plan a great trip?|Vote privately for the best-fitting other player.|Most votes wins, ties share the win. Keep it positive.',
  ),
  37: GameGuide(
    '대부분 같은 장소 카드를 받고 한 명은 스파이 카드를 받아요.|장소 이름을 밝히지 않고 서로 질문하며 60초 동안 추리해요. 이후 비밀 투표를 해요.|스파이를 찾으면 시민 승리, 놓치면 스파이 승리예요. 동점이면 다시 투표해요.',
    '多数は同じ場所、1人はスパイ。|場所名を言わず60秒質問し合い、秘密投票。|スパイ発見で市民勝利、逃げ切ればスパイ勝利。同票は再投票。',
    'Most players know a location; one receives a spy card.|Ask questions without naming the place for sixty seconds, then vote privately.|The group wins if it finds the spy; otherwise the spy wins. Ties are revoted.',
  ),
  38: GameGuide(
    '각자 화면에서 자기 질문을 확인하고 짧은 답을 입력해요. 한 사람만 다른 질문을 받아요.|모두의 답을 비교하고 60초 동안 누가 다른 질문을 받았을지 추리해요.|다른 질문을 받은 사람을 맞히면 나머지가 승리, 틀리면 그 사람이 승리해요.',
    '各自の質問に短く答えます。1人だけ別の質問。|全員の答えを比べ、60秒推理して秘密投票。|異なる質問の人を当てれば他の人が勝利。外れればその人が勝利。',
    'Read and answer your private question; one player has a slightly different question.|Compare answers and discuss for sixty seconds before a private vote.|The group wins if it finds the odd question recipient; otherwise that player wins.',
  ),
  39: GameGuide(
    '참가자 순서를 확인해요. 각자는 바로 다음 사람의 선택을 예측해요.|모두 예측한 후 자신의 실제 선택을 비밀로 입력해요.|예측과 다음 사람의 실제 응답이 일치하면 1점. 최고 점수가 승리해요.',
    '参加順を確認し、次の人の選択を予想。|全員予想後に自分の選択を秘密入力。|予想が次の人の答えと一致すれば1点。最高得点が勝ち。',
    'Check the player order and predict the next player’s choice.|Once all predictions are locked, privately choose your own answer.|A matching prediction earns one point. Highest score wins.',
  ),
  40: GameGuide(
    '첫 사람이 비밀 상자의 실제 내용물을 확인해요.|사실대로 말할지 가짜로 설명할지 비밀리에 선택한 다음 소리 내어 설명해요.|나머지 사람들은 사실/거짓을 맞혀요. 정답자가 승리, 모두 틀리면 설명자가 승리해요.',
    '最初の人だけ箱の中身を確認。|本当か嘘かを秘密で選び、声で説明。|他の人は本当・嘘を予想。正解者が勝ち、全員不正解なら説明者が勝ち。',
    'The first player privately checks the object in the box.|Choose truth or bluff, then describe it aloud.|The others guess truth or bluff. Correct guessers win, or the narrator wins if all are wrong.',
  ),
  41: GameGuide(
    '모두 가상 손가락 5개로 시작해요.|조건이 표시되면 해당하는 사람 이름에 체크하고 확정을 눌러요. 체크된 사람만 손가락 하나가 줄어요.|손가락이 0개인 사람이 나오면 종료돼요. 원하면 중간에 결과를 확인할 수도 있어요.',
    '全員5本の指から開始。|お題に当てはまる人にチェックし確定。該当者の指が1本減ります。|0本になった人が出ると終了。途中終了も可能。',
    'Everyone starts with five virtual fingers.|Check players that fit each prompt, then confirm to subtract one finger from them.|The round ends when someone reaches zero; you may also finish early.',
  ),
  42: GameGuide(
    '화면에 두 가지 선택지가 나타나요.|한 사람씩 폰을 넘겨 자기 선택을 비밀로 입력해요.|모두 답하면 서로의 선택을 한꺼번에 공개하고 이유를 이야기해요. 승패는 없어요.',
    '2つの選択肢が表示されます。|1人ずつ秘密で選びます。|全員回答後に一斉公開して理由を話します。勝敗なし。',
    'Read the two options.|Pass the phone and choose privately one player at a time.|Reveal everybody’s answers together and share why. There is no winner or loser.',
  ),
  43: GameGuide(
    '현재 참가자에게 가벼운 대화 질문이 나타나요.|말로 대답하고 완료를 누르거나 부담스러우면 건너뛰세요.|모든 사람이 한 차례씩 진행하면 대화가 종료돼요. 승패는 없어요.',
    '現在の人に気軽な質問が出ます。|口頭で答えて完了、答えたくなければパス。|全員1回で終了。勝敗なし。',
    'A friendly question appears for the current player.|Answer aloud and mark Answered, or pass if you prefer not to answer.|The conversation ends after everyone has a turn. No winner or loser.',
  ),
  44: GameGuide(
    '제시된 카테고리나 노선을 확인해요.|10초 안에 관련 단어를 입력하세요. 이미 사용한 단어는 사용할 수 없어요. 정답은 친구들이 확인해요.|시간 초과나 포기로 패배하고, 중복 없이 20개를 말하면 모두 승리해요.',
    '表示されたジャンルや路線を確認。|10秒以内に関連語を入力。重複不可、正しさは仲間が判定。|時間切れ・ギブアップで負け。20個達成で全員勝利。',
    'Check the displayed route or category.|Enter a unique relevant word within ten seconds; friends judge whether it fits.|Timeout or giving up loses. Twenty unique accepted words earns a shared win.',
  ),
  45: GameGuide(
    '첫 사람은 임의의 단어를 입력해요.|다음 사람은 앞 단어의 마지막 글자로 시작하고 중복되지 않는 단어를 10초 안에 제출해요. 예: 사과→과일.|시간 초과나 포기로 패배, 일본어 단어가 ん/ン으로 끝나도 패배해요. 20개 성공하면 공동 승리예요. 사전 검증은 그룹이 맡아요.',
    '最初の人は自由に単語を入力。|次の人は前の単語の最後の文字から始まる未使用語を10秒以内に入力。|時間切れ・ギブアップ、または「ん・ン」で終わると負け。20個で全員勝利。語の正しさは仲間が判定。',
    'The first player enters any word.|The next must start with the previous word’s last character and be unique, within ten seconds. Example: cat → tree.|Timeout, giving up, or a Japanese word ending in ん/ン loses. Twenty words is a shared win. Friends judge valid words.',
  ),
  46: GameGuide(
    '참가자 순서에 따라 두 팀으로 나뉘어요.|팀당 30초 동안 한 명이 제시어를 말하지 않고 몸짓으로 표현해요. 팀원들이 맞히면 성공, 못 맞히면 패스.|더 많은 제시어를 맞힌 팀이 승리해요.',
    '参加順で2チームに分かれます。|各チーム30秒。1人が言葉を使わずジェスチャーし、正解なら成功、難しければパス。|正解数の多いチームが勝ち。',
    'Players are split into two teams by turn order.|Each team gets thirty seconds. Act without saying the word; mark correct guesses or pass.|The team with more correct guesses wins.',
  ),
  47: GameGuide(
    '같은 두 가지 선택지를 모두에게 보여줘요.|한 명씩 비밀리에 선택하고 모든 사람이 답한 뒤 공개해요.|자신과 같은 선택을 한 다른 참가자 수가 점수예요. 가장 높은 점수가 승리해요.',
    '全員に同じ二択が出ます。|順番に秘密回答し、全員の回答を公開。|同じ答えの他の人数が得点。最高得点が勝ち。',
    'Everyone receives the same two options.|Choose privately and reveal the group’s answers together.|Your score is the number of other players who chose the same answer. Highest wins.',
  ),
  48: GameGuide(
    '첫 참가자가 비밀 제시어를 확인하고 화면에 그림을 그려요.|다음 사람은 그림만 보고 단어를 추측해 입력하고, 그다음 사람은 그 단어만 보고 그려요. 돌아가며 반복해요.|마지막에 전체 그림과 추측을 순서대로 공개해 함께 웃어요. 승패는 없어요.',
    '最初の人が秘密のお題を見て絵を描きます。|次の人は絵だけ見て言葉を予想、さらに次の人はその言葉だけで絵を描きます。|最後に全部を順番に公開。勝敗なし。',
    'The first player draws a private word.|The next sees only the drawing and guesses a word; the following player draws that guess. Alternate until everyone plays.|Reveal every drawing and guess in order. No winner or loser.',
  ),
  49: GameGuide(
    '맞힐 사람이 화면을 보지 않고 다른 참가자에게 보여줘요.|30초 안에 친구들이 말로 힌트를 줘요. 정답 자체는 말하지 마세요. 맞히면 성공을 눌러요.|한 사람씩 도전하고 성공 여부로 순위를 정해요. 패스도 가능해요.',
    '回答者は画面を見ず、他の人に見せます。|30秒以内に答えを直接言わずヒントを出します。正解なら成功。|全員1回、成功数で順位。パスも可能。',
    'The guesser holds the screen toward friends without reading it.|Friends give clues without saying the answer; mark correct within thirty seconds.|Everyone takes a turn. Successful guesses score; passing is allowed.',
  ),
  50: GameGuide(
    '현재 참가자의 주제를 확인해요.|시작 후 5초 안에 주제에 맞는 서로 다른 세 가지를 말하세요. 예: 과일 → 사과·딸기·포도.|친구들이 성공 또는 패스를 판정해요. 모두 도전한 뒤 성공 점수를 비교해요.',
    '現在の人のお題を確認。|開始後5秒以内に異なる3つを言います。例：果物→リンゴ・イチゴ・ブドウ。|仲間が成功かパスを判定。全員挑戦後に得点比較。',
    'Check the current player’s topic.|Name three distinct matching things within five seconds, e.g. fruit → apple, strawberry, grape.|Friends mark success or pass. Compare scores after everyone has played.',
  ),
};
