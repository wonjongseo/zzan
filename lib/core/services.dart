import 'dart:async';
import 'dart:convert';

// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/game.dart';
import '../domain/session_checkpoint.dart';
import 'audio_palette.dart';
import 'l10n.dart';

class AppSettings extends GetxController with WidgetsBindingObserver {
  AppSettings(this.prefs);
  final SharedPreferences prefs;
  final locale = 'en'.obs;
  final localePreference = 'system'.obs;
  final musicTheme = 'auto'.obs;
  final haptic = true.obs, sfx = true.obs, bgm = true.obs, reduced = false.obs;
  final strength = 1.0.obs, volume = 0.75.obs, musicVolume = 0.35.obs;
  final favorites = <int>{}.obs;
  final history = <Map<String, dynamic>>[].obs;
  final savedNames = <String>[].obs;
  final playerPresets=<String,List<String>>{}.obs;
  Future<void> savePlayerPreset(String label,List<String> names) async{
    final key=label.trim();if(key.isEmpty||key.length>24||names.length<2||names.length>10||(!playerPresets.containsKey(key)&&playerPresets.length>=10))return;
    playerPresets[key]=names.map((v)=>v.trim()).map((v)=>v.length>24?v.substring(0,24):v).toList();
    await prefs.setString('playerPresets',jsonEncode(Map<String,List<String>>.of(playerPresets)));
  }
  Future<void> deletePlayerPreset(String label) async{playerPresets.remove(label);await prefs.setString('playerPresets',jsonEncode(Map<String,List<String>>.of(playerPresets)));}
  final recentGames = <int>[].obs;
  int ruleVariant(int id)=>prefs.getInt('ruleVariant.$id')??0;
  Future<void> saveRuleVariant(int id,int variant)=>prefs.setInt('ruleVariant.$id',variant).then((_){});
  final checkpoint = Rxn<SessionCheckpoint>();
  Future<void> saveCheckpoint(SessionCheckpoint? value) async {
    checkpoint.value=value;
    if(value==null){await prefs.remove('sessionCheckpoint');}else{await prefs.setString('sessionCheckpoint',jsonEncode(value.toJson()));}
  }
  final customQuestions = <String>[].obs;
  final customWords = <String>[].obs;
  final customMissions = <String>[].obs;
  void played(int id) {
    recentGames.remove(id);
    recentGames.insert(0,id);
    if(recentGames.length>20) recentGames.removeLast();
    prefs.setStringList('recentGames',recentGames.map((v)=>'$v').toList());
  }
  void saveContent(String key,RxList<String> field,List<String> values) {
    field.assignAll(values.map((v)=>v.trim()).where((v)=>v.isNotEmpty&&v.length<=120).toSet().take(100));
    prefs.setStringList(key,field.toList());
  }
  @override
  void onInit() {
    super.onInit();
    localePreference.value = languagePreference(prefs.getString('locale'));
    locale.value = _effectiveLanguage();
    WidgetsBinding.instance.addObserver(this);
    final savedTheme = prefs.getString('musicTheme') ?? 'auto';
    musicTheme.value = musicThemes.contains(savedTheme) ? savedTheme : 'auto';
    haptic.value = prefs.getBool('haptic') ?? true;
    sfx.value = prefs.getBool('sfx') ?? true;
    bgm.value = prefs.getBool('bgm') ?? true;
    reduced.value = prefs.getBool('reduced') ?? false;
    strength.value = prefs.getDouble('strength') ?? 1;
    volume.value = prefs.getDouble('volume') ?? .75;
    musicVolume.value = prefs.getDouble('musicVolume') ?? .35;
    favorites.addAll((prefs.getStringList('favorites') ?? []).map(int.tryParse).whereType<int>().where((v)=>v>=1&&v<=50));
    savedNames.assignAll(prefs.getStringList('names') ?? []);
    try{final raw=jsonDecode(prefs.getString('playerPresets')??'{}') as Map;for(final entry in raw.entries.take(10)){final key=entry.key;final v=entry.value;if(key is String&&key.isNotEmpty&&key.length<=24&&v is List&&v.length>=2&&v.length<=10&&v.every((n)=>n is String&&n.length<=24)){playerPresets[key]=v.cast<String>();}}}catch(_){}
    recentGames.assignAll((prefs.getStringList('recentGames')??[]).map(int.tryParse).whereType<int>().where((id)=>id>=1&&id<=50).take(20));
    customQuestions.assignAll(prefs.getStringList('customQuestions')??[]);
    customWords.assignAll(prefs.getStringList('customWords')??[]);
    customMissions.assignAll(prefs.getStringList('customMissions')??[]);
    try{checkpoint.value=SessionCheckpoint.parse(jsonDecode(prefs.getString('sessionCheckpoint')??'null'));}catch(_){}
    try {
      history.assignAll(
        (jsonDecode(prefs.getString('history') ?? '[]') as List).map(
          (e) => Map<String, dynamic>.from(e as Map),
        ),
      );
    } catch (_) {}
  }

  String _effectiveLanguage([List<Locale>? locales]) =>
      localePreference.value == 'system'
          ? resolveLanguage(locales ?? WidgetsBinding.instance.platformDispatcher.locales)
          : localePreference.value;

  void _applyLanguage([List<Locale>? locales]) {
    final effective = _effectiveLanguage(locales);
    if (locale.value == effective && Get.locale?.languageCode == effective) return;
    locale.value = effective;
    Get.updateLocale(Locale(effective));
  }

  void language(String value) {
    localePreference.value = languagePreference(value);
    prefs.setString('locale', localePreference.value);
    _applyLanguage();
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (localePreference.value == 'system') _applyLanguage(locales);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  void setMusicTheme(String theme) {
    if (theme != 'auto' && !musicThemes.contains(theme)) return;
    musicTheme.value = theme;
    prefs.setString('musicTheme', theme);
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

  Future<void> record(
    List<Player> players,
    Map<int, int> scores,
    int rounds,
    String mode, {String? sessionId}
  ) async {
    if(sessionId!=null&&history.any((r)=>r['sessionId']==sessionId))return;
    history.insert(0, {
      if(sessionId!=null)'sessionId':sessionId,
      'date': DateTime.now().toIso8601String(),
      'mode': mode,
      'rounds': rounds,
      'players': players
          .map((p) => {'name': p.name, 'score': scores[p.id] ?? 0})
          .toList(),
    });
    if (history.length > 100) history.removeLast();
    await prefs.setString('history', jsonEncode(history));
  }

  Future<void> clearPartyData() async {
    for(final key in prefs.getKeys().where((key)=>key.startsWith('ruleVariant.')).toList()){await prefs.remove(key);}
    history.clear();savedNames.clear();playerPresets.clear();favorites.clear();recentGames.clear();customQuestions.clear();customWords.clear();customMissions.clear();checkpoint.value=null;
    for(final key in ['history','names','playerPresets','favorites','recentGames','customQuestions','customWords','customMissions','sessionCheckpoint']){await prefs.remove(key);}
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
  int _gameId = 0;
  int _previewIndex = 0;
  final Map<String, int> _occurrences = {};
  Timer? _previewTimer;
  bool _previewing = false;
  final List<Worker> _workers = [];
  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _workers.add(
      ever(settings.bgm, (_) {
        if (_musicRequested || _previewing) unawaited(_applyMusic());
      }),
    );
    _workers.add(
      ever(settings.musicVolume, (_) {
        if ((_musicRequested || _previewing) && settings.bgm.value)
          unawaited(_applyMusic());
      }),
    );
    _workers.add(
      ever(settings.musicTheme, (_) {
        if (_musicRequested || _previewing) unawaited(_applyMusic());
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

  Future<bool> speakTutorial(String text, String locale) => _foreground
      ? _call('speak', {'text': text, 'locale': locale})
      : Future.value(false);

  Future<void> stopNarration() async {
    await _call('stopSpeech');
  }

  void setGame(int gameId) {
    _gameId = gameId;
    _occurrences.clear();
    _previewTimer?.cancel();
    if (_previewing) {
      _previewing = false;
      unawaited(_applyMusic());
    }
  }

  Future<void> emit(FeedbackKind kind, {String? cue, double gain = 1}) async {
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
      final occurrence = _occurrences.update(
        kind.name,
        (n) => n + 1,
        ifAbsent: () => 0,
      );
      unawaited(
        _call('sound', {
          'kind': kind.name,
          'sample': resolveSound(kind.name, _gameId, occurrence, cue: cue),
          'volume': (settings.volume.value * gain).clamp(0.0, 1.0),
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
    const samples = [
      'correct',
      'dice',
      'clap',
      'flick',
      'land',
      'card',
      'pour',
      'splash',
      'celebration',
      'bomb',
    ];
    final sample = samples[_previewIndex++ % samples.length];
    visual.value = FeedbackEvent(FeedbackKind.correct, ++_serial);
    return _call('sound', {
      'kind': 'correct',
      'sample': sample,
      'volume': settings.volume.value,
    });
  }

  /// The native backends load missing sounds on demand as well as prewarming.
  Future<void> preload() async {
    await _call('prepare');
  }

  Future<bool> _applyMusic() async {
    final enabled =
        _foreground &&
        settings.bgm.value &&
        (_previewing || (_musicRequested && gameAllowsMusic(_gameId)));
    return _call('music', {
      'enabled': enabled,
      'track': resolveMusic(_gameId, settings.musicTheme.value),
      'volume': settings.musicVolume.value.clamp(0.0, 1.0),
    });
  }

  Future<bool> previewMusic() async {
    if (!_foreground ||
        !settings.bgm.value ||
        settings.musicVolume.value <= 0 ||
        _musicRequested)
      return false;
    _previewTimer?.cancel();
    _previewing = true;
    _previewTimer = Timer(const Duration(seconds: 6), () {
      _previewing = false;
      unawaited(_applyMusic());
    });
    return _applyMusic();
  }

  Future<void> stopMusicPreview() async {
    if (!_previewing) return;
    _previewTimer?.cancel();
    _previewing = false;
    await _applyMusic();
  }

  Future<void> startMusic() async {
    unawaited(stopNarration());
    _previewTimer?.cancel();
    _previewing = false;
    _musicRequested = true;
    await _applyMusic();
  }

  Future<void> stopMusic() async {
    _previewTimer?.cancel();
    _previewing = false;
    _musicRequested = false;
    await _applyMusic();
  }

  Future<void> stop() async {
    _previewTimer?.cancel();
    _previewing = false;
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
