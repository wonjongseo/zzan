import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:zzan/domain/catalog.dart';
import 'package:zzan/domain/game.dart';
import 'package:zzan/multiplayer/party_link.dart';
import 'package:zzan/multiplayer/party_room.dart';
import 'package:zzan/multiplayer/party_round.dart';

List<Player> roster(int count)=>List.generate(count,(i)=>Player(i,'Player $i',0xffffffff));

void main(){
  test('only local transports are offered',(){
    expect(LinkMode.values,[LinkMode.lan,LinkMode.nearby]);
  });
  test('all 50 games have an eligible multiplayer projection',(){
    expect(PartyRound.gameIds, games.map((g)=>g.id).toSet());
    for(final game in games){
      final players=roster(game.minPlayers);
      final round=PartyRound(game.id,players,random:Random(1));
      for(final p in players){
        final view=round.viewFor(p.id);
        expect(view['game'],game.id);
        expect(view['buttons'],isA<List>());
        expect(jsonDecode(jsonEncode(view)),isA<Map>());
      }
    }
  });
  test('private role snapshots never include another player card or secret id',(){
    final round=PartyRound(31,roster(5),random:Random(2));
    for(final p in round.players){
      final view=round.viewFor(p.id);
      expect(view['private'],round.private[p.id]);
      expect(view.containsKey('secret'),false);
      expect(view.containsKey('roles'),false);
      expect(view.containsKey('choices'),false);
      if(p.id!=round.secret)expect((view['private'] as List).first,isNot('비밀 역할'));
    }
  });
  test('only current turn and phase can submit; paused deadline is preserved',(){
    var now=1000;
    final round=PartyRound(1,roster(2),now:()=>now);
    expect(round.act(1,round.phase,'clap',0),false);
    final phase=round.phase;
    expect(round.act(0,phase,'clap',0),true);
    expect(round.act(0,phase,'clap',0),false);
    now+=1000;round.pause();
    final before=round.remaining;
    now+=20000;expect(round.tick(),false);
    expect(round.remaining,before);
    round.resume();expect(round.remaining,before);
    now+=before;expect(round.tick(),true);
    expect(round.result!.losers,contains(1));
  });
  test('skill scores cannot be sent twice or out of range',(){
    final round=PartyRound(11,roster(2));
    expect(round.act(0,round.phase,'skillScore',double.nan),false);
    expect(round.act(0,round.phase,'skillScore',100),true);
    expect(round.act(0,round.phase,'skillScore',50),false);
    expect(round.act(1,round.phase,'skillScore',200),true);
    expect(round.result!.winners,{0});
  });
  test('room join, ready, start, reconnect and settling are host-owned',() async {
    final h=_MemoryLink('guest'),g=_MemoryLink('host');h.other=g;g.other=h;
    final host=PartyRoom(h,isHost:true,nickname:'Host'),guest=PartyRoom(g,isHost:false,nickname:'Guest');
    addTearDown(()async{await guest.shutdown();await host.shutdown();guest.dispose();host.dispose();});
    await host.open();await guest.open(code:host.invite);await _flush();
    expect(host.playerCount,2);expect(guest.connected,true);
    guest.ready(true);await _flush();expect(host.allReady,true);
    host.start(11);await _flush();expect(guest.state!['round']['game'],11);
    // A spoofed sender cannot consume the legitimate guest sequence.
    await g.send('host',{'type':'action','sender':'invalid-token-invalid-token','seq':999999,'session':host.sessionId,'round':host.roundNo,'phase':host.round!.phase,'action':'skillScore','value':1});
    await _flush();expect(host.round!.scores,isEmpty);
    host.action('skillScore',100);await _flush();
    await g.disconnect('host');await _flush();expect(host.round!.paused,true);
    await guest.reconnect();await _flush();
    expect(guest.connected,true);expect(host.round!.paused,false);
    expect(host.round!.scores[0],100);
    guest.action('skillScore',200);await _flush();
    expect(host.round!.result!.winners,{0});
    expect(guest.state!['round']['result']['winners'],[0]);
    expect(host.ledger!.scores[0],3);
    final total=Map.of(host.ledger!.scores);guest.action('skillScore',0);await _flush();expect(host.ledger!.scores,total);
    expect(guest.state!['scores'],total.map((k,v)=>MapEntry('$k',v)));
  });
}
Future<void> _flush() async {
  for(var i=0;i<8;i++)await Future<void>.delayed(Duration.zero);
}
class _MemoryLink extends PartyLink {
  _MemoryLink(this.peer);
  final String peer;
  late _MemoryLink other;
  bool connected=false;
  @override Future<String> host(String label) async=>'memory';
  @override Future<void> join(String invite) async{
    connected=true;other.connected=true;
    other.events.add(LinkEvent('connected',other.peer));
    events.add(LinkEvent('connected',peer));
  }
  @override Future<void> send(String peer,Map<String,dynamic> packet) async {
    if(connected&&other.connected&&!other.events.isClosed){
      other.events.add(LinkEvent('packet',other.peer,jsonDecode(jsonEncode(packet))));
    }
  }
  @override Future<void> disconnect(String peer) async{
    connected=false;other.connected=false;
    if(!events.isClosed)events.add(LinkEvent('disconnected',this.peer));
    if(!other.events.isClosed)other.events.add(LinkEvent('disconnected',other.peer));
  }
  @override Future<void> close() async{await disconnect(peer);await events.close();}
}
