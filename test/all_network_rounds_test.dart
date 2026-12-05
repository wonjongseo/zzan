import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:zzan/domain/catalog.dart';
import 'package:zzan/domain/game.dart';
import 'package:zzan/multiplayer/party_round.dart';
import 'package:zzan/multiplayer/party_room.dart';

List<Player> roster(int n)=>List.generate(n,(i)=>Player(i,'P$i',0xffffffff));

void main(){
  for(final game in games){
    for (final playerCount in {game.minPlayers, 10}) {
    test('network game ${game.id} with $playerCount players progresses to a genuine terminal result',(){
      var now=1000;
      final r=PartyRound(game.id,roster(playerCount),random:Random(game.id),now:()=>now);
      void act(int p,String action,[dynamic value]){
        expect(r.act(p,r.phase,action,value),isTrue,reason:'game ${game.id} stage ${r.stage} action $action by $p');
      }
      void expire(){expect(r.deadline,greaterThan(0));now=r.deadline;expect(r.tick(),isTrue);}
      final ids=r.ids;
      expect(r.act(-1,r.phase,'bad',null),isFalse);
      expect(r.act(r.host,r.phase-1,'bad',null),isFalse);
      r.pause();expect(r.act(r.host,r.phase,'bad',null),isFalse);r.resume();
      if(r.localSkill){
        for(final p in ids){expect(r.act(p,r.phase,'skillScore',double.nan),isFalse);act(p,'skillScore',p==0?1:2);}
      }else{
        switch(game.id){
          case 1:
            for(var i=1;i<=99;i++){act(r.active,'clap',clapCount(i));}
            expect(r.result!.winners,ids.toSet());break;
          case 2:
            while(r.result==null){act(r.active,'add',min(3,32-r.count));}break;
          case 3:
            act(ids[0],'tap');now+=100;act(ids[1],'tap');expect(r.result!.losers,{ids[0],ids[1]});break;
          case 4:
            for(var i=0;i<ids.length*2;i++){act(r.active,'stack');}break;
          case 5:case 6:case 8:case 9:case 10:
            for(var i=0;i<12;i++){expire();act(r.host,'judgeOk');}break;
          case 7:
            act(r.active,'begin');act(r.active,'tap');expire();expect(r.target,2);
            act(r.active,'begin');expire();break;
          case 21:case 25:act(r.host,'draw');break;
          case 22:act(r.host,'begin');act(r.active,'passBomb');expire();break;
          case 23:act(r.active,'switch',r.secret);break;
          case 24:act(ids[0],'ready');act(ids[1],'ready');act(r.host,'draw');break;
          case 26:act(r.active,'guess',r.secret);break;
          case 28:act(r.host,'roll');act(r.host,'finish');break;
          case 29:for(var i=0;i<ids.length;i++){act(ids[i],'vote',ids[(i+1)%ids.length]);}break;
          case 30:act(r.active,'pour',100);break;
          case 31:case 32:case 37:case 38:
            for(final p in ids){if(game.id==38){act(p,'answer','answer$p');}else{act(p,'ready');}}
            if(game.id==32){act(r.secret,'vote',ids.firstWhere((p)=>p!=r.secret));}
            expire();
            final voters=game.id==32?List<int>.of(r.alive):ids;
            for(final p in voters){act(p,'vote',p==r.secret?voters.firstWhere((v)=>v!=p):r.secret);}
            expect(r.result!.losers,{r.secret});break;
          case 33:case 34:
            for(final p in ids){act(p,'ready');}expire();
            for(final p in ids){act(p,'choice',p==0?1:0);}break;
          case 35:
            act(r.host,'truth','one\ntwo\nthree');act(r.host,'lie',1);
            for(final p in ids.skip(1)){act(p,'choice',1);}break;
          case 36:for(var i=0;i<ids.length;i++){act(ids[i],'vote',ids[(i+1)%ids.length]);}break;
          case 39:
            for(final p in ids){act(p,'choice',0);}for(final p in ids){act(p,'choice',0);}break;
          case 40:
            act(r.host,'choice',0);for(final p in ids.skip(1)){act(p,'choice',0);}break;
          case 41:
            for(var i=0;i<5;i++){for(final p in ids){act(p,'choice',p==0?1:0);}}break;
          case 42:case 47:for(final p in ids){act(p,'choice',0);}break;
          case 43:for(var i=0;i<ids.length;i++){act(r.active,'next');}break;
          case 44:
            for(var i=0;i<20;i++){act(r.active,'word','fruit$i');act(r.host,'wordOk');}break;
          case 45:
            for(var i=0;i<20;i++){act(r.active,'word','a${i}a');}break;
          case 46:
            act(ids[0],'begin');act(ids[0],'correct');expire();act(ids[1],'begin');expire();break;
          case 48:
            for(var i=0;i<ids.length;i++){if(i.isEven){act(r.active,'drawRelay',[[.2,.2],[.5,.5],null]);}else{act(r.active,'guessRelay','apple');}}break;
          case 49:
            for(var i=0;i<ids.length;i++){act(r.active,'begin');act(r.active,'correct');}break;
          case 50:
            for(var i=0;i<ids.length;i++){act(r.active,'begin');expire();act(r.host,'correct');}break;
          default:fail('uncovered ${game.id}');
        }
      }
      expect(r.result,isNotNull);
      final result=r.result!;
      expect(result.winners.every(ids.contains),isTrue);
      expect(result.losers.every(ids.contains),isTrue);
      expect(result.winners.intersection(result.losers),isEmpty);
      expect(r.act(r.host,r.phase,'clap',0),isFalse);
      expect(r.tick(),isFalse);
      for(final p in ids){expect(r.viewFor(p)['stage'],'result');}
      final ledger=SessionScores(r.players);expect(ledger.settle(0,result,r.players),isTrue);
      final scores=Map.of(ledger.scores);expect(ledger.settle(0,result,r.players),isFalse);expect(ledger.scores,scores);
    });
    }
  }
  test('integer buttons reject numeric double impostors without throwing',(){
    final r=PartyRound(2,roster(2));expect(r.act(0,r.phase,'add',1.0),isFalse);expect(r.count,1);expect(r.act(0,r.phase,'add',1),isTrue);
    final s=PartyRound(23,roster(2));expect(s.act(0,s.phase,'switch',s.secret.toDouble()),isFalse);expect(s.result,isNull);
  });
  test('all failed mission reports are losses, not a shared win',(){
    for(final id in [33,34]){
      final r=PartyRound(id,roster(3));
      for(final p in r.ids){expect(r.act(p,r.phase,'ready',null),isTrue);}
      expect(r.act(r.host,r.phase,'next',null),isTrue);
      for(final p in r.ids){expect(r.act(p,r.phase,'choice',0),isTrue);}
      expect(r.result!.winners,isEmpty);
      expect(r.result!.losers,{0,1,2});
    }
  });
  test('positive votes never penalize unselected participants',(){
    final r=PartyRound(36,roster(3));
    for(final p in r.ids){expect(r.act(p,r.phase,'vote',p==0?1:0),isTrue);}
    expect(r.result!.winners,{0});
    expect(r.result!.losers,isEmpty);
    expect(r.result!.scores,{0:2,1:1,2:0});
  });
  test('incorrect guesses lose in Two Truths and Bluff Box',(){
    for(final id in [35,40]){
      final r=PartyRound(id,roster(3));
      if(id==35){
        expect(r.act(0,r.phase,'truth','One\none\nThree'),isFalse);
        expect(r.act(0,r.phase,'truth','One\nTwo\nThree'),isTrue);
        expect(r.act(0,r.phase,'lie',1),isTrue);
      }else{expect(r.act(0,r.phase,'choice',1),isTrue);}
      expect(r.act(1,r.phase,'choice',0),isTrue);
      expect(r.act(1,r.phase,'choice',1),isFalse);
      expect(r.act(2,r.phase,'choice',1),isTrue);
      expect(r.result!.winners,{2});
      expect(r.result!.losers,{1});
    }
  });
  test('five fingers eliminates zero and all survivors win',(){
    final r=PartyRound(41,roster(3));
    for(var step=0;step<5;step++){
      for(final p in r.ids){
        expect(r.act(p,r.phase,'choice',p==0||(p==1&&step<2)?1:0),isTrue);
      }
    }
    expect(r.result!.scores,{0:0,1:3,2:5});
    expect(r.result!.winners,{1,2});
    expect(r.result!.losers,{0});
  });
  test('duplicate participant IDs cannot start a round',(){
    expect(()=>PartyRound(2,[const Player(1,'A',0),const Player(1,'B',0)]),throwsArgumentError);
  });
  test('invalid skill units and ties are consistent',(){
    final r=PartyRound(11,roster(2));
    for(final v in [10001,-1,0.5,double.infinity,'1']){expect(r.act(0,r.phase,'skillScore',v),isFalse);}
    expect(r.act(0,r.phase,'skillScore',300),isTrue);expect(r.act(1,r.phase,'skillScore',300),isTrue);
    expect(r.result!.winners,{0,1});expect(r.result!.losers,isEmpty);
    expect(validSkillScore(15,8),isFalse);expect(validSkillScore(20,8001),isFalse);
  });
  test('host snapshots cannot partially replace valid roster with malformed input',(){
    final snapshot=<String,dynamic>{'revision':1,'me':0,'roundNo':0,'queueIndex':0,'queueLength':0,'roomStarted':false,'players':roster(2).map((p)=>p.toJson()).toList(),'scores':<String,int>{}};
    expect(parseRoomRoster(snapshot),hasLength(2));
    expect(parseRoomRoster({...snapshot,'me':99}),isNull);
    expect(parseRoomRoster({...snapshot,'players':[roster(2)[0].toJson(),roster(2)[0].toJson()]}),isNull);
    expect(parseRoomRoster({...snapshot,'scores':{'99':1}}),isNull);
    expect(parseRoomRoster({...snapshot,'round':{'game':999,'phase':0,'stage':'play','buttons':[]}}),isNull);
  });
  test('word judge and bomb deadlines end rather than stall',(){
    var time=1000;
    final r=PartyRound(44,roster(2),now:()=>time);
    expect(r.act(r.active,r.phase,'word','apple'),isTrue);time=r.deadline;expect(r.tick(),isTrue);expect(r.result!.skipped,isTrue);expect(r.result!.losers,isEmpty);
    final b=PartyRound(22,roster(2),now:()=>time);expect(b.act(0,b.phase,'begin',null),isTrue);time=b.deadline;expect(b.tick(),isTrue);expect(b.result!.losers,{0});
  });
}
