import 'dart:math';
import 'package:characters/characters.dart';
import '../domain/game.dart';
import '../domain/catalog.dart';

typedef Packet = Map<String, dynamic>;
final _roomClock=Stopwatch()..start();
int monotonicRoomMillis()=>_roomClock.elapsedMilliseconds+1;
List<String> l(String ko, String ja, String en) => [ko,ja,en];
const okLabel = ['성공','成功','Success'];
const passLabel = ['패스','パス','Pass'];
const submitLabel = ['확정','確定','Submit'];
const nextLabel = ['다음','次へ','Next'];
const readyLabel = ['준비','準備','Ready'];

/// Host-owned rule engine. It emits a different projection for each player,
/// so role cards, unrevealed answers and hidden thresholds never broadcast.
class PartyRound {
  PartyRound(this.gameId, this.players, {Random? random, int Function()? now})
      : rng=random??Random(), now=now??monotonicRoomMillis {
    final game=games.firstWhere((g)=>g.id==gameId);
    if (!game.supports(players.length)) throw ArgumentError('player_count');
    if (players.map((p)=>p.id).toSet().length != players.length) {
      throw ArgumentError('duplicate_player_id');
    }
    _init();
  }
  final int gameId;
  final List<Player> players;
  final Random rng;
  final int Function() now;
  final Map<int,num> scores={};
  final Map<int,dynamic> private={};
  final Map<int,dynamic> choices={};
  final Map<int,dynamic> predictions={};
  final Set<int> done={};
  final List<int> stack=[];
  final List<String> words=[];
  final List<Packet> relay=[];
  final List<int> alive=[];
  List<int> numbers=[];
  int turn=0, phase=0, count=0, secret=0, step=0, target=0, total=0;
  int deadline=0, startedAt=0, pausedAt=0;
  int? tapAt, lastTap;
  int? selected;
  String stage='play';
  GameResult? result;
  String? text;
  String? text2;
  dynamic drawing;
  bool paused=false;
  int get host=>players.first.id;
  int get active=>players[turn%players.length].id;
  List<int> get ids=>players.map((p)=>p.id).toList();
  List<String> get names=>players.map((p)=>p.name).toList();
  String name(int id)=>players.firstWhere((p)=>p.id==id).name;
  int get remaining=>deadline==0?0:max(0,deadline-(paused?pausedAt:now()));
  bool get localSkill=>(gameId>=11&&gameId<=20)||gameId==27;
  bool get turnGame=>[1,2,4,7,22,23,26,28,30,33,34,43,44,45,48,49,50].contains(gameId);
  static const gameIds={1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50};
  static const fruits=['🍎','🍓','🍇','🍌','🍉','🍊'];
  static const prompts=[
    ['가장 좋아하는 계절은?','好きな季節は？','Favorite season?'],
    ['가고 싶은 여행지는?','行きたい旅先は？','Dream destination?'],
    ['오늘 가장 좋았던 일은?','今日一番良かったことは？','Best thing today?'],
    ['좋아하는 취미는?','好きな趣味は？','Favorite hobby?'],
  ];
  static const fingerPrompts=[
    ['오늘 커피를 마셨다','今日はコーヒーを飲んだ','I drank coffee today'],
    ['반려동물을 키운 적이 있다','ペットを飼ったことがある','I have had a pet'],
    ['아침에 알람을 두 번 이상 맞춘다','朝アラームを2回以上かける','I set at least two alarms'],
    ['매운 음식을 좋아한다','辛いものが好き','I like spicy food'],
    ['길을 잃은 적이 있다','道に迷ったことがある','I have gotten lost'],
    ['노래방에서 노래를 부른 적이 있다','カラオケで歌ったことがある','I have sung karaoke'],
  ];
  static const missions=[
    ['친구에게 칭찬하기','友達をほめる','Give a compliment'],
    ['재미있는 이야기를 하나 하기','面白い話をする','Tell a funny story'],
    ['다른 사람에게 질문하기','誰かに質問する','Ask someone a question'],
    ['모두에게 하이파이브 제안','ハイタッチを提案','Suggest a high five'],
  ];
  void _clock(int seconds){deadline=now()+seconds*1000;}
  void _phase(String value,{int seconds=0}) {
    stage=value; phase++; deadline=0;
    if(seconds>0)_clock(seconds);
  }
  void _next({int seconds=0}) {turn=(turn+1)%players.length; _phase(stage,seconds:seconds);}
  void _rank({bool lower=false})=>finish(GameResult.ranked(scores,lowerWins:lower));
  void finish(GameResult r){if(result!=null)return;result=r;paused=false;_phase('result');}
  void lose(int id)=>finish(GameResult.loser(id,players));
  void pause(){if(paused||result!=null)return; paused=true; pausedAt=now();}
  void resume(){if(!paused)return; if(deadline!=0)deadline+=now()-pausedAt; paused=false;}
  void _init() {
    alive.addAll(ids);
    if(localSkill){_phase('skill');return;}
    switch(gameId){
      case 1:count=1;_clock(5);break;
      case 2:count=1;break;
      case 3:_phase('nunchi',seconds:30);break;
      case 4:break;
      case 5:case 6:case 8:case 9:case 10:
        target=ids[rng.nextInt(ids.length)];count=1;_phase('rhythm',seconds:5);break;
      case 7:target=1;_phase('beatReady');break;
      case 21:case 25:_phase('draw');break;
      case 22:secret=9+rng.nextInt(15);_phase('bombReady');break;
      case 23:secret=rng.nextInt(16);break;
      case 24:_phase('finger');break;
      case 26:secret=1+rng.nextInt(100);count=1;total=100;break;
      case 28:_phase('roll');break;
      case 29:_phase('chain');break;
      case 30:secret=65+rng.nextInt(31);break;
      case 31:case 37:case 38:
        secret=ids[rng.nextInt(ids.length)];
        final word=fruits[rng.nextInt(fruits.length)];
        for(final id in ids) {
          private[id]=gameId==38?(id==secret?prompts[1]:prompts[0]):
            id==secret?l('비밀 역할','秘密の役','Secret role'):
            gameId==37?l('도서관','図書館','Library'):[word,word,word];
        }
        _phase(gameId==38?'answer':'secrets');break;
      case 32:
        secret=ids[rng.nextInt(ids.length)];
        for(final id in ids) private[id]=id==secret?l('마피아','マフィア','Mafia'):l('시민','市民','Citizen');
        _phase('secrets');break;
      case 33:case 34:
        for(final id in ids)private[id]=gameId==33?missions[rng.nextInt(missions.length)]:
          [l('진짜','本当','Really'),l('좋아','好き','Like'),l('오늘','今日','Today'),l('친구','友達','Friend')][rng.nextInt(4)];
        _phase('secrets');break;
      case 35:_phase('writeTruth');break;
      case 36:_phase('vote');break;
      case 39:_phase('predict');break;
      case 40:
        private[host]=[fruits[rng.nextInt(fruits.length)],'',''];
        private[host]=List<String>.filled(3,(private[host] as List)[0] as String);
        _phase('bluff');break;
      case 41:for(final id in ids)scores[id]=5;_phase('fingers');break;
      case 42:case 47:_phase('choose');break;
      case 43:_phase('question');break;
      case 44:case 45:_phase('word',seconds:10);break;
      case 46:_phase('charadeReady');break;
      case 48:
        text=fruits[rng.nextInt(fruits.length)];_phase('drawRelay');break;
      case 49:
        text=fruits[rng.nextInt(fruits.length)];_phase('headsReady');break;
      case 50:_phase('fiveReady');break;
      default:break;
    }
  }

  Packet button(String action,List<String> label,[dynamic value])=>{'action':action,'label':label,'value':value};
  List<Packet> votes(int id,{bool self=false,Iterable<int>? pool})=>[
    for(final p in players)
      if((self||p.id!=id)&&(pool==null||pool.contains(p.id)))
        button('vote',[p.name,p.name,p.name],p.id)
  ];
  List<Packet> binary()=>[button('choice',l('A','A','A'),0),button('choice',l('B','B','B'),1)];
  List<String> get choicePrompt=>l('바다 🏖️ vs 산 ⛰️','海 🏖️ vs 山 ⛰️','Beach 🏖️ vs mountain ⛰️');
  bool get isTimed=>deadline!=0;
  Packet viewFor(int id) {
    final buttons=<Packet>[];
    dynamic message=l('다른 참가자를 기다려요','他の参加者を待っています','Waiting for other players');
    dynamic personal;
    dynamic input;
    dynamic board;
    if(result!=null){
      return {'game':gameId,'stage':stage,'phase':phase,'remaining':0,'result':{
        'winners':result!.winners.toList(),'losers':result!.losers.toList(),
        'scores':result!.scores.map((k,v)=>MapEntry('$k',v)), 'note':result!.note,
        'skipped':result!.skipped},'buttons':buttons};
    }
    if(localSkill) return {'game':gameId,'stage':stage,'phase':phase,'paused':paused,'complete':done.contains(id),'buttons':buttons};
    switch(gameId){
      case 1:
        message=['$count','$count','$count'];
        if(id==active)for(var n=0;n<=3;n++)buttons.add(button('clap',n==0?l('숫자 말하기','数字','Say number'):['👏 × $n','👏 × $n','👏 × $n'],n));
        break;
      case 2:
        message=['${count-1} / 31','${count-1} / 31','${count-1} / 31'];
        if(id==active)for(var n=1;n<=3&&count+n-1<=31;n++){final s=List.generate(n,(i)=>'${count+i}').join(' · ');buttons.add(button('add',[s,s,s],n));}
        break;
      case 3:
        message=l('각자 한 번만 터치!','1人1回タップ！','Tap once!');
        if(!done.contains(id))buttons.add(button('tap',l('터치!','タップ！','TAP!')));
        break;
      case 4:
        message=l('손을 두 번씩 쌓아요','手を2回ずつ重ねよう','Stack two hands each');
        board={'kind':'stack','cells':stack.map(name).toList()};
        if(id==active)buttons.add(button('stack',l('손 올리기','手を重ねる','Stack hand')));
        break;
      case 5:case 6:case 8:case 9:case 10:
        final who=name(target);
        message=gameId==5?l('$who 토끼! 양옆은 당근','$who ウサギ！両隣はニンジン','$who is rabbit; neighbors are carrots'):
          gameId==6?l('$who와 다음 사람: 상대를 가리켜요','$who と次の人：誰かを指す','$who and next player: point at someone'):
          gameId==8?l('$who × ${1+count%4} 말하기','$who × ${1+count%4}回','$who × ${1+count%4} calls'):
          gameId==9?l('ㄱㄴ · 5초 안에 단어','「か」から始まる言葉','Say a word starting with B'):
          l('0 → 0 → 7 → 반응','0 → 0 → 7 → 反応','0 → 0 → 7 → react');
        if(id==host&&stage=='judge'){buttons.add(button('judgeOk',okLabel));for(final p in players)buttons.add(button('judgeFail',l('${p.name} 실수','${p.name} ミス','${p.name} missed'),p.id));}
        break;
      case 7:
        message=l('목표 $target회 · 현재 $count','目標 $target 回 · 現在 $count','Target $target · count $count');
        if(id==active)buttons.add(button(stage=='beatReady'?'begin':'tap',stage=='beatReady'?readyLabel:l('TAP','TAP','TAP')));
        break;
      case 21:
        message=l('룰렛으로 한 명을 선택','ルーレットで1人を選ぶ','Spin to select a player');
        if(id==host)buttons.add(button('draw',l('룰렛 돌리기','回す','Spin')));
        break;
      case 22:
        message=stage=='bombReady'?l('폭탄 타이머는 비밀','爆弾の時間は秘密','The timer is hidden'):l('${name(active)}에게 폭탄!','${name(active)} が爆弾！','${name(active)} holds the bomb!');
        if(stage=='bombReady'&&id==host)buttons.add(button('begin',readyLabel));
        if(stage=='bomb'&&id==active)buttons.add(button('passBomb',l('💣 전달','💣 渡す','💣 Pass')));
        break;
      case 23:
        message=l('숨은 꽝을 피해요','ハズレを避けよう','Avoid the trap');
        board={'kind':'switch','cells':List.generate(16,(i)=>stack.contains(i)?'✓':'${i+1}')};
        if(id==active)for(var i=0;i<16;i++)if(!stack.contains(i))buttons.add(button('switch',['${i+1}','${i+1}','${i+1}'],i));
        break;
      case 24:
        message=l('모두 자기 화면을 눌러 준비','各自でタップして準備','Each player taps to join the draw');
        if(!done.contains(id))buttons.add(button('ready',readyLabel));
        if(id==host&&done.length>=2)buttons.add(button('draw',l('추첨','抽選','Draw')));
        break;
      case 25:
        message=l('무작위 사다리 도착점','ランダムなはしごのゴール','Random ladder endpoint');
        if(id==host)buttons.add(button('draw',l('사다리 공개','はしごを見る','Reveal ladder')));
        break;
      case 26:
        message=l('$count ~ $total 숫자 맞히기','$count〜$total の数字を当てる','Guess between $count and $total');
        if(id==active)input={'action':'guess','kind':'number','min':count,'max':total};
        break;
      case 28:
        message=stage=='roll'?l('14면 주령구를 굴려요','14面サイコロ','Roll the 14-sided die'):missions[(target-1)%missions.length];
        if(id==host)buttons.add(button(stage=='roll'?'roll':'finish',stage=='roll'?l('🎲 굴리기','🎲 振る','🎲 Roll'):passLabel));
        board={'kind':'die','value':target};
        break;
      case 29:
        message=l('자신 이외 한 사람 선택','自分以外の1人を選ぶ','Select one other player');
        if(!choices.containsKey(id))buttons.addAll(votes(id));
        break;
      case 30:
        message=l('가상 컵 $total ml','仮想カップ $total ml','Virtual cup $total ml');
        board={'kind':'cup','value':total};
        if(id==active)input={'action':'pour','kind':'pour'};
        break;
      case 31:case 32:case 37:case 38:
        personal=private[id];
        if(gameId==32&&stage!='secrets')board={'kind':'alive','cells':ids.map((p)=>'${name(p)}: ${alive.contains(p)?"✓":"✕"}').toList()};
        if(stage=='secrets'){
          if(!done.contains(id))buttons.add(button('ready',readyLabel));
          message=l('자신의 비밀 카드만 확인','自分の秘密カードだけ確認','Read your own private card');
        } else if(stage=='answer') {
          message=l('질문에 짧게 답해요','質問に短く回答','Answer your private question');
          if(!choices.containsKey(id))input={'action':'answer','kind':'text'};
        } else if(stage=='night'){
          if(id==secret)buttons.addAll(votes(id,pool:alive));
          message=l('밤 · 마피아가 선택','夜・マフィアが選ぶ','Night · mafia chooses');
        } else if(stage=='discussion'){
          message=l('힌트와 답을 나누고 추리','ヒントを話して推理','Discuss clues and answers');
          if(gameId==38)board={'kind':'answers','cells':ids.map((p)=>'${name(p)}: ${predictions[p]??""}').toList()};
          if(id==host)buttons.add(button('voteStart',l('투표 시작','投票開始','Start vote')));
        } else if(stage=='vote'){
          message=l('비밀 투표','秘密投票','Private vote');
          if(!choices.containsKey(id)&&(gameId!=32||alive.contains(id)))buttons.addAll(votes(id,pool:gameId==32?alive:null));
        }
        break;
      case 33:case 34:
        personal=private[id];
        if(stage=='secrets'){message=l('나만 보는 비밀 카드','自分だけの秘密カード','Your private card');if(!done.contains(id))buttons.add(button('ready',readyLabel));}
        else if(stage=='discussion'){message=l('대화하면서 미션 수행','会話しながらミッション','Chat and try the mission');if(id==host)buttons.add(button('next',nextLabel));}
        else {message=l('정직하게 성공 여부 선택','正直に達成を記録','Honestly record your result');if(!choices.containsKey(id)){buttons.add(button('choice',okLabel,1));buttons.add(button('choice',passLabel,0));}}
        break;
      case 35:
        if(stage=='writeTruth'){
          message=l('사실 두 개, 거짓 하나를 한 줄씩 입력','真実2つ、嘘1つを1行ずつ入力','Enter two truths and one lie, one per line');
          if(id==host)input={'action':'truth','kind':'multiline'};
        }else if(stage=='markLie'){
          if(id==host)for(var i=0;i<3;i++)buttons.add(button('lie',[words[i],words[i],words[i]],i));
          message=l('출제자가 거짓 문장 지정','出題者が嘘を選択','Author secretly marks the lie');
        }else{
          message=l('거짓 문장을 선택','嘘の文を選択','Guess the lie');
          if(id!=host&&!choices.containsKey(id))for(var i=0;i<3;i++)buttons.add(button('choice',[words[i],words[i],words[i]],i));
        }
        break;
      case 36:message=l('여행 계획을 가장 잘 세울 사람은?','旅行計画が得意な人は？','Who plans the best trip?');
        if(!choices.containsKey(id))buttons.addAll(votes(id));break;
      case 39:
        message=stage=='predict'?l('다음 사람의 선택을 예측','次の人の選択を予想','Predict the next person’s choice'):choicePrompt;
        if(!choices.containsKey(id))buttons.addAll(binary());
        break;
      case 40:
        if(stage=='bluff'){
          if(id==host){personal=private[host];buttons.add(button('choice',l('사실','本当','Truth'),0));buttons.add(button('choice',l('거짓','嘘','Bluff'),1));}
          message=l('출제자가 혼자 물건 확인','出題者だけ中身を見る','Narrator sees the secret object');
        } else {
          message=l('출제자의 설명은 사실일까요?','説明は本当？','Is the description truthful?');
          if(id!=host&&!choices.containsKey(id)){buttons.add(button('choice',l('사실','本当','Truth'),0));buttons.add(button('choice',l('거짓','嘘','Bluff'),1));}
        }
        break;
      case 41:
        message=fingerPrompts[step%fingerPrompts.length];
        board={'kind':'fingers','cells':ids.map((p)=>'${name(p)}: ${scores[p]}').toList()};
        if(!choices.containsKey(id)){buttons.add(button('choice',l('해당됨','当てはまる','Applies'),1));buttons.add(button('choice',l('해당 없음','当てはまらない','Not me'),0));}
        break;
      case 42:case 47:
        message=choicePrompt;
        if(!choices.containsKey(id))buttons.addAll(binary());
        break;
      case 43:
        message=prompts[turn%prompts.length];
        if(id==active){buttons.add(button('next',okLabel));buttons.add(button('next',passLabel));}
        break;
      case 44:case 45:
        message=gameId==44?l('과일 · 중복 금지','果物・重複なし','Fruit · no repeats'):
          words.isEmpty?l('첫 단어','最初の言葉','First word'):[words.last,words.last,words.last];
        if(gameId==44&&stage=='wordJudge'){
          message=[text??'',text??'',text??''];
          if(id==host){buttons.add(button('wordOk',okLabel));buttons.add(button('wordFail',l('인정하지 않음','認めない','Reject word')));}
        }else if(id==active)input={'action':'word','kind':'text'};
        board={'kind':'words','cells':words};
        break;
      case 46:
        message=l('팀 ${turn+1} · 몸짓으로 맞히기','チーム ${turn+1}・ジェスチャー','Team ${turn+1} · act without speaking');
        if(id==ids[turn])personal=List.filled(3,fruits[count%fruits.length]);
        if(id==ids[turn]){if(stage=='charadeReady')buttons.add(button('begin',readyLabel));else{buttons.add(button('correct',okLabel));buttons.add(button('passWord',passLabel));}}
        break;
      case 48:
        message=l('그림 전달 릴레이','お絵描きリレー','Drawing relay');
        if(id==active){if(stage=='drawRelay'){personal=[text??'?',text??'?',text??'?'];input={'action':'drawRelay','kind':'draw'};}
          else {board={'kind':'drawing','points':drawing};input={'action':'guessRelay','kind':'text'};}}
        break;
      case 49:
        message=l('${name(active)}가 맞힐 차례','${name(active)} が答える','${name(active)} guesses');
        if(id!=active)personal=[text??'?',text??'?',text??'?'];
        if(id==active){if(stage=='headsReady')buttons.add(button('begin',readyLabel));else{buttons.add(button('correct',okLabel));buttons.add(button('passWord',passLabel));}}
        break;
      case 50:
        message=l('5초 안에 과일 3개 말하기','5秒で果物3つ','Name three fruits in five seconds');
        if(stage=='fiveReady'&&id==active)buttons.add(button('begin',readyLabel));
        if(stage=='fiveJudge'&&id==host){buttons.add(button('correct',okLabel));buttons.add(button('passWord',passLabel));}
        break;
    }
    return {'game':gameId,'stage':stage,'phase':phase,'message':message,
      if(personal!=null)'private':personal,if(input!=null)'input':input,
      if(board!=null)'board':board,'buttons':paused?[]:buttons,
      'active':active,'paused':paused,'remaining':gameId==22?0:remaining,
      'done':done.length,'count':players.length};
  }

  /// Every action is checked against the recipient's projection. Attackers
  /// cannot select another player ID or invoke a private action by guessing it.
  bool act(int id,int actionPhase,String action,dynamic value){
    if(paused||result!=null||actionPhase!=phase||!ids.contains(id))return false;
    tick(); if(result!=null||phase!=actionPhase)return false;
    if(localSkill){
      if(action!='skillScore'||done.contains(id)||!validSkillScore(gameId,value))return false;
      scores[id]=value as num;done.add(id);if(done.length==ids.length)_rank(lower:[11,16,18,27].contains(gameId));return true;
    }
    final view=viewFor(id);
    final allowed=(view['buttons'] as List).any((b)=>b['action']==action&&b['value']==value&&(b['value'] is! int||value is int));
    if(!allowed&&(view['input'] is! Map||view['input']['action']!=action))return false;
    switch(gameId){
      case 1:
        if(value!=clapCount(count))lose(id);else if(count>=99)finish(GameResult(winners:ids));else{count++;_next(seconds:5);}break;
      case 2:count+=(value as int);if(count>31)lose(id);else _next();break;
      case 3:
        final stamp=now();
        if(lastTap!=null&&tapAt!=null&&stamp-tapAt!<=180){finish(GameResult(losers:[lastTap!,id],winners:ids.where((p)=>p!=id&&p!=lastTap)));break;}
        done.add(id);tapAt=stamp;lastTap=id;
        if(done.length>=ids.length-1){deadline=min(deadline,stamp+181);}
        break;
      case 4:stack.add(id);if(stack.length==ids.length*2)lose(stack[rng.nextInt(stack.length)]);else _next();break;
      case 5:case 6:case 8:case 9:case 10:
        if(action=='judgeFail'){lose(value as int);}else if(++count>=13){finish(GameResult(winners:ids));}else{target=ids[rng.nextInt(ids.length)];_phase('rhythm',seconds:5);}break;
      case 7:
        if(action=='begin'){count=0;_phase('beat',seconds:4);}else if(++count>target){lose(id);}break;
      case 21:lose(ids[rng.nextInt(ids.length)]);break;
      case 22:
        if(action=='begin'){startedAt=now();_phase('bomb',seconds:secret);}else{turn=(turn+1)%ids.length;phase++;}break;
      case 23:
        if(value==secret)lose(id);else{stack.add(value as int);_next();}break;
      case 24:if(action=='ready')done.add(id);else lose(done.elementAt(rng.nextInt(done.length)));break;
      case 25:
        // Shuffle a deterministic mapping by adjacent crossbars.
        final lanes=[...ids];for(var i=0;i<ids.length*3;i++){final j=rng.nextInt(ids.length-1);final p=lanes[j];lanes[j]=lanes[j+1];lanes[j+1]=p;}
        final finishLane=rng.nextInt(lanes.length);lose(lanes[finishLane]);break;
      case 26:
        final n=value is int?value:int.tryParse('$value');
        if(n==null||n<count||n>total)return false;
        if(n==secret)finish(GameResult(winners:[id]));else{if(n<secret)count=n+1;else total=n-1;_next();}break;
      case 28:if(action=='roll'){target=1+rng.nextInt(14);_phase('mission');}else finish(GameResult());break;
      case 29:
        choices[id]=value;
        if(choices.length==ids.length){var p=ids[rng.nextInt(ids.length)];final hops=3+rng.nextInt(8);for(var i=0;i<hops;i++)p=choices[p] as int;lose(p);}break;
      case 30:
        if(value is! int||value<3||value>100)return false;
        total+=value;if(total>=secret)lose(id);else _next();break;
      case 31:case 32:case 37:case 38:
        if(action=='ready'){
          done.add(id);
          if(done.length==ids.length){done.clear();_phase(gameId==32?'night':'discussion',seconds:gameId==32?0:60);}
        }else if(action=='answer'){
          if(!_validText(value))return false;choices[id]=value.trim();
          if(choices.length==ids.length){predictions.addAll(choices);choices.clear();_phase('discussion',seconds:60);}
        }else if(stage=='night'){
          alive.remove(value as int); if(alive.length<=2){finish(GameResult(winners:[secret],losers:ids.where((p)=>p!=secret)));}else{_phase('discussion',seconds:60);}
        }else if(action=='voteStart'){choices.clear();_phase('vote');}
        else{
          choices[id]=value;
          if(choices.length==(gameId==32?alive.length:ids.length))_deductionVote();
        }break;
      case 33:case 34:
        if(action=='ready'){done.add(id);if(done.length==ids.length){done.clear();_phase('discussion',seconds:90);}}
        else if(action=='next')_phase('report');
        else {choices[id]=value;if(choices.length==ids.length){for(final p in ids)scores[p]=choices[p] as int;finish(GameResult(scores:scores,winners:ids.where((p)=>scores[p]==1),losers:ids.where((p)=>scores[p]==0)));}}break;
      case 35:
        if(action=='truth'){
          if(value is! String||value.length>480)return false;
          final lines=value.split('\n').map((s)=>s.trim()).where((s)=>s.isNotEmpty).toList();
          if(lines.length!=3||lines.map((s)=>s.toLowerCase()).toSet().length!=3)return false;
          words.addAll(lines);_phase('markLie');
        }else if(action=='lie'){secret=value as int;_phase('guessLie');}
        else{choices[id]=value;if(choices.length==ids.length-1){final winners=choices.keys.where((p)=>choices[p]==secret).toList();finish(GameResult(winners:winners.isEmpty?[host]:winners,losers:choices.keys.where((p)=>choices[p]!=secret)));}}break;
      case 36:
        choices[id]=value;if(choices.length==ids.length){for(final p in ids)scores[p]=choices.values.where((v)=>v==p).length;final ranked=GameResult.ranked(scores);finish(GameResult(winners:ranked.winners,scores:scores));}break;
      case 39:
        choices[id]=value;
        if(choices.length==ids.length){if(stage=='predict'){predictions.addAll(choices);choices.clear();_phase('choose');}
          else{for(var i=0;i<ids.length;i++)scores[ids[i]]=predictions[ids[i]]==choices[ids[(i+1)%ids.length]]?1:0;_rank();}}break;
      case 40:
        if(stage=='bluff'){secret=value as int;_phase('guessBluff');}
        else{choices[id]=value;if(choices.length==ids.length-1){final wins=choices.keys.where((p)=>choices[p]==secret).toList();finish(GameResult(winners:wins.isEmpty?[host]:wins,losers:choices.keys.where((p)=>choices[p]!=secret)));}}break;
      case 41:
        choices[id]=value;if(choices.length==ids.length){for(final p in ids)if(choices[p]==1)scores[p]=scores[p]!-1;choices.clear();if(scores.values.contains(0)){finish(GameResult(scores:scores,winners:ids.where((p)=>scores[p]!>0),losers:ids.where((p)=>scores[p]==0)));}else if(step>=19){_rank();}else{step++;_phase('fingers');}}break;
      case 42:case 47:
        choices[id]=value;
        if(choices.length==ids.length){
          if(gameId==42)finish(GameResult(note:ids.map((p)=>'${name(p)}: ${choices[p]==0?"A":"B"}').join(' · ')));
          else{for(final p in ids)scores[p]=choices.values.where((v)=>v==choices[p]).length-1;_rank();}
        }break;
      case 43:if(turn==ids.length-1)finish(GameResult());else _next();break;
      case 44:case 45:
        if(stage=='wordJudge'){
          if(action=='wordFail'){lose(active);break;}
          words.add(text!);text=null;
          if(words.length>=20)finish(GameResult(winners:ids));else{turn=(turn+1)%ids.length;_phase('word',seconds:10);}
          break;
        }
        if(!_validText(value))return false;
        final word=value.trim().toLowerCase();
        if(words.contains(word))return false;
        if(gameId==45&&words.isNotEmpty&&!word.startsWith(words.last.characters.last))return false;
        if(gameId==45&&(word.endsWith('ん')||word.endsWith('ン'))){lose(id);break;}
        if(gameId==44){text=word;_phase('wordJudge',seconds:15);break;}
        words.add(word);
        if(words.length>=20)finish(GameResult(winners:ids));else _next(seconds:10);
        break;
      case 46:
        if(action=='begin'){count=0;_phase('charade',seconds:30);}
        else{if(action=='correct')scores[turn]=(scores[turn]??0)+1;count++;}
        break;
      case 48:
        if(action=='drawRelay'){if(!_validDrawing(value))return false;drawing=value;relay.add({'drawing':value});}
        else{if(!_validText(value))return false;text=value.trim();relay.add({'word':text});}
        if(turn==ids.length-1){finish(GameResult(note:relay.where((e)=>e.containsKey('word')).map((e)=>e['word']).join(' → ')));}
        else{turn++;_phase(stage=='drawRelay'?'guessRelay':'drawRelay');}break;
      case 49:
        if(action=='begin'){_phase('heads',seconds:30);}
        else{scores[id]=action=='correct'?1:0;_headNext();}break;
      case 50:
        if(action=='begin')_phase('five',seconds:5);
        else{scores[active]=action=='correct'?1:0;_fiveNext();}break;
      default:return false;
    }
    return true;
  }

  bool _validText(dynamic value)=>value is String&&value.trim().isNotEmpty&&value.length<=160;
  bool _validDrawing(dynamic value)=>value is List&&value.length>=2&&value.length<=150&&value.whereType<List>().length>=2&&value.every((p)=>p==null||(p is List&&p.length==2&&p.every((v)=>v is num&&v.isFinite&&v>=0&&v<=1)));
  void _deductionVote(){
    final counts=<int,int>{};for(final p in choices.values){counts[p as int]=(counts[p]??0)+1;}
    if(counts.isEmpty)return;
    final maxVotes=counts.values.reduce(max);
    final top=counts.keys.where((p)=>counts[p]==maxVotes).toList();
    choices.clear();if(top.length!=1){_phase('vote');return;}
    final picked=top.single;
    if(picked==secret){finish(GameResult(winners:ids.where((p)=>p!=secret),losers:[secret]));}
    else if(gameId==32){
      alive.remove(picked);if(alive.length<=2){finish(GameResult(winners:[secret],losers:ids.where((p)=>p!=secret)));}else _phase('night');
    }else finish(GameResult(winners:[secret],losers:ids.where((p)=>p!=secret)));
  }
  void _headNext(){if(turn==ids.length-1)_rank();else{turn++;text=fruits[rng.nextInt(fruits.length)];_phase('headsReady');}}
  void _fiveNext(){if(turn==ids.length-1)_rank();else{turn++;_phase('fiveReady');}}
  bool tick(){
    if(paused||result!=null||deadline==0||now()<deadline)return false;
    deadline=0;
    switch(gameId){
      case 44:if(stage=='wordJudge'){finish(GameResult(skipped:true));}else{lose(active);}break;
      case 1:case 22:case 45:lose(active);break;
      case 3:final missing=ids.where((p)=>!done.contains(p)).toList();finish(GameResult(losers:missing,winners:done));break;
      case 5:case 6:case 8:case 9:case 10:_phase('judge');break;
      case 7:
        if(count!=target){lose(active);}else{step++;target=1+step%14;if(target>8)target=16-target;count=0;turn=(turn+1)%ids.length;_phase('beatReady');}break;
      case 31:case 32:case 37:case 38:choices.clear();_phase('vote');break;
      case 33:case 34:_phase('report');break;
      case 46:
        if(turn==0){turn=1;_phase('charadeReady');}
        else{final teamA=scores[0]??0,teamB=scores[1]??0;final teamScores={for(var i=0;i<ids.length;i++)ids[i]:i.isEven?teamA:teamB};finish(GameResult.ranked(teamScores));}
        break;
      case 49:scores[active]=0;_headNext();break;
      case 50:_phase('fiveJudge');break;
      default:break;
    }
    return true;
  }
}

/// A host validates reported scores against the implemented game units.
/// This prevents malformed values, not cheating by a modified client.
bool validSkillScore(int game,dynamic value){
  if(value is! num||!value.isFinite||value<0||value%1!=0)return false;
  final limit=switch(game){11=>10000,15=>7,16=>15000,20=>8000,27=>2000,12||13||14||17||18||19=>120000,_=>-1};
  return value<=limit;
}
