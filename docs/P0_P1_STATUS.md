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
| P0-10 | Remote multiplayer | Removed from current scope; future review only (see SPEC.md). Local LAN/Nearby retained. |
| P1-1–5 | Discovery | Duration, participants, difficulty, recent, mood filters and suggestions |
| P1-6–7 | Chants / rhythm | Installed voice and adjustable metronome/timer; native output latency and pronunciation unverified |
| P1-8–9 | Content | Expanded built-ins and local custom questions/words/missions for applicable single-device games |
| P1-10 | Variants | Selectable house-rule instructions for relevant face games; digital difficulty remains separate |
| P1-11 | Physics | Cup flotation/sink and targeted input fixes; not a complete physical simulation or all-game tuning |
| P1-12 | Recovery | Single-device round-boundary persistence, scoring and bracket; no live mid-round/remote restoration |
| P1-13 | Tablet/landscape | Orientation enabled, adaptive arena and catalog/root layouts; all-screen layout QA pending |
| P1-14 | Performance | Inactive tab animation suppression, timer pruning, repaint isolation; measured performance pending |
| P1-15 | Ads | 30-minute interstitial cooldown, short-window banner suppression, consent changes handled |

Run from repo root: `flutter pub get`, `flutter analyze`, `flutter test`, `flutter build apk --debug`, `flutter build ios --simulator --debug`. Review the actual results before release. Real-device verification is tracked separately in RELEASE_CHECKLIST.md. No private signing credentials are stored in Git.

## v1.5.0 release polish
- Quick rules, sharing, persistent house variants, repeat-free suggestions and LAN QR implemented at source level; additional motion sequences and rule corrections. Automated tests/build results must be read from Actions. Physical comprehension and native camera/share tests are separate.
- Ad removal implemented as opt-in non-consumable; not exposed before store configuration. Native verified entitlement or signed purchase required. Actual store product, Android public key, payment/refund tests and local-cache limitations remain release gates.
- Static policy/support/app-ads and localized store copy prepared. Public hosting and console configuration not performed. Watch/Wear OS, 100-game expansion and home widgets are not included in v1.5.0.


## 기존 P0/P1 요구사항 보완
See [REQUIREMENT_AUDIT.md](REQUIREMENT_AUDIT.md) for actual changes, scope and remaining gates. Baseline 98 tests passed on Dart 3.10.8, native build errors identified; new CI results pending. No device or native-speaker review claimed.


## Final stabilization
Prior Android workflow 47136492766 passed analyze, 105 tests, debug APK and release AAB. The new branch adds network terminal scenarios for all 50 games, invalid packets, bounded queues and gesture/lifecycle regression; new CI must be independently verified. See [FINAL_STABILIZATION.md](FINAL_STABILIZATION.md).
