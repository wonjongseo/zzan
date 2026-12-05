// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zzan/core/ads.dart';
import 'package:zzan/core/services.dart';
import 'package:zzan/domain/catalog.dart';
import 'package:zzan/domain/game.dart';
import 'package:zzan/games/game_screen.dart';
import 'package:zzan/main.dart';

List<Player> playersFor(GameDef g) =>
    List.generate(g.minPlayers, (i) => Player(i, 'P${i + 1}', 0xffd6ff54));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({
      'haptic': false,
      'sfx': false,
      'bgm': false,
      'locale': 'en',
      'reduced': true,
    });
    final prefs = await SharedPreferences.getInstance();
    final settings = Get.put(AppSettings(prefs));
    Get.put(FeedbackService(settings));
    Get.put(AdService(prefs));
  });
  tearDown(() => Get.reset());

  Future<void> launch(WidgetTester t, GameDef g) async {
    await t.pumpWidget(
      GetMaterialApp(
        locale: const Locale('en'),
        theme: ThemeData.dark(),
        home: GameScreen(game: g, players: playersFor(g)),
      ),
    );
    await t.pumpAndSettle();
    final start = find.text('Start game');
    await t.ensureVisible(start);
    await t.tap(start);
    await t.pump();
    await t.pump(const Duration(milliseconds: 150));
  }

  for (final g in games) {
    testWidgets('game ${g.id}: ${g.en} opens, enters and skips without error', (
      t,
    ) async {
      await launch(t, g);
      expect(t.takeException(), isNull);
      await t.tap(find.byTooltip('Skip round'));
      await t.pumpAndSettle();
      expect(find.text('Round skipped'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump();
    });
  }

  for(final size in [const Size(320,568),const Size(640,360),const Size(1024,768)]){
    testWidgets('all games open and skip at $size with large text',(t)async{
      t.view.devicePixelRatio=1;t.view.physicalSize=size;
      addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
      for(final g in games){
        await t.pumpWidget(GetMaterialApp(locale:const Locale('en'),theme:ThemeData.dark(),builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:const TextScaler.linear(1.2)),child:child!),home:GameScreen(key:ValueKey(g.id),game:g,players:playersFor(g))));
        await t.pumpAndSettle();
        expect(t.takeException(),isNull,reason:'guide ${g.id} at $size');
        final start=find.text('Start game');await t.ensureVisible(start);await t.tap(start);await t.pumpAndSettle();
        expect(t.takeException(),isNull,reason:'play ${g.id} at $size');
        await t.tap(find.byTooltip('Skip round'));await t.pumpAndSettle();
        expect(find.text('Round skipped'),findsOneWidget,reason:'result ${g.id} at $size');
        expect(t.takeException(),isNull);
        await t.pumpWidget(const SizedBox.shrink());await t.pump();
      }
    });
  }
  testWidgets('reaction ranks only after each of three trials',(t)async{
    await launch(t,games[10]);
    for(var player=0;player<2;player++){
      for(var attempt=0;attempt<3;attempt++){
        final start=find.text('Start');await t.ensureVisible(start);await t.tap(start);await t.pump();
        final wait=find.text('WAIT');await t.ensureVisible(wait);await t.tap(wait);await t.pumpAndSettle();
        if(player==0||attempt<2)expect(find.text('Round results'),findsNothing);
      }
    }
    expect(find.text('Round results'),findsOneWidget);expect(find.text('10000'),findsNWidgets(2));
    await t.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('color trap has selectable shape-only mode',(t)async{
    await launch(t,games[13]);
    final mode=find.text('Shape mode');await t.ensureVisible(mode);await t.tap(mode);await t.pumpAndSettle();
    final start=find.text('Start');await t.ensureVisible(start);await t.tap(start);await t.pump();
    expect(find.text('● Circle'),findsOneWidget);expect(find.text('▲ Triangle'),findsOneWidget);
    await t.tap(find.byTooltip('Skip round'));await t.pumpAndSettle();await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('rotation during 31 preserves the active turn',(t)async{
    t.view.devicePixelRatio=1;t.view.physicalSize=const Size(390,844);addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
    await launch(t,games[1]);final first=find.text('1 · 2 · 3');await t.ensureVisible(first);await t.tap(first);await t.pump();
    t.view.physicalSize=const Size(844,390);await t.pumpAndSettle();final next=find.text('4 · 5 · 6');expect(next,findsOneWidget);await t.ensureVisible(next);await t.tap(next);await t.pump();expect(t.takeException(),isNull);
    await t.pumpWidget(const SizedBox.shrink());await t.pump();
  });
  testWidgets('word game keyboard and rotation preserve typed text',(t)async{
    t.view.devicePixelRatio=1;t.view.physicalSize=const Size(390,844);addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);addTearDown(t.view.resetViewInsets);
    await launch(t,games[44]);final field=find.byType(TextField);await t.ensureVisible(field);await t.enterText(field,'apple');
    t.view.viewInsets=const FakeViewPadding(bottom:260);await t.pumpAndSettle();expect(t.takeException(),isNull);
    t.view.physicalSize=const Size(844,390);t.view.viewInsets=const FakeViewPadding(bottom:120);await t.pumpAndSettle();expect(find.text('apple'),findsOneWidget);expect(t.takeException(),isNull);
    await t.pumpWidget(const SizedBox.shrink());await t.pump();
  });
  for(final gameId in [43,49,50]){
    testWidgets('game $gameId completes all player turns',(t)async{
      await launch(t,games[gameId-1]);
      Future<void> press(String label)async{final f=find.widgetWithText(FilledButton,label);await t.ensureVisible(f);await t.tap(f);await t.pump();}
      for(var i=0;i<games[gameId-1].minPlayers;i++){
        if(gameId==43){await press('Answered');}else{await press('Start');await press(i==0?'Correct':'Pass');}
      }
      await t.pumpAndSettle();expect(find.text('Round results'),findsOneWidget);expect(t.takeException(),isNull);
      await t.pumpWidget(const SizedBox.shrink());await t.pump();
    });
  }
  testWidgets('nunchi times out without assigning a false winner',(t)async{
    await launch(t,games[2]);
    await t.pump(const Duration(seconds:30));
    await t.pumpAndSettle();
    expect(find.text('Round results'),findsOneWidget);
    expect(find.text('Selected'),findsNWidgets(games[2].minPlayers));
    expect(find.text('🏆'),findsNothing);
    expect(t.takeException(),isNull);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
  });
  testWidgets('two truths rejects duplicate normalized statements',(t)async{
    await launch(t,games[34]);
    final ready=find.widgetWithText(FilledButton,'Ready');
    await t.ensureVisible(ready);await t.tap(ready);await t.pumpAndSettle();
    final fields=find.byType(TextField);
    expect(fields,findsNWidgets(3));
    for(var i=0;i<3;i++){
      await t.ensureVisible(fields.at(i));
      await t.enterText(fields.at(i),['One',' one ','Three'][i]);
    }
    final next=find.widgetWithText(FilledButton,'Next');
    await t.ensureVisible(next);await t.tap(next);await t.pumpAndSettle();
    expect(find.byType(TextField),findsNWidgets(3));
    expect(t.takeException(),isNull);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump();
  });
  testWidgets('369 timeout ends the round',(t)async{
    await launch(t,games[0]);final start=find.widgetWithText(FilledButton,'Start');await t.ensureVisible(start);await t.tap(start);await t.pump();await t.pump(const Duration(seconds:5));await t.pumpAndSettle();expect(find.text('Round results'),findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());await t.pump();
  });
  testWidgets('up-down binary search reaches a real result',(t)async{
    await launch(t,games[25]);for(var i=0;i<8&&find.text('Round results').evaluate().isEmpty;i++){final button=find.widgetWithText(FilledButton,'Guess');await t.ensureVisible(button);await t.tap(button);await t.pumpAndSettle();}
    expect(find.text('Round results'),findsOneWidget);expect(t.takeException(),isNull);await t.pumpWidget(const SizedBox.shrink());await t.pump();
  });
  testWidgets('31 reaches a real result', (t) async {
    await launch(t, games[1]);
    for (var n = 1; n <= 28; n += 3) {
      final button = find.text('$n · ${n + 1} · ${n + 2}');
      await t.ensureVisible(button);
      await t.tap(button);
      await t.pump();
    }
    await t.tap(find.text('31'));
    await t.pumpAndSettle();
    expect(find.text('Round results'), findsOneWidget);
    expect(find.text('Selected'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('369 wrong clap produces a loser', (t) async {
    await launch(t, games[0]);
    await t.tap(find.text('Start'));
    await t.pump();
    await t.tap(find.text('👏 × 1'));
    await t.pumpAndSettle();
    expect(find.text('Round results'), findsOneWidget);
    expect(find.text('Selected'), findsOneWidget);
  });

  testWidgets('tap sprint measures both players and ranks', (t) async {
    await launch(t, games[11]);
    await t.tap(find.text('Start'));
    await t.pump();
    await t.tap(find.text('0\nTAP'));
    await t.pump();
    await t.pump(const Duration(seconds: 5));
    await t.pump();
    await t.tap(find.text('Start'));
    await t.pump();
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.text('Round results'), findsOneWidget);
    expect(find.text('Selected'), findsOneWidget);
  });

  testWidgets('finger draw name fallback selects a participant', (t) async {
    await launch(t, games[23]);
    final b = find.text('Draw from participants');
    await t.ensureVisible(b);
    await t.tap(b);
    await t.pumpAndSettle();
    expect(find.text('Round results'), findsOneWidget);
    expect(find.text('Selected'), findsOneWidget);
  });

  testWidgets('five fingers reaches a result after five matches', (t) async {
    await launch(t, games[40]);
    for (int i = 0; i < 5; i++) {
      await t.tap(find.widgetWithText(CheckboxListTile, 'P1'));
      await t.pump();
      await t.tap(find.text('Confirm'));
      await t.pump();
    }
    await t.pumpAndSettle();
    expect(find.text('Round results'), findsOneWidget);
    expect(find.text('Selected'), findsOneWidget);
  });

  testWidgets('background timer interruption has no loss', (t) async {
    await launch(t, games[0]);
    await t.tap(find.text('Start'));
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await t.pump();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    await t.pump(const Duration(seconds: 10));
    await t.tap(find.text('End round and retry'));
    await t.pumpAndSettle();
    expect(find.text('Round skipped'), findsOneWidget);
  });

  testWidgets('home catalog and favorites work', (t) async {
    await t.pumpWidget(const ZzanApp());
    await t.pumpAndSettle();
    await t.tap(find.text('Games'));
    await t.pumpAndSettle();
    expect(find.text('369 Clap'), findsOneWidget);
    await t.tap(find.byIcon(Icons.favorite_border).first);
    await t.pumpAndSettle();
    expect(Get.find<AppSettings>().favorites.contains(1), isTrue);
    expect(t.takeException(), isNull);
  });
}
