import '../core/l10n.dart';

/// Each storyboard contains three short, localized captions. The corresponding
/// drawings in TutorialScene are synthetic examples, never live round data.
class TutorialScript {
  const TutorialScript(this.ko, this.ja, this.en);
  final String ko, ja, en;
  List<String> get captions => tx(ko, ja, en).split('|');
}

const tutorialScripts = <int, TutorialScript>{
  1: TutorialScript('33에는 3이 두 개!|박수 2회를 선택해요.|정답! 다음 차례로.', '33には3が2つ！|拍手2回を選ぼう。|正解、次の人へ。', '33 contains two threes!|Choose two claps.|Correct! Next turn.'),
  2: TutorialScript('27부터 내 차례.|28·29·30을 선택해요.|31을 누른 사람이 패배.', '27の次は自分の番。|28・29・30を選ぶ。|31を選んだ人が負け。', 'Your turn after 27.|Choose 28, 29, 30.|The next player takes 31 and loses.'),
  3: TutorialScript('각자 이름 버튼을 찾아요.|한 번씩 눈치껏 터치!|동시 입력 또는 마지막 사람이 패배.', '自分のボタンを確認。|タイミングを見て1回タップ！|同時押し・最後の人が負け。', 'Find your own button.|Tap once at the right moment!|Simultaneous taps or the last player lose.'),
  4: TutorialScript('손을 한 번씩 쌓아요.|각자 두 번씩 완료하면 층 추첨.|뽑힌 층의 손 주인 선정.', '順番に手を重ねる。|2回ずつ積んだら抽選。|選ばれた階の手の持ち主。', 'Stack one hand at a time.|After two each, draw a floor.|The drawn hand’s owner is selected.'),
  5: TutorialScript('가운데는 토끼, 양옆은 당근.|4박자에 맞춰 입 앞 손동작과 당근 동작!|모두 성공이면 다음 차례.', '中央はウサギ、両隣はニンジン。|4拍で口元の手とニンジンの動作！|全員成功なら次へ。', 'Rabbit in the middle, carrots at the sides.|Move hands near the mouth and mime eating for four beats.|Everyone correct? Continue.'),
  6: TutorialScript('지목할 두 사람을 확인.|같은 사람을 가리키면 함께 동작.|친구들과 성공 여부를 판정.', '指名された2人を確認。|同じ人を指したら一緒に動作。|みんなで判定。', 'Check the two called players.|Point at the same person? Gesture together.|Judge the result together.'),
  7: TutorialScript('목표 횟수는 3번.|네 박자 안에 정확히 세 번 터치.|3/3이면 다음 사람!', '目標は3回。|4拍以内に3回タップ。|3/3なら次へ！', 'Target: three taps.|Tap exactly three times in four beats.|3/3 passes the turn!'),
  8: TutorialScript('이름 A, 반복 횟수 2번.|4박자 안에 A, A를 말해요.|친구들이 성공을 판정.', '名前A、2回。|4拍でA、Aと言う。|みんなで成功を判定。', 'Name A, repeat twice.|Say A, A within four beats.|Friends judge the call.'),
  9: TutorialScript('초성 ㄱㄴ을 보고 생각해요.|5초 안에 그네!|친구들이 정답을 판정.', '頭文字「か」を見る。|5秒以内に「かさ」！|みんなで正解を判定。', 'See the letter B.|Say Banana within five seconds!|Friends judge the answer.'),
  10: TutorialScript('0→0→7→빵 순서 확인.|박자에 맞춰 지목하고 반응!|친구들이 실수 여부를 판정.', '0→0→7→反応の順。|リズムに合わせて指名と反応！|みんなで判定。', 'Follow 0→0→7→reaction.|Point and react on the beat!|Friends judge the result.'),
  11: TutorialScript('빨간색일 때는 기다려요.|초록색 순간 터치!|3회 중앙값이 가장 짧으면 승리.', '赤は待つ。|緑になった瞬間タップ！|3回の中央値が最短なら勝ち。', 'Wait while red.|Tap as soon as it turns green!|Lowest median of three trials wins.'),
  12: TutorialScript('5초 준비.|TAP 버튼을 최대한 빠르게!|가장 많은 횟수가 승리.', '5秒の準備。|TAPを連打！|最多タップが勝ち。', 'Get ready for five seconds.|Tap as fast as you can!|Most taps wins.'),
  13: TutorialScript('움직이는 과녁을 찾아요.|과녁을 쫓아 터치!|가장 많은 명중이 승리.', '動く的を探す。|追いかけてタップ！|最多命中が勝ち。', 'Find the moving target.|Chase it and tap!|Most hits wins.'),
  14: TutorialScript('글자는 파랑, 잉크는 빨강.|뜻 대신 글자 색을 선택!|정답 +1, 오답 -1.', '「青」が赤い文字で表示。|意味ではなく文字色を選ぶ！|正解+1、不正解-1。', 'BLUE is printed in red.|Select the ink color, red!|Correct +1, wrong -1.'),
  15: TutorialScript('불빛 다섯 개의 순서를 봐요.|같은 순서로 터치!|맞힌 칸 수가 점수.', '5回の光を覚える。|同じ順でタップ！|正解数が得点。', 'Watch the five flashes.|Tap the same sequence!|Correct sequence length is your score.'),
  16: TutorialScript('시작 후 시간은 숨겨져요.|속으로 5초, STOP!|5초와 오차가 작을수록 승리.', '開始後は時間が見えない。|心の中で5秒、STOP！|5秒との差が小さいほど勝ち。', 'Start the hidden clock.|Count to five in your head, STOP!|Closest to five seconds wins.'),
  17: TutorialScript('스와이프 모드를 선택해요.|좌우로 번갈아 손가락을 튕겨요.|유효한 움직임 수가 점수.', 'フリックモードを選ぶ。|左右交互にフリック！|有効な回数が得点。', 'Choose flick mode.|Alternate left and right flicks!|Valid movements count.'),
  18: TutorialScript('섞인 1~9를 찾아요.|1부터 차례로 터치!|오답은 1초 벌점, 최단 기록 승리.', 'バラバラの1〜9を見る。|1から順にタップ！|ミスは1秒加算、最短勝利。', 'Find the shuffled numbers.|Tap in order from 1!|Wrong taps add one second; fastest wins.'),
  19: TutorialScript('초록 원 하나만 찾아요.|빨간 ×를 피하고 초록 원 터치!|오답은 2점 감점.', '緑の丸を探す。|赤い×を避けて緑をタップ！|ミスは2点減点。', 'Find the green circle.|Tap green, avoid red crosses!|Wrong taps cost two points.'),
  20: TutorialScript('공을 중앙으로 가져와요.|손가락으로 움직여 균형 유지.|중앙에 오래 머무를수록 승리.', 'ボールを中央へ。|指で動かしてバランスを取る。|中央キープ時間が長い人が勝ち。', 'Bring the ball to the middle.|Drag to keep it balanced.|Longest time near the center wins.'),
  21: TutorialScript('모두의 이름이 룰렛에 있어요.|손가락으로 룰렛을 튕겨요.|화살표가 가리킨 이름이 선정.', '全員の名前がルーレットに。|指で弾いて回す。|矢印が指す人が選出。', 'All names are on the wheel.|Flick to spin the wheel.|The pointer selects a name.'),
  22: TutorialScript('폭탄은 언제 터질지 몰라요.|다음 사람에게 계속 전달!|터질 때 가진 사람이 선정.', '爆発までの時間は秘密。|次の人にどんどん渡す！|爆発時の持ち主が選出。', 'The bomb timer is hidden.|Keep passing it to the next player!|The holder when it pops is selected.'),
  23: TutorialScript('16개 스위치 중 숨은 꽝 하나.|안전한 칸이면 다음 차례.|꽝을 누른 사람이 선정.', '16個にハズレが1つ。|安全なボタンなら次へ。|ハズレを押した人が選出。', 'One trap in sixteen switches.|Safe switch? Next turn.|The trap finder is selected.'),
  24: TutorialScript('두 명 이상 손가락을 올려요.|손가락을 유지하면 한 곳이 빛나요.|빛난 손가락의 주인 확인.', '2人以上が指を置く。|そのまま待つと1本が光る。|光った指の持ち主を確認。', 'Two or more fingers on screen.|Hold until one lights up.|Confirm the selected finger’s owner.'),
  25: TutorialScript('출발점과 무작위 사다리.|가로선이 나오면 옆으로 이동.|선택된 도착점과 연결된 사람 선정.', '出発点とランダムなはしご。|横線で隣の線へ移動。|選ばれたゴールにつながる人。', 'Start at the top of a random ladder.|Follow the crossbars sideways.|The chosen endpoint selects its player.'),
  26: TutorialScript('1~100 중 비밀 숫자.|30을 제출했더니 UP!|범위를 좁혀 정답 42를 맞혀요.', '1〜100の秘密の数字。|30を選んだらUP！|範囲を絞り42を当てよう。', 'Secret number from 1 to 100.|Guess 30 and get UP!|Narrow the range and guess 42.'),
  27: TutorialScript('병뚜껑에서 목표 방향을 잡아요.|손가락을 위로 튕겨 날려요.|목표에 가장 가까운 착지가 승리.', 'キャップから目標を狙う。|上にフリックして飛ばす。|目標に最も近い着地が勝ち。', 'Aim from the cap toward the target.|Flick upward to launch.|Closest landing wins.'),
  28: TutorialScript('14면 주령구를 준비해요.|손가락으로 튕겨 굴려요.|나온 미션은 선택적으로 진행.', '14面サイコロを準備。|指で弾いて転がす。|出たミッションは任意。', 'Get ready to roll the 14-sided die.|Flick to roll it.|The revealed challenge is optional.'),
  29: TutorialScript('모두 다른 사람 한 명을 선택.|무작위 출발점부터 연결을 따라가요.|마지막에 도착한 사람이 선정.', '各自が他の1人を選ぶ。|ランダムな開始点からたどる。|最後に到達した人が選出。', 'Each person selects another player.|Follow links from a random start.|The last reached player is selected.'),
  30: TutorialScript('컵의 침몰 한계는 비밀.|길게 눌러 물을 붓고 손을 떼요.|숨은 한계를 넘기면 패배.', '沈没ラインは秘密。|長押しで注ぎ、離して確定。|隠れた限界を超えると負け。', 'The sinking threshold is hidden.|Hold to pour, release to commit.|Cross the hidden limit and lose.'),
  31: TutorialScript('비밀 카드: 한 명만 단어를 몰라요.|단어를 직접 말하지 않고 힌트 교환.|라이어를 투표로 찾으면 시민 승리.', '秘密カード：1人だけお題を知らない。|答えを言わずヒント交換。|投票でライアーを見つければ勝ち。', 'One private card has no word.|Exchange clues without saying the word.|Find the liar by vote to win.'),
  32: TutorialScript('비밀 역할 한 장씩 확인.|밤에 마피아 선택, 낮에 토론과 투표.|마피아 탈락이면 시민 승리.', '秘密の役割を確認。|夜はマフィア、昼は議論と投票。|マフィア追放で市民勝利。', 'Privately check your role.|Mafia chooses at night; discuss and vote by day.|Eliminate mafia to win as citizens.'),
  33: TutorialScript('자기 미션만 비밀로 확인.|대화 속에서 자연스럽게 미션 수행.|성공 또는 패스를 기록.', '自分の秘密ミッションを確認。|会話の中でミッションに挑戦。|成功またはパスを記録。', 'Read your private mission.|Try it naturally during conversation.|Record success or pass.'),
  34: TutorialScript('자신의 금지어를 확인.|대화 중 그 단어를 피해요.|피했는지 정직하게 기록.', '自分のNGワードを確認。|会話でその言葉を避ける。|避けられたか正直に記録。', 'Read your forbidden word.|Avoid it in conversation.|Honestly record whether you did.'),
  35: TutorialScript('사실 2개와 거짓 1개 작성.|나머지는 거짓이라고 생각하는 문장 선택.|정답자가 승리.', '真実2つと嘘1つを書く。|他の人は嘘だと思う文を選ぶ。|正解者が勝ち。', 'Write two truths and one lie.|Others pick the suspected lie.|Correct guessers win.'),
  36: TutorialScript('긍정적인 질문을 읽어요.|자신을 제외하고 비밀 투표.|가장 많은 표를 받은 사람이 승리.', '前向きな質問を読む。|自分以外に秘密投票。|最多票の人が勝ち。', 'Read a positive prompt.|Vote privately for someone else.|Most votes wins.'),
  37: TutorialScript('한 명만 장소를 모르는 스파이.|장소 이름 없이 서로 질문.|투표로 스파이를 찾으면 승리.', '1人だけ場所を知らないスパイ。|場所名を言わず質問。|投票でスパイを発見すれば勝ち。', 'One spy does not know the place.|Ask questions without naming it.|Find the spy by vote to win.'),
  38: TutorialScript('한 명만 다른 질문을 받아요.|답을 모두 공개하고 비교해요.|다른 질문을 받은 사람을 투표.', '1人だけ違う質問。|回答を公開して比較。|違う質問の人に投票。', 'One player gets a different question.|Reveal and compare answers.|Vote for the odd question recipient.'),
  39: TutorialScript('다음 사람의 선택을 예측.|모두 자신의 실제 선택을 비밀 입력.|예측과 실제가 같으면 +1.', '次の人の選択を予想。|全員が実際の選択を秘密入力。|予想が一致すれば+1。', 'Predict the next person’s choice.|Everyone privately enters their own choice.|Matching prediction earns +1.'),
  40: TutorialScript('첫 사람만 상자 속 물건 확인.|사실 또는 거짓으로 말해요.|친구들이 사실인지 맞혀요.', '最初の人だけ中身を見る。|本当または嘘で説明。|仲間が真偽を当てる。', 'Only the narrator sees the object.|Describe truthfully or bluff.|Friends guess truth or lie.'),
  41: TutorialScript('모두 손가락 5개로 시작.|질문에 해당하는 사람을 체크.|체크된 사람만 하나 줄어요.', '全員5本から開始。|お題に合う人をチェック。|該当する人だけ1本減る。', 'Everyone starts with five fingers.|Check players who match the prompt.|Only checked players lose one finger.'),
  42: TutorialScript('두 선택지를 확인.|한 명씩 비밀 선택.|동시에 공개! 승패는 없어요.', '2つの選択肢を確認。|1人ずつ秘密回答。|一斉公開！勝敗なし。', 'Read the two options.|Choose privately, one at a time.|Reveal together! No winners or losers.'),
  43: TutorialScript('가벼운 질문을 확인.|답하거나 부담되면 패스.|한 바퀴 돌면 대화 완료.', '気軽な質問を確認。|答えるかパス。|全員1回で終了。', 'Read a friendly question.|Answer, or pass if uncomfortable.|Everyone takes one turn.'),
  44: TutorialScript('카테고리: 과일.|10초 내 사용하지 않은 단어 입력.|20개 성공하면 공동 승리.', 'ジャンル：果物。|10秒以内に未使用の言葉。|20個で全員勝利。', 'Category: fruit.|Enter an unused word within ten seconds.|Twenty accepted words: all win.'),
  45: TutorialScript('첫 단어 사과.|마지막 글자 과로 시작: 과일.|10초 내 중복 없이 이어가요.', '最初の言葉は「ねこ」。|最後の文字「こ」から「こま」。|10秒以内、重複なし。', 'First word: cat.|Last letter T → tree.|Continue within ten seconds, no repeats.'),
  46: TutorialScript('두 팀으로 나눠요.|30초 동안 말 없이 몸짓으로 표현.|더 많이 맞힌 팀이 승리.', '2チームに分かれる。|30秒で言葉なしのジェスチャー。|正解数の多いチームが勝ち。', 'Split into two teams.|Act it out silently for thirty seconds.|Most correct guesses wins.'),
  47: TutorialScript('모두에게 같은 두 선택지.|각자 비밀로 하나를 선택.|같은 답을 고른 다른 사람 수가 점수.', '全員に同じ二択。|各自で秘密回答。|同じ答えの他の人数が得点。', 'Everyone gets the same two options.|Choose privately.|Score one for each other matching answer.'),
  48: TutorialScript('첫 사람은 비밀 단어를 그림으로.|다음 사람은 그림만 보고 단어 추측.|마지막에 전체 그림과 추측 공개.', '最初の人は秘密のお題を絵に。|次の人は絵だけで言葉を予想。|最後に全て公開。', 'First player draws a private word.|Next player guesses from the drawing alone.|Reveal the whole chain at the end.'),
  49: TutorialScript('맞힐 사람은 화면을 보지 않아요.|친구들이 정답 없이 힌트를 말해요.|30초 내 맞히면 성공.', '回答者は画面を見ない。|仲間が答えを言わずヒント。|30秒以内に正解なら成功。', 'The guesser does not look at the screen.|Friends give clues, not the answer.|Guess in thirty seconds to succeed.'),
  50: TutorialScript('주제: 과일.|5초 내 다른 과일 세 개 말하기!|친구들이 성공 또는 패스를 판정.', 'お題：果物。|5秒で違う果物を3つ！|仲間が成功またはパスを判定。', 'Topic: fruit.|Name three different fruits in five seconds!|Friends judge success or pass.'),
};

class TutorialTimeline {
  const TutorialTimeline(this.fraction);
  final double fraction;
  static const duration = Duration(seconds: 15);
  int get chapter => (fraction.clamp(0.0, 1.0) * 3).floor().clamp(0, 2).toInt();
  double get progress => (fraction.clamp(0.0, 1.0) * 3 - chapter).clamp(0.0, 1.0).toDouble();
}
