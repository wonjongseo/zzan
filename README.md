# ZZAN — Party Club

한국식 놀이와 조작형 미니게임을 합친 오프라인 파티 게임. Flutter/GetX + Flame 기반의 iOS/Android 앱. 게임 50종, 한국어/일본어/영어를 제공하는 첫 전체 기능 구현 후보입니다.

- [제품 사양 및 현재 상태](SPEC.md)
- [출시 체크리스트](docs/RELEASE_CHECKLIST.md)
- [개발 작업 규칙](AGENTS.md)

## 실행 (Flutter 3.50.1에서 개발)

Mac에서 Flutter, Xcode, Android Studio/SDK를 준비하고:

```sh
flutter pub get
flutter analyze
flutter test
flutter devices
flutter run
```

지원 기본값은 Android API 23 이상(Flutter 및 각 플러그인의 실제 최솟값 적용), iOS 15 이상, 세로 화면입니다. 패키지/번들 ID `com.zzan.zzan`는 스토어 등록 전에 확인합니다.

## 광고

Debug는 AdMob 공식 테스트 광고, Release는 기본 비활성화입니다. Release의 테스트 광고 확인은:

```sh
flutter run --release --dart-define=ADMOB_TEST_MODE=true
```

실제 광고를 연결하려면 각 플랫폼에 등록한 AdMob 앱 ID(물결표 포함)와 배너·전면 단위 ID(슬래시 포함)가 모두 필요합니다.

- Android: 로컬 `~/.gradle/gradle.properties`에 `ZZAN_ADMOB_APP_ID=ca-app-pub-...~...` 설정.
- iOS: git에서 제외된 `ios/Flutter/AdMob.local.xcconfig`에 `ZZAN_ADMOB_APP_ID = ca-app-pub-...~...` 설정.
- 빌드 플래그: `ADMOB_TEST_MODE=false`, `ADMOB_LIVE_MODE=true`, `ADMOB_ANDROID_BANNER`, `ADMOB_ANDROID_INTERSTITIAL`, `ADMOB_IOS_BANNER`, `ADMOB_IOS_INTERSTITIAL`을 `--dart-define=KEY=VALUE` 형식으로 지정.
- 실제 광고로 개발자 클릭 테스트를 하지 않습니다. UMP 동의 메시지 및 개인정보 처리방침, 앱-ads.txt, 정책 적합성 확인 후에만 라이브 배포합니다.

## 배포

```sh
flutter build appbundle --release
flutter build ipa --release
```

위 명령만으로 출시 준비가 끝나는 것은 아닙니다. Android 정식 서명 설정(현재 개발용 debug 서명), iOS 배포 인증서/프로비저닝, 실기기 QA 및 스토어 계정 설정이 필요합니다. 자세한 절차는 출시 체크리스트를 참조하세요.

## 소스 구성

- `lib/domain/`: 참가자, 게임 50종 정의, 승패·점수.
- `lib/games/`: 다섯 게임군의 실제 인터랙션, 공통 게임 수명주기.
- `lib/core/`: 다국어·설정·로컬 저장소·효과음·햅틱·AdMob.
- `lib/features/`: 참가자 설정 및 세션 모드.
- `assets/audio/`: 직접 합성한 WAV 효과음과 BGM.
- `android/`, `ios/`: 플랫폼 앱과 네이티브 피드백.
- `test/`: 도메인 규칙 및 위젯 테스트.
