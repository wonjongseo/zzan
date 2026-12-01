// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';

String tx(String ko, String ja, String en) =>
    switch (Get.locale?.languageCode ?? 'ko') {
      'ja' => ja,
      'en' => en,
      _ => ko,
    };

const supportedLocales = [Locale('ko'), Locale('ja'), Locale('en')];
