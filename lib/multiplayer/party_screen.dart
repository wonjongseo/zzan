import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import '../core/l10n.dart';
import '../core/services.dart';
import '../domain/catalog.dart';
import '../domain/game.dart';
import '../games/game_base.dart';
import '../games/skill_games.dart';
import '../games/random_games.dart';
import '../ui/party_art.dart';
import '../ui/party_showpieces.dart';
import '../ui/gesture_boards.dart';
import '../ui/game_guide_view.dart';
import '../ui/party_effects.dart';
import 'party_link.dart';
import 'party_room.dart';
import 'party_round.dart';
import 'eos_link.dart';
import 'eos_limits.dart';

String local(dynamic v) {
  if(v is List&&v.length>=3)return tx('${v[0]}','${v[1]}','${v[2]}');
  return v?.toString()??'';
}
String linkTitle(LinkMode m)=>switch(m){
  LinkMode.lan=>tx('같은 Wi-Fi / 핫스팟','同じWi-Fi / テザリング','Same Wi-Fi / hotspot'),
  LinkMode.nearby=>tx('주변 자동 연결','近くの端末と接続','Nearby devices'),
  LinkMode.eos=>tx('원거리 온라인','オンライン','Online friends'),
};
String roomError(String key)=>switch(key){
  'eos_rate_limited'=>tx('온라인 요청이 너무 많아 일시적으로 제한되었어요.','オンラインへのリクエストが多いため、一時的に制限されています。','Too many online requests. Online play is temporarily restricted.'),
  'eos_usage_limited'=>tx('온라인 서비스 사용 한도에 도달했어요.','オンラインサービスの利用上限に達しました。','The online service usage limit has been reached.'),
  'eos_packet_limited'=>tx('온라인 데이터 전송 한도에 도달했거나 연결이 혼잡해요.','オンラインデータの送信上限に達したか、接続が混雑しています。','The online data transfer limit has been reached or the connection is congested.'),
  'host_disconnected'=>tx('방장과 연결이 끊겼어요. 다시 연결하세요.','ホストとの接続が切れました。再接続してください。','Host disconnected. Reconnect to continue.'),
  'room_full_or_started'=>tx('방이 가득 찼거나 게임이 시작됐어요.','満員かゲーム開始済みです。','Room full or game already started.'),
  'nearby_unavailable'=>tx('주변 연결을 사용할 수 없어요. 권한을 확인하거나 Wi-Fi로 연결하세요.','近くの接続を使えません。権限を確認するかWi-Fiを使用してください。','Nearby unavailable. Check permissions or use Wi-Fi.'),
  'permission_denied'=>tx('연결 권한이 필요해요. 기기 설정에서 권한을 허용해 주세요.','接続の権限が必要です。端末の設定で許可してください。','Connection permission is required. Allow it in device settings.'),
  'permission_pending'=>tx('권한 요청에 먼저 응답해 주세요.','先に権限の要求に応答してください。','Respond to the permission request first.'),
  'nearby_service_unavailable'=>tx('Google Play 서비스가 없거나 업데이트가 필요해요. 같은 Wi-Fi 또는 핫스팟을 이용해 주세요.','Google Playサービスが未対応か更新が必要です。同じWi-Fiまたはテザリングを利用してください。','Google Play services is missing or needs an update. Use the same Wi-Fi or hotspot.'),
  'no_local_network'=>tx('같은 Wi-Fi 또는 핫스팟에 먼저 연결해 주세요.','先に同じWi-Fiまたはテザリングに接続してください。','Connect to the same Wi-Fi or hotspot first.'),
  'invalid_invite'=>tx('초대 코드가 올바르지 않아요.','招待コードが無効です。','Invalid invite.'),
  _=>tx('연결 실패. 권한 및 네트워크를 확인하세요.','接続失敗。権限とネットワークを確認してください。','Connection failed. Check permissions and network.'),
};

class PartyMultiplayerScreen extends StatefulWidget {
  const PartyMultiplayerScreen({super.key});
  @override
  State<PartyMultiplayerScreen> createState()=>_PartyMultiplayerScreenState();
}
class _PartyMultiplayerScreenState extends State<PartyMultiplayerScreen> with WidgetsBindingObserver {
  final nick=TextEditingController();
  final code=TextEditingController();
  LinkMode mode=LinkMode.nearby;
  PartyRoom? room;
  int selectedGame=0, rounds=5;
  bool busy=false;
  bool eosAvailable=false;
  Timer? limitRefresh;
  EosLimit? displayedLimit;
  FeedbackService get fx=>Get.find<FeedbackService>();

  @override
  void initState(){
    super.initState();WidgetsBinding.instance.addObserver(this);
    nick.text=Get.find<AppSettings>().savedNames.firstOrNull??'';
    unawaited(EosPartyLink.available().then((v){if(mounted)setState(()=>eosAvailable=v);}));
    displayedLimit=EosPartyLink.retryGate.active;
    limitRefresh=Timer.periodic(const Duration(seconds:1),(_){
      final current=EosPartyLink.retryGate.active;
      if(mounted&&current!=displayedLimit)setState(()=>displayedLimit=current);
    });
  }
  Future<void> enter(bool host) async{
    if(busy||room!=null)return;
    final name=nick.text.trim();
    if(name.isEmpty||name.length>28){
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tx('이름을 입력하세요 (1~28자)','名前を入力 (1〜28文字)','Enter a nickname (1–28 characters)'))));return;
    }
    if(!host&&mode!=LinkMode.nearby&&code.text.trim().isEmpty){
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tx('초대 코드를 입력하세요','招待コードを入力','Enter an invite code'))));return;
    }
    if(mode==LinkMode.eos&&(!eosAvailable||EosPartyLink.retryGate.active!=null))return;
    final link=switch(mode){LinkMode.lan=>LanPartyLink(),LinkMode.nearby=>NearbyPartyLink(),LinkMode.eos=>EosPartyLink()};
    final r=PartyRoom(link,isHost:host,nickname:name);
    r.addListener(changed);
    setState(()=>room=r);
    await r.open(code:code.text);
  }
  int playedRound=-1, resultRound=-1;
  void changed(){
    if(!mounted)return;
    final r=room;
    final view=r?.state?['round'];
    if(view is Map&&r!.connected){
      final number=r.state!['roundNo'] as int;
      if(view['stage']=='result'&&resultRound!=number){
        resultRound=number;fx.stopMusic();fx.emit(FeedbackKind.celebration);
      }else if(view['stage']!='result'&&playedRound!=number){
        playedRound=number;fx.setGame(view['game'] as int);fx.emit(FeedbackKind.reveal);fx.startMusic();
      }
    }else if(! (r?.connected??false)){fx.stopMusic();}
    setState((){});
  }
  Future<void> leave([LinkMode? replacement]) async{
    final r=room;if(r==null||busy)return;
    setState(()=>busy=true);r.removeListener(changed);
    await r.shutdown();r.dispose();fx.stop();fx.setGame(0);
    if(mounted)setState((){
      room=null;busy=false;playedRound=-1;resultRound=-1;
      if(replacement!=null||r.eosLimit!=null){
        mode=replacement??LinkMode.nearby;
        code.clear(); // EOS invitation cannot be reused for a local room
      }
    });
  }
  @override
  void didChangeAppLifecycleState(AppLifecycleState state){
    final r=room;if(r==null)return;
    // A host must not advance hidden deadlines while suspended. Guests resume
    // with the same room token and wait for the authoritative snapshot.
    if(state!=AppLifecycleState.resumed){r.suspend();}
    else{r.resumeForeground();if(r.eosLimit==null&&!r.isHost&&!r.connected)unawaited(r.reconnect());}
  }
  @override
  void dispose(){
    WidgetsBinding.instance.removeObserver(this);
    limitRefresh?.cancel();
    room?.removeListener(changed);room?.dispose();nick.dispose();code.dispose();
    fx.stop();fx.setGame(0);super.dispose();
  }
  @override
  Widget build(BuildContext context)=>PopScope(
    canPop:room==null,
    onPopInvokedWithResult:(didPop,_) {if(!didPop&&room!=null)unawaited(leave());},
    child:Scaffold(
      appBar:AppBar(title:Text(tx('멀티플레이 파티','マルチプレイ','Multiplayer party')),
        leading:room==null?null:BackButton(onPressed:leave),
        actions:[if(room!=null)IconButton(onPressed:leave,tooltip:tx('방 나가기','退室','Leave room'),icon:const Icon(Icons.logout))]),
      body:SafeArea(child:FeedbackSurface(service:fx,child:room==null?setup():roomBody(room!))),
    ),
  );
  Widget setup(){
    final limit=EosPartyLink.retryGate.active;
    final canEnter=mode!=LinkMode.eos||(eosAvailable&&limit==null);
    return ListView(padding:const EdgeInsets.all(18),children:[
    const PartyArt(id:0,height:115),
    Text(tx('각자의 휴대폰으로 함께!','それぞれの端末で遊ぼう！','Play on your own phones!'),style:const TextStyle(fontSize:26,fontWeight:FontWeight.w900)),
    const SizedBox(height:10),
    Text(tx('게임 서버 운영비 없이 친구들과 연결하세요.','ゲームサーバーの運用費なしで友達と接続。','Connect with friends without a hosted game server.')),
    const SizedBox(height:14),
    TextField(controller:nick,maxLength:28,decoration:InputDecoration(labelText:tx('닉네임','名前','Nickname'),border:const OutlineInputBorder())),
    if(limit!=null)Card(
      color:Colors.orangeAccent.withValues(alpha:.15),
      child:Padding(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(roomError(limit.code),style:const TextStyle(fontWeight:FontWeight.bold)),
        const SizedBox(height:6),
        Text(tx('Wi-Fi 또는 Bluetooth·주변 연결을 이용해주세요. 잠시 후 온라인 연결을 다시 시도할 수 있어요.','Wi-FiまたはBluetooth・近くの接続をご利用ください。しばらくしてからオンラインを再試行できます。','Use Wi-Fi or Bluetooth/nearby instead. You can retry online shortly.')),
      ])),
    ),
    for(final m in LinkMode.values)
      Card(child:RadioListTile<LinkMode>(
        value:m,groupValue:mode,onChanged:m==LinkMode.eos&&(!eosAvailable||limit!=null)?null:(v)=>setState(()=>mode=v!),
        title:Text(linkTitle(m)),subtitle:Text(switch(m){
          LinkMode.nearby=>tx('Bluetooth · Wi-Fi · 주변 검색','Bluetooth · Wi-Fi · 自動検索','Bluetooth · Wi-Fi · automatic discovery'),
          LinkMode.lan=>tx('보안 초대 코드 복사 · 붙여넣기','安全な招待コードを共有','Share a secure invite code'),
          LinkMode.eos=>!eosAvailable?tx('EOS SDK 및 개발자 설정 후 활성화','EOS SDKと設定後に利用可能','Available after EOS SDK and product setup'):limit!=null?tx('사용 제한 · 잠시 후 다시 시도','利用制限中・後で再試行','Temporarily restricted · retry later'):tx('Epic P2P · 무료 설정만 허용','Epic P2P・無料構成のみ','Epic P2P · free configuration only'),
        }),
        secondary:Icon(m==LinkMode.nearby?Icons.bluetooth:m==LinkMode.lan?Icons.wifi:Icons.public),
      )),
    const SizedBox(height:12),
    FilledButton.icon(onPressed:canEnter?()=>enter(true):null,icon:const Icon(Icons.add),label:Text(tx('방 만들기','部屋を作る','Create room'))),
    const SizedBox(height:12),
    if(mode!=LinkMode.nearby)TextField(controller:code,maxLength:512,decoration:InputDecoration(labelText:tx('초대 코드','招待コード','Invite code'),suffixIcon:IconButton(icon:const Icon(Icons.content_paste),onPressed:()async{
      final v=await Clipboard.getData(Clipboard.kTextPlain);if(mounted&&v?.text!=null)code.text=v!.text!;
    }))),
    OutlinedButton.icon(onPressed:canEnter?()=>enter(false):null,icon:const Icon(Icons.group_add),label:Text(mode==LinkMode.nearby?tx('주변 방 찾기','近くの部屋を探す','Find nearby rooms'):tx('방 참가','参加','Join room'))),
    const SizedBox(height:12),
    Text(tx('비공개 초대 전용 · 참가자끼리 신뢰하는 환경에서 사용하세요.','非公開招待専用・信頼できる仲間と使用してください。','Private invites only. Play with people you trust.'),style:const TextStyle(color:Colors.white60)),
    ]);
  }

  Widget limitedRoom(EosLimit limit)=>ListView(padding:const EdgeInsets.all(24),children:[
    const Icon(Icons.warning_amber_rounded,color:Colors.orangeAccent,size:64),
    const SizedBox(height:12),
    Text(tx('온라인 이용 제한','オンライン利用制限','Online play restricted'),textAlign:TextAlign.center,style:const TextStyle(fontSize:26,fontWeight:FontWeight.w900)),
    const SizedBox(height:12),
    Text(roomError(limit.code),textAlign:TextAlign.center,style:const TextStyle(fontSize:18,fontWeight:FontWeight.bold)),
    const SizedBox(height:12),
    Text(tx('같은 장소에 있다면 Wi-Fi 또는 Bluetooth·주변 연결을 이용해주세요. 온라인 방은 종료되며, 새 방에서 시작해야 해요.','同じ場所にいる場合はWi-FiまたはBluetooth・近くの接続をご利用ください。オンラインの部屋を終了し、新しい部屋で始めます。','If you are together, use Wi-Fi or Bluetooth/nearby. The online room is closed; start a new room.'),textAlign:TextAlign.center),
    const SizedBox(height:16),
    FilledButton.icon(onPressed:busy?null:()=>leave(LinkMode.lan),icon:const Icon(Icons.wifi),label:Text(tx('같은 Wi-Fi로 연결','同じWi-Fiで接続','Use same Wi-Fi'))),
    const SizedBox(height:8),
    FilledButton.tonalIcon(onPressed:busy?null:()=>leave(LinkMode.nearby),icon:const Icon(Icons.bluetooth),label:Text(tx('Bluetooth·주변 연결','Bluetooth・近くの接続','Use Bluetooth / nearby'))),
    const SizedBox(height:8),
    TextButton(onPressed:busy?null:()=>leave(),child:Text(tx('연결 방식 선택으로 돌아가기','接続方法の選択に戻る','Back to connection modes'))),
    const SizedBox(height:16),
    Text(tx('자동 재시도나 유료 연결 전환은 하지 않아요. 잠시 후 새 온라인 방에서 다시 시도할 수 있지만 제한 해제 시각은 알 수 없어요.','自動再試行や有料接続への切り替えは行いません。しばらくしてから新しいオンラインの部屋を試せますが、制限解除時刻は不明です。','No automatic retry or paid connection fallback. Try a new online room later; the service reset time is unknown.'),textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70)),
  ]);

  Widget roomBody(PartyRoom r){
    final limit=r.eosLimit;
    if(limit!=null)return limitedRoom(limit);
    final snap=r.state;
    final view=snap?['round'];
    if(view is Map&&r.connected){
      final v=Map<String,dynamic>.from(view);
      return Column(children:[
        if(r.verification.isNotEmpty)SizedBox(height:160,child:ListView(children:verificationCards(r))),
        if(v['paused']==true)Material(color:Colors.orangeAccent.withValues(alpha:.23),child:Padding(padding:const EdgeInsets.all(9),child:Text(tx('연결 끊김 · 다른 참가자의 재접속을 기다려요','接続中断・再接続を待機中','Connection interrupted · waiting for reconnect')))),
        Padding(padding:const EdgeInsets.symmetric(horizontal:16,vertical:5),child:Row(children:[
          Expanded(child:Text('${(snap!['queueIndex'] as int)+1} / ${snap['queueLength']} · ${games.firstWhere((g)=>g.id==v['game']).name}',style:const TextStyle(fontWeight:FontWeight.bold))),
          if(r.isHost)TextButton(onPressed:v['stage']=='result'?null:r.skip,child:Text(tx('건너뛰기','スキップ','Skip'))),
          IconButton(icon:const Icon(Icons.help_outline),onPressed:()=>openGameGuide(context,games.firstWhere((g)=>g.id==v['game']))),
        ])),
        Expanded(child:v['stage']=='result'?resultPane(r,v):v['stage']=='skill'?
          SkillPartyPane(key:ValueKey(('skill',snap['roundNo'],r.me)),room:r,view:v):
          RemoteRoundPane(key:ValueKey(('round',snap['roundNo'])),room:r,view:v)),
      ]);
    }
    return ListView(padding:const EdgeInsets.all(18),children:[
      if(r.connecting)const LinearProgressIndicator(),
      if(r.error.isNotEmpty)Card(color:Colors.redAccent.withValues(alpha:.15),child:Padding(padding:const EdgeInsets.all(10),child:Text(roomError(r.error)))),
      if(mode==LinkMode.eos&&!r.connected&&r.error.isNotEmpty)...[
        Text(tx('같은 장소라면 로컬 연결로 새 방을 시작할 수 있어요.','同じ場所にいるなら、ローカル接続で新しい部屋を始められます。','If you are together, start a new room using a local connection.')),
        OutlinedButton.icon(onPressed:busy?null:()=>leave(LinkMode.lan),icon:const Icon(Icons.wifi),label:Text(tx('같은 Wi-Fi로 연결','同じWi-Fiで接続','Use same Wi-Fi'))),
        OutlinedButton.icon(onPressed:busy?null:()=>leave(LinkMode.nearby),icon:const Icon(Icons.bluetooth),label:Text(tx('Bluetooth·주변 연결','Bluetooth・近くの接続','Use Bluetooth / nearby'))),
      ],
      if(mode==LinkMode.nearby&&!r.connected&&r.error.isNotEmpty)
        OutlinedButton.icon(onPressed:busy?null:()=>leave(LinkMode.lan),icon:const Icon(Icons.wifi),label:Text(tx('같은 Wi-Fi로 연결','同じWi-Fiで接続','Use same Wi-Fi'))),
      ...verificationCards(r),
      if(r.isHost&&!r.connected)...[
        FilledButton(onPressed:r.connecting?null:()=>r.open(),child:Text(tx('다시 방 만들기','部屋を作り直す','Retry creating room'))),
      ]else if(!r.isHost&&!r.connected)...[
        Text(r.state!=null?tx('재접속','再接続','Reconnect'):tx('참가 대기','参加待ち','Join a room'),style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold)),
        if(mode==LinkMode.nearby)...[
          for(final entry in r.discovered.entries)ListTile(leading:const Icon(Icons.wifi_tethering),title:Text(entry.value),trailing:FilledButton(onPressed:()=>r.connect(entry.key),child:Text(tx('참가','参加','Join')))),
          OutlinedButton.icon(onPressed:r.search,icon:const Icon(Icons.refresh),label:Text(tx('다시 검색','再検索','Search again'))),
        ]else FilledButton(onPressed:r.connecting?null:r.reconnect,child:Text(tx('다시 연결','再接続','Reconnect'))),
      ]else...[
        Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          Text(tx('파티 대기실','ロビー','Party lobby'),style:const TextStyle(fontSize:24,fontWeight:FontWeight.w900)),
          Text('${linkTitle(mode)} · ${r.playerCount}/10'),
          if(r.isHost&&mode!=LinkMode.nearby&&r.invite.isNotEmpty)...[
            const SizedBox(height:8),Text(tx('친구에게 이 코드를 비공개로 보내세요','招待コードを友達に送る','Share this invite privately')),
            SelectableText(r.invite,maxLines:3),
            OutlinedButton.icon(onPressed:()async{await Clipboard.setData(ClipboardData(text:r.invite));if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tx('복사 완료','コピーしました','Invite copied'))));},icon:const Icon(Icons.copy),label:Text(tx('초대 코드 복사','招待コードをコピー','Copy invite'))),
          ],
        ]))),
        for(final p in r.players)
          Card(child:ListTile(leading:PlayerAvatar(player:p),title:Text(p.name),subtitle:Text(p.id==0?tx('방장','ホスト','Host'):snap?['online']?['${p.id}']==false?tx('연결 끊김','切断','Disconnected'):snap?['ready']?['${p.id}']==true?tx('준비 완료','準備完了','Ready'):tx('준비 중','準備中','Not ready')),
            trailing:r.isHost&&p.id!=0?IconButton(icon:const Icon(Icons.close),onPressed:()=>r.kick(p.id),tooltip:tx('내보내기','退出させる','Remove')):null)),
        if(r.isHost)...[
          const SizedBox(height:12),
          DropdownButtonFormField<int>(
            key:ValueKey(r.playerCount),
            initialValue:r.available.any((g)=>g.id==selectedGame)?selectedGame:0,
            isExpanded:true,decoration:InputDecoration(labelText:tx('게임 선택','ゲーム選択','Choose game')),
            items:[
              DropdownMenuItem(value:0,child:Text(tx('랜덤 파티 모드','ランダムパーティー','Random party'))),
              for(final g in r.available)DropdownMenuItem(value:g.id,child:Text('${g.icon} ${g.name}',overflow:TextOverflow.ellipsis)),
            ],onChanged:(v)=>setState(()=>selectedGame=v??0),
          ),
          if(selectedGame==0)...[
            Text(tx('$rounds 라운드','$rounds ラウンド','$rounds rounds')),
            Slider(value:rounds.toDouble(),min:1,max:15,divisions:14,onChanged:(v)=>setState(()=>rounds=v.round())),
          ],
          FilledButton.icon(onPressed:r.allReady?()=>r.start(r.available.any((g)=>g.id==selectedGame)?selectedGame:0,rounds:rounds):null,icon:const Icon(Icons.play_arrow),label:Text(tx('게임 시작','開始','Start game'))),
        ]else FilledButton(
          onPressed:r.connected?()=>r.ready(snap?['ready']?['${r.me}']!=true):null,
          child:Text(snap?['ready']?['${r.me}']==true?tx('준비 취소','準備取消','Not ready'):tx('준비 완료','準備完了','Ready'))),
      ],
    ]);
  }

  List<Widget> verificationCards(PartyRoom r)=>[
        for(final entry in r.verification.entries)
          Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(children:[
            Text(tx('상대 화면과 인증 코드를 비교하세요','相手と認証コードを比較','Compare the code on both devices')),
            Text(entry.value,style:const TextStyle(fontSize:28,fontWeight:FontWeight.bold)),
            Row(children:[
              Expanded(child:OutlinedButton(onPressed:()=>r.verify(entry.key,false),child:Text(tx('거절','拒否','Reject')))),
              const SizedBox(width:8),Expanded(child:FilledButton(onPressed:()=>r.verify(entry.key,true),child:Text(tx('일치','一致','Matches')))),
            ]),
          ]))),
  ];

  Widget resultPane(PartyRoom r,Packet view){
    final data=Map<String,dynamic>.from(view['result'] as Map);
    final winners=(data['winners'] as List).cast<int>();
    final losers=(data['losers'] as List).cast<int>();
    final scores=data['scores'] as Map;
    return ListView(padding:const EdgeInsets.all(18),children:[
      RoundCelebration(gameId:view['game'] as int,players:r.players.where((p)=>winners.contains(p.id)).toList(),skipped:data['skipped']==true,reduced:fx.settings.reduced.value),
      Text(tx('라운드 결과','ラウンド結果','Round results'),style:const TextStyle(fontSize:28,fontWeight:FontWeight.w900),textAlign:TextAlign.center),
      if((data['note'] as String).isNotEmpty)Text(data['note'] as String,textAlign:TextAlign.center),
      for(final p in r.players)Card(child:ListTile(leading:PlayerAvatar(player:p,happy:winners.contains(p.id)),title:Text(p.name),
        subtitle:Text('${scores['${p.id}']??"—"} · ${tx('합계','合計','Total')} ${r.state?['scores']?['${p.id}']??0}'),
        trailing:Text(winners.contains(p.id)?'🏆':losers.contains(p.id)?tx('선택됨','選出','Selected'):'—'))),
      if(r.isHost)...[
        FilledButton(onPressed:r.next,child:Text((r.state!['queueIndex'] as int)+1<(r.state!['queueLength'] as int)?tx('다음 라운드','次のラウンド','Next round'):tx('대기실로','ロビーへ','Back to lobby'))),
        TextButton(onPressed:r.reset,child:Text(tx('파티 종료','終了','End party'))),
      ]else Text(tx('방장이 다음 라운드를 시작합니다','ホストの開始を待っています','Waiting for the host'),textAlign:TextAlign.center),
    ]);
  }
}

/// Reflex and flick games are genuinely executed on every player's own phone
/// using the already shipped single-device game implementation.
class SkillPartyPane extends StatefulWidget {
  const SkillPartyPane({super.key,required this.room,required this.view});
  final PartyRoom room;
  final Packet view;
  @override
  State<SkillPartyPane> createState()=>_SkillPartyPaneState();
}
class _SkillPartyPaneState extends State<SkillPartyPane>{
  late GameContext game;
  num? submitted;
  bool interrupted=false;
  int lastAttempt=0;
  Player get player=>widget.room.players.firstWhere((p)=>p.id==widget.room.me);
  void initGame(){game=GameContext(games.firstWhere((g)=>g.id==widget.view['game']),[player],(result){
    if(!mounted)return;
    if(result.skipped){setState(()=>interrupted=true);return;}
    final score=result.scores[player.id];
    if(score==null)return;
    setState(()=>submitted=score);widget.room.action('skillScore',score);
  });}
  @override
  void initState(){super.initState();initGame();}
  @override
  void didUpdateWidget(covariant SkillPartyPane old){
    super.didUpdateWidget(old);
    if(widget.view['paused']==true&&old.view['paused']!=true&&submitted==null)interrupted=true;
    if(widget.view['paused']!=true&&widget.view['complete']!=true&&submitted!=null&&old.view['paused']==true){
      WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted)widget.room.action('skillScore',submitted);});
    }
  }
  @override
  Widget build(BuildContext context){
    if(widget.view['complete']==true||submitted!=null)return Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
      const Icon(Icons.check_circle,color:Color(0xffd6ff54),size:64),
      Text(submitted==null?tx('기록 완료','記録済み','Score received'):'$submitted',style:const TextStyle(fontSize:30,fontWeight:FontWeight.bold)),
      Text(tx('다른 참가자 대기','他の参加者を待つ','Waiting for other players')),
      if(widget.view['complete']!=true&&widget.view['paused']!=true)TextButton(onPressed:()=>widget.room.action('skillScore',submitted),child:Text(tx('다시 전송','再送信','Resend'))),
    ]));
    if(widget.view['paused']==true)return Center(child:Text(tx('연결 복구 대기','再接続を待機','Waiting for reconnect')));
    if(interrupted)return Center(child:FilledButton(onPressed:()=>setState((){interrupted=false;lastAttempt++;initGame();}),child:Text(tx('다시 도전','再挑戦','Retry attempt'))));
    return KeyedSubtree(key:ValueKey(lastAttempt),child:widget.view['game']==27?RandomGame(game):SkillGame(game));
  }
}

class RemoteRoundPane extends StatefulWidget {
  const RemoteRoundPane({super.key,required this.room,required this.view});
  final PartyRoom room;
  final Packet view;
  @override
  State<RemoteRoundPane> createState()=>_RemoteRoundPaneState();
}
class _RemoteRoundPaneState extends State<RemoteRoundPane>{
  final field=TextEditingController();
  List<List<double>?> points=[];
  int sentPhase=-1;
  int pressedAt=0;
  FeedbackService get fx=>Get.find<FeedbackService>();
  Packet get v=>widget.view;
  bool get paused=>v['paused']==true;
  void send(String action,[dynamic value]){
    if(paused)return;
    fx.emit(FeedbackKind.tap);widget.room.action(action,value);
  }
  @override
  void didUpdateWidget(covariant RemoteRoundPane old){
    super.didUpdateWidget(old);
    if(old.view['phase']!=v['phase']){field.clear();points=[];}
  }
  @override
  void dispose(){field.dispose();super.dispose();}
  @override
  Widget build(BuildContext context){
    final game=games.firstWhere((g)=>g.id==v['game']);
    final buttons=(v['buttons'] as List).cast<Map>();
    final input=v['input'] is Map?Map<String,dynamic>.from(v['input'] as Map):null;
    final board=v['board'] is Map?Map<String,dynamic>.from(v['board'] as Map):null;
    final who=widget.room.players.where((p)=>p.id==v['active']).firstOrNull;
    return ListView(padding:const EdgeInsets.fromLTRB(18,8,18,20),children:[
      if(who!=null&&[1,2,4,7,22,23,26,30,43,44,45,48,49,50].contains(game.id))Row(mainAxisAlignment:MainAxisAlignment.center,children:[PlayerAvatar(player:who,size:35),const SizedBox(width:8),Text(who.name,style:const TextStyle(fontWeight:FontWeight.bold))]),
      if(board==null&&input?['kind']!='draw')PartyArt(id:game.id,height:115),
      if(v['remaining'] is int&&(v['remaining'] as int)>0)
        Text('${((v['remaining'] as int)/1000).ceil()} s',textAlign:TextAlign.center,style:const TextStyle(fontWeight:FontWeight.bold,color:Color(0xffd6ff54),fontSize:20)),
      Text(local(v['message']),textAlign:TextAlign.center,style:const TextStyle(fontSize:24,fontWeight:FontWeight.w900)),
      if(v['private']!=null)Card(color:const Color(0xff3c305c),child:Padding(padding:const EdgeInsets.all(17),child:Column(children:[
        const Icon(Icons.lock_outline,color:Color(0xffd6ff54)),
        Text(tx('나만 보는 카드','自分だけのカード','Only you can see this'),style:const TextStyle(color:Colors.white70,fontSize:12)),
        const SizedBox(height:6),Text(local(v['private']),style:const TextStyle(fontSize:27,fontWeight:FontWeight.w900),textAlign:TextAlign.center),
      ]))),
      if(board!=null)boardWidget(board,input),
      const SizedBox(height:12),
      if(!paused&&input!=null&&input['kind']!='pour')inputWidget(input),
      if(buttons.length>5&&game.id==23)
        GridView.count(crossAxisCount:4,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),mainAxisSpacing:5,crossAxisSpacing:5,
          children:[for(final b in buttons)FilledButton(onPressed:()=>send(b['action'] as String,b['value']),child:Text(local(b['label'])))]),
      if(game.id!=23||buttons.length<=5)
        for(final b in buttons)Padding(padding:const EdgeInsets.only(bottom:8),child:FilledButton(onPressed:()=>send(b['action'] as String,b['value']),child:Padding(padding:const EdgeInsets.symmetric(vertical:9),child:Text(local(b['label']),textAlign:TextAlign.center)))),
      if(buttons.isEmpty&&input==null)Padding(padding:const EdgeInsets.all(12),child:Text(tx('다른 참가자를 기다려요','他の参加者を待っています','Waiting for other players'),textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70))),
    ]);
  }
  Widget boardWidget(Packet b,Packet? input){
    switch(b['kind']){
      case 'cup':
        return SizedBox(height:200,child:PourCup(water:(b['value'] as num).toDouble(),enabled:!paused&&input?['kind']=='pour',reduced:fx.settings.reduced.value,onCommit:(n)=>send('pour',n),onPour:()=>fx.emit(FeedbackKind.tick,cue:'pour')));
      case 'die':
        return SizedBox(height:140,child:Center(child:DiceFace(value:b['value'] as int)));
      case 'drawing':
        return SizedBox(height:190,child:CustomPaint(painter:PartyDrawingPainter((b['points'] as List?)??[]),size:Size.infinite));
      default:
        return Wrap(alignment:WrapAlignment.center,spacing:5,runSpacing:5,children:[for(final cell in (b['cells'] as List? ?? []))Chip(label:Text('$cell'))]);
    }
  }
  Widget inputWidget(Packet input){
    final type=input['kind'];
    if(type=='draw')return Column(children:[
      SizedBox(height:190,child:LayoutBuilder(builder:(_,constraints)=>GestureDetector(
        onPanStart:(e)=>addPoint(e.localPosition,constraints.biggest),
        onPanUpdate:(e)=>addPoint(e.localPosition,constraints.biggest),
        onPanEnd:(_)=>setState((){if(points.length<150)points.add(null);}),
        child:CustomPaint(painter:PartyDrawingPainter(points),size:Size.infinite),
      ))),
      Row(children:[Expanded(child:OutlinedButton(onPressed:()=>setState(()=>points=[]),child:Text(tx('지우기','消去','Clear')))),
        const SizedBox(width:8),Expanded(child:FilledButton(onPressed:points.length>=2?()=>send('drawRelay',points):null,child:Text(local(submitLabel))))]),
    ]);
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      TextField(controller:field,maxLength:type=='multiline'?480:160,maxLines:type=='multiline'?4:1,keyboardType:type=='number'?TextInputType.number:TextInputType.text,
        decoration:InputDecoration(border:const OutlineInputBorder(),labelText:type=='number'?'${input['min']} – ${input['max']}':tx('입력','入力','Enter answer'))),
      FilledButton(onPressed:(){final value=field.text.trim();if(value.isNotEmpty)send(input['action'] as String,type=='number'?int.tryParse(value):value);},child:Text(local(submitLabel))),
    ]);
  }
  void addPoint(Offset p,Size size){
    if(points.length>=150||size.isEmpty)return;
    setState(()=>points=[...points,[(p.dx/size.width).clamp(0.0,1.0).toDouble(),(p.dy/size.height).clamp(0.0,1.0).toDouble()].map((n)=>(n*1000).round()/1000).toList()]);
  }
}
class PartyDrawingPainter extends CustomPainter{
  PartyDrawingPainter(this.points);
  final List points;
  @override
  void paint(Canvas c,Size s){
    c.drawRRect(RRect.fromRectAndRadius(Offset.zero&s,const Radius.circular(14)),Paint()..color=Colors.white);
    Offset? previous;
    final ink=Paint()..color=const Color(0xff28283e)..strokeWidth=4..strokeCap=StrokeCap.round;
    for(final p in points){
      if(p==null){previous=null;continue;}
      if(p is! List||p.length!=2)continue;
      final o=Offset((p[0] as num).toDouble()*s.width,(p[1] as num).toDouble()*s.height);
      if(previous!=null)c.drawLine(previous,o,ink);else c.drawCircle(o,2,ink);
      previous=o;
    }
  }
  @override
  bool shouldRepaint(covariant PartyDrawingPainter old)=>true;
}
