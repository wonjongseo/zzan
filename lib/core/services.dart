import 'dart:async';
import 'dart:convert';
import 'package:audioplayers/audioplayers.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/game.dart';

class AppSettings extends GetxController {
  AppSettings(this.prefs);
  final SharedPreferences prefs;
  final locale = 'ko'.obs;
  final haptic = true.obs, sfx = true.obs, bgm = false.obs, reduced = false.obs;
  final strength = 1.0.obs, volume = 0.75.obs, musicVolume = 0.35.obs;
  final favorites = <int>{}.obs;
  final history = <Map<String, dynamic>>[].obs;
  final savedNames = <String>[].obs;
  @override
  void onInit() {
    super.onInit();
    locale.value = prefs.getString('locale') ?? 'ko';
    haptic.value = prefs.getBool('haptic') ?? true;
    sfx.value = prefs.getBool('sfx') ?? true;
    bgm.value = prefs.getBool('bgm') ?? false;
    reduced.value = prefs.getBool('reduced') ?? false;
    strength.value = prefs.getDouble('strength') ?? 1;
    volume.value = prefs.getDouble('volume') ?? .75;
    musicVolume.value = prefs.getDouble('musicVolume') ?? .35;
    favorites.addAll((prefs.getStringList('favorites') ?? []).map(int.parse));
    savedNames.assignAll(prefs.getStringList('names') ?? []);
    try {
      history.assignAll(
        (jsonDecode(prefs.getString('history') ?? '[]') as List).map(
          (e) => Map<String, dynamic>.from(e as Map),
        ),
      );
    } catch (_) {}
  }

  void language(String value) {
    locale.value = value;
    prefs.setString('locale', value);
    Get.updateLocale(Locale(value));
  }

  void toggle(String key, RxBool field, bool value) {
    field.value = value;
    prefs.setBool(key, value);
  }

  void slider(String key, RxDouble field, double value) {
    field.value = value;
    prefs.setDouble(key, value);
  }

  void favorite(int id) {
    if (!favorites.add(id)) favorites.remove(id);
    prefs.setStringList('favorites', favorites.map((e) => '$e').toList());
  }

  void names(List<String> names) {
    savedNames.assignAll(names);
    prefs.setStringList('names', names);
  }

  void record(
    List<Player> players,
    Map<int, int> scores,
    int rounds,
    String mode,
  ) {
    history.insert(0, {
      'date': DateTime.now().toIso8601String(),
      'mode': mode,
      'rounds': rounds,
      'players': players
          .map((p) => {'name': p.name, 'score': scores[p.id] ?? 0})
          .toList(),
    });
    if (history.length > 100) history.removeLast();
    prefs.setString('history', jsonEncode(history));
  }

  void clearHistory() {
    history.clear();
    prefs.remove('history');
  }
}

enum FeedbackKind {
  tap,
  tick,
  impact,
  correct,
  wrong,
  countdown,
  heartbeat,
  reveal,
  finish,
  celebration,
}

class FeedbackService extends GetxService {
  FeedbackService(this.settings);
  final AppSettings settings;
  static const channel = MethodChannel('com.zzan/feedback');
  final _audio = AudioPoolService();
  Future<void> emit(FeedbackKind kind) async {
    if (settings.haptic.value) {
      unawaited(_haptic(kind));
    }
    if (settings.sfx.value) {
      unawaited(_audio.play(kind.name, settings.volume.value));
    }
  }

  Future<void> _haptic(FeedbackKind kind) async {
    try {
      final handled = await channel.invokeMethod<bool>('play', {
        'kind': kind.name,
        'strength': settings.strength.value,
      });
      if (handled == true) return;
    } catch (_) {}
    try {
      switch (kind) {
        case FeedbackKind.tap:
        case FeedbackKind.tick:
          await HapticFeedback.selectionClick();
          break;
        case FeedbackKind.wrong:
        case FeedbackKind.impact:
        case FeedbackKind.finish:
          await HapticFeedback.heavyImpact();
          break;
        default:
          await HapticFeedback.mediumImpact();
      }
    } catch (_) {}
  }

  Future<void> startMusic() =>
      _audio.music(settings.bgm.value, settings.musicVolume.value);
  Future<void> stop() async {
    await _audio.stop();
    try {
      await channel.invokeMethod<void>('stop');
    } catch (_) {}
  }

  Future<void> preload() => _audio.preload();
}

class AudioPoolService {
  final Map<String, AudioPool> _pools = {};
  // Construct lazily so offline and widget-test environments never initialize
  // the audio platform if music is disabled.
  AudioPlayer? _music;
  final _playing = <StopFunction>{};
  int _generation = 0;
  Future<void> preload() async {
    for (final kind in FeedbackKind.values) {
      try {
        _pools[kind.name] = await AudioPool.createFromAsset(
          path: 'audio/${kind.name}.wav',
          maxPlayers: 3,
          minPlayers: 1,
        );
      } catch (_) {}
    }
  }

  Future<void> play(String key, double volume) async {
    try {
      final pool = _pools[key];
      if (pool == null || _playing.length >= 8) return;
      final generation = _generation;
      final stop = await pool.start(volume: volume);
      if (generation != _generation) {
        await stop();
        return;
      }
      _playing.add(stop);
      Future<void>.delayed(const Duration(seconds: 2), () {
        _playing.remove(stop);
      });
    } catch (_) {}
  }

  Future<void> music(bool enabled, double volume) async {
    try {
      if (!enabled) {
        await _music?.stop();
        return;
      }
      final music = _music ??= AudioPlayer();
      await music.setReleaseMode(ReleaseMode.loop);
      await music.play(AssetSource('audio/party.wav'), volume: volume);
    } catch (_) {}
  }

  Future<void> stop() async {
    _generation++;
    final playing = _playing.toList();
    _playing.clear();
    for (final stop in playing) {
      try {
        await stop();
      } catch (_) {}
    }
    try {
      await _music?.stop();
    } catch (_) {}
  }
}
