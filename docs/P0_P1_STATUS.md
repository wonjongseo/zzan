# P0/P1 status

Source changes are implemented on this branch; no Flutter SDK, Xcode or mobile SDK was available to the editing environment. Source checks do not prove a passing build. No real-device validation is claimed.

| Priority | Item | Source status / remaining gate |
|---|---|---|
| P0-1 | Build and regression | Added tests; actual analyze/test/build pending |
| P0-2 | Rules for 50 games | Existing digital rules retained, targeted rule fixes and 35 independent physical guides; human rule/language verification pending |
| P0-3 | Face-to-face expansion | 35 suitable games covered; 15 digital-centered games keep digital guides |
| P0-4 | Demonstration | Hand/pose/stack/cup/card animation and narrated steps; some illustrations still generic; real-group comprehension and exact motions pending |
| P0-5 | Localization | New features ko/ja/en; full native-speaker review pending |
| P0-6 | Ads | Production IDs retained, 30-min frequency, consent checks; AdMob console/serving pending |
| P0-7 | Multiplayer | Host-side nunchi and word-rule fixes, regression cases; actual network interop pending |
| P0-8 | Privacy | In-app data explanation and deletion; operator must publish final privacy policy and verify store disclosures |
| P0-9 | Signing | Android key.properties support and unsigned fallback; actual keys/iOS provisioning external |
| P0-10 | EOS | Default off; no new paid service. Live SDK/config/terms validation required before optional activation |
| P1-1–5 | Discovery | Duration, participants, difficulty, recent, mood filters and suggestions |
| P1-6–7 | Chants / rhythm | Installed voice and adjustable metronome/timer; native output latency and pronunciation unverified |
| P1-8–9 | Content | Expanded built-ins and local custom questions/words/missions for applicable single-device games |
| P1-10 | Variants | Selectable house-rule instructions for relevant face games; digital difficulty remains separate |
| P1-11 | Physics | Cup flotation/sink and targeted input fixes; not a complete physical simulation or all-game tuning |
| P1-12 | Recovery | Single-device round-boundary persistence, scoring and bracket; no live mid-round/remote restoration |
| P1-13 | Tablet/landscape | Orientation enabled, adaptive arena and catalog/root layouts; all-screen layout QA pending |
| P1-14 | Performance | Inactive tab animation suppression, timer pruning, repaint isolation; measured performance pending |
| P1-15 | Ads | 30-minute interstitial cooldown, short-window banner suppression, consent changes handled |

Run from repo root: `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk --debug`, `flutter build ios --simulator --debug`. Review the actual results before release. Real-device verification is tracked separately in RELEASE_CHECKLIST.md. No private signing or EOS credentials are stored in Git.
