import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AdService extends GetxService {
  static const testMode = bool.fromEnvironment(
    'ADMOB_TEST_MODE',
    defaultValue: !kReleaseMode,
  );
  static const liveMode = bool.fromEnvironment(
    'ADMOB_LIVE_MODE',
    defaultValue: kReleaseMode,
  );
  static const androidBanner = String.fromEnvironment(
    'ADMOB_ANDROID_BANNER',
    defaultValue: 'ca-app-pub-9712392194582442/8892560800',
  );
  static const iosBanner = String.fromEnvironment(
    'ADMOB_IOS_BANNER',
    defaultValue: 'ca-app-pub-9712392194582442/1679838084',
  );
  static const androidInterstitial = String.fromEnvironment(
    'ADMOB_ANDROID_INTERSTITIAL',
    defaultValue: 'ca-app-pub-9712392194582442/6932164768',
  );
  static const iosInterstitial = String.fromEnvironment(
    'ADMOB_IOS_INTERSTITIAL',
    defaultValue: 'ca-app-pub-9712392194582442/5427511405',
  );
  final available = false.obs;
  final removed = false.obs;
  Future<void> setRemoved(bool value) async {
    removed.value=value;
    if(value){available.value=false;_interstitial?.dispose();_interstitial=null;}
    else {await initialize();}
  }
  InterstitialAd? _interstitial;
  bool _loading = false, _initializing=false, _showing=false;
  DateTime? _lastShown;
  int _completed = 0;
  final SharedPreferences prefs;
  AdService(this.prefs) {
    removed.value=prefs.getBool('verifiedAdRemoval')??false;
    _completed = prefs.getInt('adSessions') ?? 0;
    final stamp = prefs.getInt('lastAdTime');
    if (stamp != null) _lastShown = DateTime.fromMillisecondsSinceEpoch(stamp);
  }
  bool get supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);
  String get bannerId => testMode
      ? (Platform.isAndroid
            ? 'ca-app-pub-3940256099942544/6300978111'
            : 'ca-app-pub-3940256099942544/2934735716')
      : (Platform.isAndroid ? androidBanner : iosBanner);
  String get interstitialId => testMode
      ? (Platform.isAndroid
            ? 'ca-app-pub-3940256099942544/1033173712'
            : 'ca-app-pub-3940256099942544/4411468910')
      : (Platform.isAndroid ? androidInterstitial : iosInterstitial);
  Future<void> initialize() async {
    if (removed.value || _initializing || available.value || !supported || (!testMode && !liveMode)) return;
    if (bannerId.isEmpty && interstitialId.isEmpty) return;
    _initializing=true;
    try {
      if (!testMode) {
        final c = Completer<void>();
        ConsentInformation.instance.requestConsentInfoUpdate(
          ConsentRequestParameters(),
          () {
            ConsentForm.loadAndShowConsentFormIfRequired((_) {
              if (!c.isCompleted) c.complete();
            });
          },
          (_) {
            if (!c.isCompleted) c.complete();
          },
        );
        await c.future.timeout(const Duration(seconds: 12), onTimeout: () {});
        if (!await ConsentInformation.instance.canRequestAds()) return;
      }
      await MobileAds.instance.initialize();
      if(removed.value)return;
      available.value = true;
      loadInterstitial();
    } catch (_) {} finally{_initializing=false;}
  }

  void loadInterstitial() {
    if (!available.value ||
        _loading ||
        _interstitial != null ||
        interstitialId.isEmpty) {
      return;
    }
    _loading = true;
    InterstitialAd.load(
      adUnitId: interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _loading = false;
          if(available.value){_interstitial = ad;}else{ad.dispose();}
        },
        onAdFailedToLoad: (_) {
          _loading = false;
        },
      ),
    );
  }

  Future<void> completedSession() async {
    if (removed.value || !available.value || _showing) return;
    if (!testMode && !await ConsentInformation.instance.canRequestAds()) return;
    _completed++;
    await prefs.setInt('adSessions', _completed);
    if (_completed < 3 ||
        (_lastShown != null &&
            DateTime.now().difference(_lastShown!) <
                const Duration(minutes: 30))) {
      loadInterstitial();
      return;
    }
    if(removed.value||!available.value)return;
    final ad = _interstitial;
    if (ad == null) {
      loadInterstitial();
      return;
    }
    _interstitial = null;
    _showing=true;
    final done = Completer<void>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (a) {
        a.dispose();
        if (!done.isCompleted) done.complete();
        loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (a, e) {
        a.dispose();
        if (!done.isCompleted) done.complete();
        loadInterstitial();
      },
    );
    try {
      _lastShown = DateTime.now();
      await prefs.setInt('lastAdTime', _lastShown!.millisecondsSinceEpoch);
      if(removed.value||!available.value){ad.dispose();return;}
      await ad.show();
      await done.future;
    } catch (_) {
      ad.dispose();
    } finally{_showing=false;}
  }

  Future<void> privacyOptions() async {
    if (!supported || testMode) return;
    try {
      ConsentForm.showPrivacyOptionsForm((_) async {
        try {
          if(!await ConsentInformation.instance.canRequestAds()){
            available.value=false;_interstitial?.dispose();_interstitial=null;
          } else if(!available.value){await initialize();}
        }catch(_){}
      });
    } catch (_) {}
  }
}

class SafeBanner extends StatefulWidget {
  const SafeBanner({super.key});
  @override
  State<SafeBanner> createState() => _SafeBannerState();
}

class _SafeBannerState extends State<SafeBanner> {
  BannerAd? ad;
  bool loaded = false;
  @override
  void initState() {
    super.initState();
    final service = Get.find<AdService>();
    if (!service.available.value || service.bannerId.isEmpty) return;
    ad = BannerAd(
      adUnitId: service.bannerId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) {setState(() => loaded = true);}else{ad?.dispose();ad=null;}
        },
        onAdFailedToLoad: (a, e) {
          a.dispose();
          ad = null;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => loaded && ad != null
      ? SizedBox(
          width: ad!.size.width.toDouble(),
          height: ad!.size.height.toDouble(),
          child: AdWidget(ad: ad!),
        )
      : const SizedBox.shrink();
}
