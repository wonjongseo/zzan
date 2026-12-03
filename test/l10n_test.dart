import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zzan/core/l10n.dart';
import 'package:zzan/core/services.dart';
import 'package:zzan/domain/catalog.dart';
import 'package:zzan/domain/game_guide.dart';
import 'package:zzan/domain/face_guide.dart';
import 'package:zzan/domain/tutorial_script.dart';
import 'package:zzan/multiplayer/party_link.dart';
import 'package:zzan/multiplayer/party_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('locale resolution respects region, language priority and English fallback', () {
    expect(resolveLanguage([const Locale('ja', 'JP')]), 'ja');
    expect(resolveLanguage([const Locale('ko', 'KR')]), 'ko');
    expect(resolveLanguage([const Locale('en', 'GB')]), 'en');
    expect(resolveLanguage([const Locale('fr'), const Locale('ja')]), 'ja');
    expect(resolveLanguage([const Locale('fr')]), 'en');
    expect(resolveLanguage([]), 'en');
    expect(languagePreference(null), 'system');
    expect(languagePreference('system'), 'system');
    expect(languagePreference('invalid'), 'system');
    expect(languagePreference('ko'), 'ko');
  });

  test('native errors preserve actionable codes without leaking raw text', () {
    const fallback = 'connection_failed';
    for (final code in ['permission_denied', 'permission_pending', 'nearby_service_unavailable', 'nearby_unavailable']) {
      expect(connectionErrorKey(PlatformException(code: code)), code);
    }
    expect(connectionErrorKey(StateError('no_local_network')), 'no_local_network');
    expect(connectionErrorKey(const FormatException('bad base64')), 'invalid_invite');
    expect(connectionErrorKey(PlatformException(code: 'unexpected', message: 'private details')), fallback);
  });

  testWidgets('system/manual language selection and all game text follow locale', (tester) async {
    Get.testMode = true;
    SharedPreferences.setMockInitialValues({});
    tester.binding.platformDispatcher.localesTestValue = [const Locale('ja', 'JP')];
    final prefs = await SharedPreferences.getInstance();
    final settings = Get.put(AppSettings(prefs));
    addTearDown(() {
      Get.reset();
      tester.binding.platformDispatcher.clearLocalesTestValue();
    });
    expect(settings.localePreference.value, 'system');
    expect(settings.locale.value, 'ja');
    await tester.pumpWidget(GetMaterialApp(
      locale: Locale(settings.locale.value),
      supportedLocales: supportedLocales,
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Builder(builder: (_) => Scaffold(body: Text(tx('한국어', '日本語', 'English')))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('日本語'), findsOneWidget);

    for (final language in supportedLanguages) {
      settings.language(language);
      await tester.pumpAndSettle();
      expect(settings.locale.value, language);
      expect(prefs.getString('locale'), language);
      for (final game in games) {
        expect(game.name, switch (language) {'ko' => game.ko, 'ja' => game.ja, _ => game.en});
        expect(game.rules, isNotEmpty);
        final guide=gameGuides[game.id]!;expect(guide.steps,hasLength(3));expect(guide.steps.every((step)=>step.trim().isNotEmpty),isTrue);
        final face=faceGuides[game.id];if(face!=null){expect(face.steps,hasLength(3));for(var i=0;i<face.frames.length;i++)expect(face.frameAt(game.id,i),isNotEmpty);}
        expect(tutorialScripts[game.id]!.captions, hasLength(3));
        expect(tutorialScripts[game.id]!.captions.every((caption) => caption.isNotEmpty), isTrue);
      }
      expect(roomError('permission_denied'), isNotEmpty);
      expect(roomError('nearby_service_unavailable'), isNotEmpty);
      expect(roomError('invalid_invite'), isNotEmpty);
    }
    tester.binding.platformDispatcher.localesTestValue = [const Locale('ko')];
    await tester.pumpAndSettle();
    expect(settings.locale.value, 'en'); // Manual overrides system.
    settings.language('system');
    await tester.pumpAndSettle();
    expect(settings.locale.value, 'ko');
    expect(prefs.getString('locale'), 'system');
    tester.binding.platformDispatcher.localesTestValue = [const Locale('fr')];
    await tester.pumpAndSettle();
    expect(settings.locale.value, 'en');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
