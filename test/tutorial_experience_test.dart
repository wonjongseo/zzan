import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zzan/core/services.dart';
import 'package:zzan/domain/catalog.dart';
import 'package:zzan/domain/game.dart';
import 'package:zzan/domain/game_variant.dart';
import 'package:zzan/domain/gesture_physics.dart';
import 'package:zzan/domain/tutorial_script.dart';
import 'package:zzan/games/game_screen.dart';
import 'package:zzan/ui/tutorial_player.dart';
import 'package:zzan/ui/tutorial_scene.dart';

void main() {
  tearDown(() => Get.reset());
  test('all 50 unique localized storyboards have exactly three captions', () {
    expect(tutorialScripts.keys.toSet(), games.map((g) => g.id).toSet());
    for (final script in tutorialScripts.values) {
      for (final localized in [script.ko, script.ja, script.en]) {
        final parts=localized.split('|');
        expect(parts.length, 3);
        expect(parts.every((p)=>p.trim().isNotEmpty), isTrue);
      }
    }
    expect(tutorialScripts.values.map((s)=>s.ko).toSet().length, 50);
    expect(challengeGames.length,11);
    for (final id in challengeGames) {
      expect(challengeDescription(id),isNotEmpty);
    }
  });

  test('timeline ends on a valid third chapter and can seek', () {
    expect(const TutorialTimeline(0).chapter,0);
    expect(const TutorialTimeline(.5).chapter,1);
    expect(const TutorialTimeline(.5).progress,.5);
    expect(const TutorialTimeline(1).chapter,2);
    expect(const TutorialTimeline(1).progress,1);
    expect(const TutorialTimeline(-1).chapter,0);
  });

  test('cap collisions, visual landing and scoring use the same path', () {
    const flick=FlickInput(x:.5,y:.84,dx:0,dy:-.45,vx:0,vy:-4);
    final standard=CapShot.from(flick)!;
    final hard=CapShot.from(flick,challenge:true)!;
    expect(hard.y,greaterThan(.51));
    expect(hard.bounces,isNotEmpty);
    expect(hard.score,greaterThan(standard.score));
    for (final shot in [standard,hard]) {
      expect(shot.positionAt(0),(x:CapShot.startX,y:CapShot.startY));
      expect(shot.positionAt(1),(x:shot.x,y:shot.y));
      for(var i=0;i<=100;i++) {
        final p=shot.positionAt(i/100);
        expect(p.x,inInclusiveRange(.10,.90));
        expect(p.y,inInclusiveRange(.09,CapShot.startY));
      }
    }
  });

  test('momentum is idempotent; no-result and skipped rounds preserve streaks', () {
    const players=[Player(0,'A',0xffd6ff54),Player(1,'B',0xffff6688)];
    final s=SessionScores(players);
    GameResult win(int id)=>GameResult.loser(1-id,players);
    s.settle(0,win(0),players);
    s.settle(1,win(0),players);
    expect(s.streaks[0],2);
    expect(s.lastStreak,{0});
    expect(s.settle(1,win(1),players),isFalse);
    s.settle(2,GameResult(skipped:true),players);
    s.settle(3,GameResult(),players);
    expect(s.streaks[0],2);
    s.settle(4,win(1),players);
    s.settle(5,win(1),players);
    s.settle(6,win(1),players);
    expect(s.lastComeback,1);
    expect(s.streaks[1],3);
    expect(s.streaks[0],0);
  });

  testWidgets('each storyboard paints all three scenes', (tester) async {
    for (final game in games) {
      for(final fraction in [.18,.5,.85]) {
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(
          child: SizedBox(width:320,height:176,child:CustomPaint(
            key:ValueKey((game.id,fraction)),
            painter:TutorialScene(game.id,TutorialTimeline(fraction)),
          )),
        ))));
        expect(tester.takeException(),isNull,reason:'game ${game.id} / $fraction');
      }
    }
  });

  testWidgets('reduced motion does not autoplay; chapters are directly selectable', (tester) async {
    SharedPreferences.setMockInitialValues({'reduced':true,'locale':'en'});
    Get.testMode=true;
    final settings=Get.put(AppSettings(await SharedPreferences.getInstance()));
    Get.put(FeedbackService(settings));
    await tester.pumpWidget(GetMaterialApp(locale:const Locale('en'),home:Scaffold(
      body:TutorialPlayer(game:games.first),
    )));
    await tester.pump(const Duration(seconds:6));
    expect(find.text(tutorialScripts[1]!.captions.first),findsOneWidget);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip,'Result'));
    await tester.tap(find.widgetWithText(ChoiceChip,'Result'));
    await tester.pumpAndSettle();
    expect(find.text(tutorialScripts[1]!.captions.last),findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('practice result returns to guide and real game starts fresh', (tester) async {
    SharedPreferences.setMockInitialValues({'reduced':true,'locale':'en','sfx':false,'bgm':false,'haptic':false});
    Get.testMode=true;
    final settings=Get.put(AppSettings(await SharedPreferences.getInstance()));
    Get.put(FeedbackService(settings));
    const players=[Player(0,'Real A',0xffd6ff54),Player(1,'Real B',0xffff6688)];
    await tester.pumpWidget(GetMaterialApp(locale:const Locale('en'),home:GameScreen(game:games[1],players:players)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('start-practice')));
    await tester.pumpAndSettle();
    expect(find.text('Practice 1'),findsOneWidget);
    for (var n=1;n<=28;n+=3) {
      final button=find.text('$n · ${n+1} · ${n+2}');
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
    }
    final end=find.text('31');
    await tester.ensureVisible(end);
    await tester.tap(end);
    await tester.pumpAndSettle();
    expect(find.text('Practice result · not scored'),findsOneWidget);
    expect(settings.history,isEmpty);
    final guide=find.text('Return to guide');
    await tester.ensureVisible(guide);
    await tester.tap(guide);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start game'));
    await tester.pumpAndSettle();
    expect(find.text('Real A'),findsOneWidget);
    expect(find.text('1 · 2 · 3'),findsOneWidget);
    expect(find.text('Practice 1'),findsNothing);
    expect(settings.history,isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
