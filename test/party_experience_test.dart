import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zzan/core/services.dart';
import 'package:zzan/domain/catalog.dart';
import 'package:zzan/domain/game_guide.dart';
import 'package:zzan/ui/party_art.dart';
import 'package:zzan/ui/party_effects.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all 50 games have three substantive steps in all three languages', () {
    expect(gameGuides.keys.toSet(), games.map((g) => g.id).toSet());
    for (final g in games) {
      final guide = gameGuides[g.id]!;
      for (final value in [guide.ko, guide.ja, guide.en]) {
        final steps = value.split('|');
        expect(steps, hasLength(3), reason: 'game ${g.id}');
        expect(steps.every((s) => s.trim().length > 8), isTrue, reason: 'game ${g.id}: $value');
      }
    }
  });

  testWidgets('all original illustrations paint at full and compact size', (
    t,
  ) async {
    for (int id = 0; id <= 50; id++) {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                PartyArt(id: id, height: 156),
                PartyArt(id: id, height: 64, width: 64, compact: true),
              ],
            ),
          ),
        ),
      );
      expect(t.takeException(), isNull, reason: 'art $id');
    }
  });

  testWidgets('native event routing and previews honor independent settings', (
    t,
  ) async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = Get.put(AppSettings(prefs));
    final fx = Get.put(FeedbackService(settings));
    final calls = <MethodCall>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(FeedbackService.channel, (call) async {
      calls.add(call);
      return true;
    });
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FeedbackSurface(
            service: fx,
            child: const Center(child: Text('test')),
          ),
        ),
      ),
    );
    await fx.emit(FeedbackKind.celebration);
    await t.pumpAndSettle();
    expect(calls.map((c) => c.method), containsAll(['play', 'sound']));
    expect(fx.visual.value?.kind, FeedbackKind.celebration);
    await fx.startMusic();
    expect(calls.last.method, 'music');
    expect(calls.last.arguments['enabled'], true);
    await fx.stopMusic();
    expect(calls.last.arguments['enabled'], false);
    settings.haptic.value = false;
    settings.sfx.value = false;
    await t.pump();
    calls.clear();
    await fx.emit(FeedbackKind.correct);
    await t.pumpAndSettle();
    expect(calls, isEmpty);
    expect(await fx.previewHaptic(), false);
    expect(await fx.previewSound(), false);
    await t.pumpWidget(const SizedBox.shrink());
    Get.reset();
    messenger.setMockMethodCallHandler(FeedbackService.channel, null);
  });
}
