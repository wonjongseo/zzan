import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../domain/catalog.dart';
import '../domain/game.dart';
import 'party_link.dart';
import 'party_round.dart';

class PartyRoom extends ChangeNotifier {
  PartyRoom(this.link, {required this.isHost, required this.nickname}) {
    subscription=link.stream.listen(_event);
    if(isHost){
      me=0;members[0]=RoomMember(0,nickname,randomToken(),peer:'self',ready:true);
    }
    timer=Timer.periodic(const Duration(milliseconds:250), (_) => _tick());
  }
  final PartyLink link;
  final bool isHost;
  final String nickname;
  final String resumeToken=randomToken();
  final members=<int,RoomMember>{};
  final discovered=<String,String>{};
  final verification=<String,String>{};
  final _sequence=<String,int>{};
  final _pending=<String,int>{};
  final _seen=<String,String>{};
  final _heartbeats=<String,int>{};
  final _clock=Stopwatch()..start();
  int _lastHostMicros=0;
  int _lastHeartbeatMicros=0;
  bool foreground=true;
  DateTime lastHeartbeat=DateTime.now();
  late StreamSubscription<LinkEvent> subscription;
  late Timer timer;
  PartyRound? round;
  SessionScores? ledger;
  Packet? state;
  List<Player> roster=[];
  int me=-1,nextId=1,sequence=0,roundNo=0,lastRevision=-1,revision=0;
  bool closed=false,connecting=false,connected=false,roomStarted=false;
  String invite='',error='',hostPeer='',sessionId=randomToken();
  List<int> queue=[];
  int queueIndex=0;
  DateTime lastSnapshot=DateTime.now();
  int lastHostPacket=0;
  bool get paused=>isHost?(!foreground||members.values.any((p)=>!p.online||!p.available)):state?['paused']==true;
  bool get inRound=>state?['round']!=null;
  bool get allReady=>members.length>=2&&members.values.every((p)=>p.ready&&p.online&&p.available);
  bool get isFinished=>state?['round']?['stage']=='result';
  int get playerCount=>isHost?members.length:roster.length;
  List<Player> get players=>isHost?members.values.map((p)=>p.player).toList():roster;
  List<GameDef> get available=>games.where((g)=>PartyRound.gameIds.contains(g.id)&&g.supports(playerCount)).toList();

  Future<void> open({String code=''}) async {
    if(closed||connecting)return;
    connecting=true; error=''; _notify();
    try{
      if(isHost){invite=await link.host(nickname);if(closed)return;connected=true;_publish();}
      else{invite=code;await link.join(code);}
    }catch(e){error=connectionErrorKey(e);}
    finally{connecting=false;_notify();}
  }
  Future<void> search() async {
    error='';discovered.clear();_notify();
    try{await link.discover();}catch(e){error=connectionErrorKey(e,fallback:'nearby_unavailable');_notify();}
  }
  Future<void> connect(String peer) async{
    try{await link.connect(peer);}catch(e){error=connectionErrorKey(e);_notify();}
  }
  Future<void> verify(String peer,bool allow) async{
    verification.remove(peer);_notify();
    try{await link.verify(peer,allow);}catch(e){error=connectionErrorKey(e);_notify();}
  }
  Future<void> reconnect() async {
    if(isHost||connected||connecting)return;
    if(link is LanPartyLink){await open(code:invite);}
    else if(link is NearbyPartyLink){await search();}
    else{await open(code:invite);}
  }

  void _event(LinkEvent e){
    if(closed)return;
    switch(e.type){
      case 'found':discovered[e.peer]=e.data?.toString()??e.peer;break;
      case 'lost':discovered.remove(e.peer);break;
      case 'verify':verification[e.peer]=e.data?.toString()??'';break;
      case 'connected':
        verification.remove(e.peer);
        if(isHost){if(_member(e.peer)==null){_pending[e.peer]=_clock.elapsedMilliseconds;}}
        else {
          if(hostPeer.isNotEmpty&&hostPeer!=e.peer){unawaited(link.disconnect(e.peer));break;}
          hostPeer=e.peer;
          unawaited(_send(e.peer,{'type':'join','token':resumeToken,'name':nickname,'version':1}));
        }
        break;
      case 'disconnected':
        verification.remove(e.peer);discovered.remove(e.peer);
        _pending.remove(e.peer);_sequence.remove(e.peer);_seen.remove(e.peer);_heartbeats.remove(e.peer);
        if(isHost){
          final member=_member(e.peer);
          if(member!=null){
            member.peer='';member.ready=false;
            if(round==null&&!roomStarted)members.remove(member.id);
            else round?.pause();
            _publish();
          }
        }else if(hostPeer==e.peer){connected=false;hostPeer='';error='host_disconnected';}
        break;
      case 'packet':
        if(e.data is Packet)_receive(e.peer,e.data as Packet);
        return;
      case 'error':
        final message=e.data?.toString()??'connection_failed';
        error=message;break;
    }
    _notify();
  }
  RoomMember? _member(String peer){
    if(peer.isEmpty)return null;
    for(final p in members.values)if(p.peer==peer)return p;
    return null;
  }
  void _receive(String peer,Packet p){
    // Ordered authenticated transport + per-connection monotonic sequences.
    final sender=p['sender'];final number=p['seq'];
    if(sender is! String||sender.length<20||sender.length>64||number is! int||number<1)return;
    if(isHost&&_member(peer)==null&&(!_pending.containsKey(peer)||p['type']!='join'))return;
    if(!isHost&&peer!=hostPeer)return;
    final currentMember=isHost?_member(peer):null;
    if(currentMember!=null&&(p['session']!=sessionId||sender!=currentMember.token))return;
    if(isHost&&p['type']=='join'&&sender!=p['token'])return;
    if(_seen[peer]!=null&&_seen[peer]!=sender)return;
    if(number<=(_sequence[peer]??0))return;
    if(isHost){
      _seen[peer]=sender;_sequence[peer]=number;
      switch(p['type']){
        case 'join':_join(peer,p);return;
        default:break;
      }
      final member=_member(peer);
      if(member==null||p['session']!=sessionId)return;
      _heartbeats[peer]=_clock.elapsedMilliseconds;
      _hostInput(member.id,p);
    }else{
      if(peer!=hostPeer)return;
      if(p['type']=='reject'){error=p['reason']?.toString()??'connection_failed';_notify();unawaited(link.disconnect(peer));return;}
      if(p['type']!='state'||p['snapshot'] is! Map)return;
      final raw=p['snapshot'] as Map;if(raw.keys.any((k)=>k is! String))return;
      final snap=Map<String,dynamic>.from(raw);
      final version=snap['revision'];
      if(version is! int||version<=lastRevision||snap['me'] is! int)return;
      final incoming=parseRoomRoster(snap);
      if(incoming==null)return;
      final newSession=p['session'];
      if(newSession is! String)return;
      if(me>=0&&newSession!=sessionId){error='connection_failed';unawaited(link.disconnect(peer));return;}
      _seen[peer]=sender;_sequence[peer]=number;
      roster=incoming;sessionId=newSession;me=snap['me'] as int;lastRevision=version;state=snap;
      lastHostPacket=DateTime.now().millisecondsSinceEpoch;_lastHostMicros=_clock.elapsedMicroseconds;connected=true;error='';
      _notify();
    }
  }
  void _join(String peer,Packet p){
    if(_member(peer)!=null)return;
    final token=p['token'],name=p['name'];
    if(p['version']!=1||token is! String||token.length<20||token.length>64||name is! String||name.trim().isEmpty||name.length>28){
      _reject(peer,'invalid_invite');return;
    }
    // A reconnect cannot steal an active seat. The opaque resume token goes
    // only to the host on an authenticated link and is never in snapshots.
    for(final member in members.values){
      if(member.token==token){
        if(member.online){_reject(peer,'seat_in_use');return;}
        member.peer=peer;member.ready=true;member.available=true;_heartbeats[peer]=_clock.elapsedMilliseconds;_pending.remove(peer);
        if(!paused)round?.resume();
        _publish();return;
      }
    }
    if(roomStarted||members.length>=10){_reject(peer,'room_full_or_started');return;}
    final id=nextId++;
    members[id]=RoomMember(id,name.trim(),token,peer:peer);
    _heartbeats[peer]=_clock.elapsedMilliseconds;_pending.remove(peer);_publish();
  }
  void _reject(String peer,String reason){
    unawaited(()async{await _send(peer,{'type':'reject','reason':reason});await link.disconnect(peer);}());
  }
  Future<void> _send(String peer,Packet p) async {
    if(closed)return;
    try{await link.send(peer,{...p,'sender':resumeToken,'seq':++sequence,'session':sessionId});}
    catch(_){if(!closed){error='connection_failed';_notify();}}
  }
  void _hostInput(int id,Packet p){
    if(p['type']=='heartbeat')return;
    if(p['type']=='availability'){
      if(p['value'] is! bool)return;
      members[id]?.available=p['value']==true;
      if(paused)round?.pause();else round?.resume();
      _publish();return;
    }
    if(p['type']=='leave'){
      if(id!=0){
        if(!roomStarted){members.remove(id);_publish();}
        else{members[id]?.peer='';round?.pause();_publish();}
      }
      return;
    }
    if(p['type']=='ready'&&!roomStarted){
      if(p['value'] is! bool)return;
      members[id]?.ready=p['value']==true;_publish();return;
    }
    if(p['type']=='action'&&round!=null&&p['round']==roundNo){
      if(p['phase'] is! int||p['action'] is! String)return;
      final oldPhase=round!.phase;
      if(round!.act(id,p['phase'] as int,p['action'] as String,p['value'])||round!.phase!=oldPhase||round!.result!=null){
        _settle();_publish();
      }
    }
  }
  void ready(bool value){
    if(me<0||closed||!connected)return;
    final p={'type':'ready','value':value};
    if(isHost)_hostInput(me,p);else unawaited(_send(hostPeer,p));
  }
  void action(String action,[dynamic value]){
    final r=state?['round'];
    if(r is! Map||!connected||closed||r['paused']==true)return;
    final p={'type':'action','round':state!['roundNo'],'phase':r['phase'],'action':action,'value':value};
    if(isHost)_hostInput(me,p);else unawaited(_send(hostPeer,p));
  }

  void start(int id,{int rounds=1}){
    if(!isHost||!connected||!allReady||roomStarted)return;
    if(rounds<1||rounds>15)return;
    final selected=available.where((g)=>g.id==id);
    if(id!=0&&selected.isEmpty)return;
    queue=id==0?chooseGames(available,playerCount,rounds,Random()).map((g)=>g.id).toList():[id];
    if(queue.isEmpty)return;
    roomStarted=true;ledger=SessionScores(players);queueIndex=0;_startNext();
  }
  void _startNext(){
    roundNo++;round=PartyRound(queue[queueIndex],players);
    if(paused)round!.pause();_publish();
  }
  void next(){
    if(!isHost||round?.result==null||paused)return;
    if(queueIndex+1<queue.length){queueIndex++;_startNext();}
    else reset();
  }
  void reset(){
    if(!isHost)return;
    round=null;roomStarted=false;queue=[];queueIndex=0;ledger=null;
    members.removeWhere((id,m)=>!m.online);
    for(final p in members.values)p.ready=p.id==0;
    _publish();
  }
  void skip(){
    if(!isHost||round==null||round!.result!=null)return;
    round!.finish(GameResult(skipped:true));_settle();_publish();
  }
  void kick(int id){
    if(!isHost||id==0||roomStarted)return;
    final peer=members.remove(id)?.peer;
    if(peer!=null&&peer.isNotEmpty)unawaited(link.disconnect(peer));
    _publish();
  }
  void _settle(){final r=round?.result;if(r!=null)ledger?.settle(roundNo,r,players);}
  void _tick(){
    if(closed)return;
    if(!isHost){
      if(!foreground)return;
      if(connected&&foreground&&_clock.elapsedMicroseconds-_lastHeartbeatMicros>=2000000){
        lastHeartbeat=DateTime.now();_lastHeartbeatMicros=_clock.elapsedMicroseconds;unawaited(_send(hostPeer,{'type':'heartbeat'}));
      }
      if(connected&&_clock.elapsedMicroseconds-_lastHostMicros>10000000){
        connected=false;error='host_disconnected';
        final old=hostPeer;hostPeer='';if(old.isNotEmpty)unawaited(link.disconnect(old));_notify();
      }
      return;
    }
    final current=DateTime.now();final elapsed=_clock.elapsedMilliseconds;
    for(final p in _heartbeats.entries.where((e)=>elapsed-e.value>15000).toList()){
      _heartbeats.remove(p.key);_event(LinkEvent('disconnected',p.key));unawaited(link.disconnect(p.key));
    }
    for(final p in _pending.entries.where((e)=>elapsed-e.value>12000).toList()){
      _pending.remove(p.key);unawaited(link.disconnect(p.key));
    }
    if(round?.tick()==true){_settle();_publish();}
    else if(current.difference(lastSnapshot).inMilliseconds>=1000)_publish();
  }
  Packet _snapshot(int id)=>{'revision':revision,'me':id,'roundNo':roundNo,'roomStarted':roomStarted,'queueIndex':queueIndex,'queueLength':queue.length,
    'players':players.map((p)=>p.toJson()).toList(),'ready':{for(final m in members.values)'${m.id}':m.ready},
    'online':{for(final m in members.values)'${m.id}':m.online},
    'scores':ledger?.scores.map((k,v)=>MapEntry('$k',v))??{},
    'paused':round?.paused??false, 'round':round?.viewFor(id)};
  void _publish(){
    if(closed||!isHost||!connected)return;
    lastSnapshot=DateTime.now();revision++;
    state=_snapshot(0);
    for(final m in members.values){
      if(m.id!=0&&m.online) unawaited(_send(m.peer,{'type':'state','snapshot':_snapshot(m.id)}));
    }
    _notify();
  }
  void suspend(){
    if(closed||!foreground)return;foreground=false;
    if(isHost){round?.pause();_publish();}
    else if(connected)unawaited(_send(hostPeer,{'type':'availability','value':false}));
    link.setForeground(false);
  }
  void resumeForeground(){
    if(closed||foreground)return;foreground=true;link.setForeground(true);
    if(isHost){if(!paused)round?.resume();_publish();}
    else if(connected)unawaited(_send(hostPeer,{'type':'availability','value':true}));
  }
  void _notify(){if(!closed)notifyListeners();}
  Future<void> shutdown() async {
    if(closed)return;
    closed=true;timer.cancel();_clock.stop();
    if(!isHost&&connected&&hostPeer.isNotEmpty){
      try{await link.send(hostPeer,{'type':'leave','sender':resumeToken,'seq':++sequence,'session':sessionId}).timeout(const Duration(milliseconds:500));}catch(_){}
    }
    await subscription.cancel();await link.close();
  }
  @override
  void dispose(){unawaited(shutdown());super.dispose();}
}

class RoomMember {
  RoomMember(this.id,this.name,this.token,{required this.peer,this.ready=false});
  final int id;
  final String name,token;
  String peer;
  bool ready;
  bool available=true;
  bool get online=>peer.isNotEmpty;
  Player get player=>Player(id,name,[0xffd6ff54,0xff7fa1ff,0xffff83a1,0xff6de3b3,0xffffc36e,0xffbe9fff,0xff5bdadf,0xfff99bf8,0xfff1ef8d,0xff9cc3a4][id%10]);
}

/// Validate a complete candidate before changing the client's existing roster.
List<Player>? parseRoomRoster(Packet snapshot){
  final raw=snapshot['players'],me=snapshot['me'];
  if(raw is! List||raw.isEmpty||raw.length>10||me is! int)return null;
  final result=<Player>[],seen=<int>{};
  for(final item in raw){
    if(item is! Map)return null;
    final id=item['id'],name=item['name'],color=item['color'];
    if(id is! int||id<0||id>0x7fffffff||!seen.add(id)||name is! String||name.trim().isEmpty||name.length>28||color is! int||color<0||color>0xffffffff)return null;
    result.add(Player(id,name,color));
  }
  if(!seen.contains(me))return null;
  if(snapshot['revision'] is! int||snapshot['roundNo'] is! int||snapshot['queueIndex'] is! int||snapshot['queueLength'] is! int||snapshot['roomStarted'] is! bool)return null;
  final round=snapshot['round'];
  if(round!=null){
    if(round is! Map||!PartyRound.gameIds.contains(round['game'])||round['phase'] is! int||round['stage'] is! String||round['buttons'] is! List)return null;
    final buttons=round['buttons'] as List;if(buttons.length>40||buttons.any((b)=>b is! Map||b['action'] is! String||b['label'] is! List))return null;
    if(round['stage']=='result'){
      final result=round['result'];if(result is! Map||result['winners'] is! List||result['losers'] is! List||result['scores'] is! Map||result['note'] is! String||result['skipped'] is! bool)return null;
      final w=result['winners'] as List,l=result['losers'] as List;
      if(w.any((v)=>v is! int||!seen.contains(v))||l.any((v)=>v is! int||!seen.contains(v))||w.any(l.contains))return null;
    }
  }
  final scores=snapshot['scores'];
  if(scores is! Map||scores.entries.any((e)=>e.key is! String||!seen.contains(int.tryParse(e.key as String))||e.value is! int||(e.value as int)<0))return null;
  return result;
}
