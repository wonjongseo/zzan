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
