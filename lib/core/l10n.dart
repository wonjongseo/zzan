import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:get/get.dart';

const supportedLocales = [Locale('ko'), Locale('ja'), Locale('en')];
const supportedLanguages = ['ko', 'ja', 'en'];

String resolveLanguage(Iterable<Locale> locales) {
  for (final locale in locales) {
    if (supportedLanguages.contains(locale.languageCode)) {
      return locale.languageCode;
    }
  }
  return 'en';
}

String languagePreference(String? value) =>
    supportedLanguages.contains(value) ? value! : 'system';

String get currentLanguage => resolveLanguage(
  Get.locale == null ? PlatformDispatcher.instance.locales : [Get.locale!],
);

String tx(String ko, String ja, String en) => switch (currentLanguage) {
  'ko' => ko,
  'ja' => ja,
  _ => en,
};
