import 'dart:async';
import 'dart:convert';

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
  final haptic = true.obs, sfx = true.obs, bgm = true.obs, reduced = false.obs;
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
    bgm.value = prefs.getBool('bgm') ?? true;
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

/// A single semantic event drives audio, touch and visual feedback.
class FeedbackEvent {
  const FeedbackEvent(this.kind, this.serial);
  final FeedbackKind kind;
  final int serial;
}

class FeedbackService extends GetxService with WidgetsBindingObserver {
  FeedbackService(this.settings);
  final AppSettings settings;
  static const channel = MethodChannel('com.zzan/feedback');
  final visual = ValueNotifier<FeedbackEvent?>(null);
  final Stopwatch _clock = Stopwatch()..start();
  int _lastTap = -1000, _lastTick = -1000, _serial = 0;
  bool _foreground = true;
  bool _musicRequested = false;
  final List<Worker> _workers = [];
  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _workers.add(
      ever(settings.bgm, (_) {
        if (_musicRequested) unawaited(_applyMusic());
      }),
    );
    _workers.add(
      ever(settings.musicVolume, (_) {
        if (_musicRequested && settings.bgm.value) unawaited(_applyMusic());
      }),
    );
    _workers.add(
      ever(settings.sfx, (enabled) {
        if (!enabled) unawaited(_call('stopSounds'));
      }),
    );
    _workers.add(
      ever(settings.haptic, (enabled) {
        if (!enabled) unawaited(_call('stopHaptics'));
      }),
    );
  }

  Future<bool> _call(String method, [Map<String, Object>? args]) async {
    try {
      return await channel.invokeMethod<bool>(method, args) == true;
    } catch (_) {
      return false;
    }
  }

  Future<void> emit(FeedbackKind kind) async {
    if (!_foreground) return;
    final now = _clock.elapsedMilliseconds;
    // Coalesce a physical pointer-down and its semantic button callback.
    if (kind == FeedbackKind.tap) {
      if (now - _lastTap < 42) return;
      _lastTap = now;
    }
    if (kind == FeedbackKind.tick) {
      if (now - _lastTick < 75) return;
      _lastTick = now;
    }
    visual.value = FeedbackEvent(kind, ++_serial);
    if (settings.haptic.value && settings.strength.value > 0) {
      unawaited(_haptic(kind));
    }
    if (settings.sfx.value && settings.volume.value > 0) {
      unawaited(
        _call('sound', {
          'kind': kind.name,
          'volume': settings.volume.value.clamp(0.0, 1.0),
        }),
      );
    }
  }

  Future<void> _haptic(FeedbackKind kind) async {
    if (await _call('play', {
      'kind': kind.name,
      'strength': settings.strength.value.clamp(0.0, 1.0),
    }))
      return;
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

  Future<bool> previewHaptic() async {
    if (!_foreground || !settings.haptic.value) return false;
    visual.value = FeedbackEvent(FeedbackKind.impact, ++_serial);
    return _call('play', {
      'kind': 'impact',
      'strength': settings.strength.value,
    });
  }

  Future<bool> previewSound() async {
    if (!_foreground || !settings.sfx.value || settings.volume.value <= 0)
      return false;
    visual.value = FeedbackEvent(FeedbackKind.correct, ++_serial);
    return _call('sound', {'kind': 'correct', 'volume': settings.volume.value});
  }

  /// The native backends load missing sounds on demand as well as prewarming.
  Future<void> preload() async {
    await _call('prepare');
  }

  Future<void> _applyMusic() async {
    await _call('music', {
      'enabled': _foreground && _musicRequested && settings.bgm.value,
      'volume': settings.musicVolume.value.clamp(0.0, 1.0),
    });
  }

  Future<void> startMusic() async {
    _musicRequested = true;
    await _applyMusic();
  }

  Future<void> stopMusic() async {
    _musicRequested = false;
    await _call('music', {'enabled': false, 'volume': 0.0});
  }

  Future<void> stop() async {
    _musicRequested = false;
    await _call('stop');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) unawaited(stop());
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final worker in _workers) {
      worker.dispose();
    }
    unawaited(stop());
    visual.dispose();
    super.onClose();
  }
}
