import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zzan/core/services.dart';
import 'package:zzan/domain/catalog.dart';
import 'package:zzan/domain/game.dart';
import 'package:zzan/domain/face_guide.dart';
import 'package:zzan/domain/house_rules.dart';
import 'package:zzan/domain/party_discovery.dart';
import 'package:zzan/domain/session_checkpoint.dart';
import 'package:zzan/domain/gesture_physics.dart';
import 'package:zzan/domain/rhythm.dart';
import 'package:zzan/ui/face_demo.dart';
import 'package:zzan/multiplayer/party_round.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  final players=[const Player(0,'A',0xff112233),const Player(1,'B',0xff334455),const Player(2,'C',0xff556677)];
  test('beat deadlines stay on a single origin and precision rejects off-grid taps',(){
    const grid=BeatGrid(90);expect(grid.at(90),60000000);expect(grid.indexAt(grid.at(7)),7);
    expect(grid.matches(grid.at(3,divisions:2)+50000,3),isTrue);
    expect(grid.matches(grid.at(3,divisions:2)+150000,3),isFalse);
    expect(medianReaction([220,180,10000]),220);expect(medianReaction([10000,10000,180]),10000);
  });
  testWidgets('named player presets persist and delete',(tester)async{
    Get.testMode=true;SharedPreferences.setMockInitialValues({});final prefs=await SharedPreferences.getInstance();
    var settings=Get.put(AppSettings(prefs));
    await settings.savePlayerPreset('Friends',['A','B','C','D']);
    await settings.savePlayerPreset('Couple',['A','B']);
    expect(settings.playerPresets.length,2);Get.delete<AppSettings>();
    settings=Get.put(AppSettings(prefs));expect(settings.playerPresets['Friends'],['A','B','C','D']);
    await settings.deletePlayerPreset('Friends');expect(settings.playerPresets.containsKey('Friends'),isFalse);
    await settings.clearPartyData();expect(prefs.containsKey('playerPresets'),isFalse);Get.reset();
  });
  test('35 physical guides have complete localized rules and examples',(){
    expect(faceGuides.length,35);
    for(final e in faceGuides.entries){
      expect(games.any((g)=>g.id==e.key),isTrue);
      for(final lang in [e.value.ko,e.value.ja,e.value.en]){
        expect(lang.split('|'),hasLength(3));
        expect(lang.split('|').every((s)=>s.trim().length>5),isTrue);
      }
      expect(e.value.frames.length,greaterThanOrEqualTo(3));
      for(var i=0;i<e.value.frames.length;i++)expect(e.value.frameAt(e.key,i),isNotEmpty);
    }
    expect(houseRules(7),hasLength(2));
  });
  test('discovery respects player count, duration, mood and game type',(){
    const filter=PartyFilter(players:2,minutes:5,faceOnly:true);
    final matches=games.where(filter.matches).toList();
    expect(matches,isNotEmpty);
    expect(matches.every((g)=>g.supports(2)&&estimatedMinutes(g.id)<=5&&faceGuides.containsKey(g.id)),isTrue);
    expect(filter.matches(games.firstWhere((g)=>g.id==5)),isFalse);
    expect(filter.matches(games.firstWhere((g)=>g.id==11)),isFalse);
    expect(const PartyFilter(mood:PartyMood.icebreaker).matches(games.firstWhere((g)=>g.id==36)),isTrue);
    for(final g in games)expect(estimatedMinutes(g.id),greaterThan(0));
  });
  test('session checkpoint round trips and invalid or completed records rejected',(){
    final cp=SessionCheckpoint(id:'s1',mode:'party',players:players,queue:games.take(2).toList(),round:1,scores:{0:3,1:1,2:0},streaks:{0:1,1:0,2:0},bracket:players);
    final decoded=SessionCheckpoint.parse(jsonDecode(jsonEncode(cp.toJson())))!;
    expect(decoded.round,1);
    expect(decoded.scores,{0:3,1:1,2:0});
    final ledger=SessionScores(decoded.players)..restore(decoded.scores,decoded.streaks,decoded.round);
    expect(ledger.settle(0,GameResult.loser(2,players),players),isFalse);
    expect(ledger.settle(1,GameResult.loser(2,players),players),isTrue);
    expect(ledger.scores[0],6);
    expect(SessionCheckpoint.parse({...cp.toJson(),'round':2}),isNull);
    expect(SessionCheckpoint.parse({...cp.toJson(),'scores':{'99':1}}),isNull);
    expect(SessionCheckpoint.parse({...cp.toJson(),'queue':[999]}),isNull);
  });
  test('cup is not capped at 12 and multiplayer validates turn and bounds',(){
    expect(pourAmount(3000),28);
    expect(pourAmount(100000),100);
    final r=PartyRound(30,players,random:Random(1));
    expect(r.act(1,r.phase,'pour',20),isFalse);
    expect(r.act(0,r.phase,'pour',101),isFalse);
    expect(r.act(0,r.phase,'pour',20),isTrue);
    expect(r.total,20);
    expect(r.act(1,r.phase,'pour',80),isTrue);
    expect(r.result!.losers,{1});
  });
  test('network nunchi waits for the simultaneous input window',(){
    var time=1000;
    final r=PartyRound(3,players,now:()=>time);
    expect(r.act(0,r.phase,'tap',null),isTrue);
    time+=500;
    expect(r.act(1,r.phase,'tap',null),isTrue);
    expect(r.result,isNull);
    time+=100;
    expect(r.act(2,r.phase,'tap',null),isTrue);
    expect(r.result!.losers,{1,2});
    final second=PartyRound(3,players,now:()=>time);
    second.act(0,second.phase,'tap',null);time+=500;
    second.act(1,second.phase,'tap',null);time+=181;
    expect(second.tick(),isTrue);
    expect(second.result!.losers,{2});
  });
  testWidgets('face gesture demonstrations render all frames without overflow',(tester)async{
    tester.view.devicePixelRatio=1;tester.view.physicalSize=const Size(320,568);addTearDown(tester.view.resetPhysicalSize);addTearDown(tester.view.resetDevicePixelRatio);
    for(final e in faceGuides.entries){
      for(var i=0;i<e.value.frames.length;i++){
        await tester.pumpWidget(MaterialApp(home:Scaffold(body:SingleChildScrollView(child:FaceDemo(id:e.key,frame:i)))));
        await tester.pump(const Duration(milliseconds:300));
        expect(tester.takeException(),isNull,reason:'game ${e.key}, frame $i');
      }
    }
  });
  testWidgets('custom content, recent games and privacy clearing persist',(tester)async{
    Get.testMode=true;SharedPreferences.setMockInitialValues({});
    final prefs=await SharedPreferences.getInstance();
    final s=Get.put(AppSettings(prefs));
    s.saveContent('customQuestions',s.customQuestions,['  A  ','A','B',' ']);
    s.played(1);s.played(2);s.played(1);
    await s.saveRuleVariant(7,2);
    expect(s.ruleVariant(7),2);
    expect(s.customQuestions.toList(),['A','B']);
    expect(s.recentGames.toList(),[1,2]);
    await s.clearPartyData();
    expect(s.recentGames,isEmpty);expect(s.customQuestions,isEmpty);
    expect(prefs.containsKey('customQuestions'),isFalse);
    expect(s.ruleVariant(7),0);
    Get.reset();
  });
}
