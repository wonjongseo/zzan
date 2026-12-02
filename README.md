# ZZAN — Party Club

한국식 놀이와 조작형 미니게임을 합친 오프라인 파티 게임. Flutter/GetX + Flame 기반의 iOS/Android 앱. 게임 50종, 한국어/일본어/영어를 제공하는 v1.4.2 Android 연결 및 다국어 개선 후보입니다.

- [제품 사양 및 현재 상태](SPEC.md)
- [출시 체크리스트](docs/RELEASE_CHECKLIST.md)
- [무료 멀티플레이 설정 및 테스트](docs/MULTIPLAYER.md)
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

## Android 빌드 확인 및 다국어

```sh
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
flutter devices
flutter run -d <Android 기기 ID>
```

기기 언어를 기본으로 한국어/일본어/영어를 자동 선택하며, 미지원 언어는 영어로 표시합니다. 설정 → 언어에서 기기 언어 또는 세 언어 중 하나를 선택합니다. 번역과 설명은 앱에 포함되며 별도 번역 서버 비용이 없습니다. Android의 주변 연결에는 Google Play 서비스가 필요하며, 미지원 단말은 같은 Wi-Fi/핫스팟 모드를 사용합니다. 실제 빌드 및 권한 검증은 아직 필요합니다.

## iOS 재설치 및 피드백 확인

이전 오디오 플러그인 의존성을 제거했으므로 기존 Xcode 세션을 닫고 프로젝트 루트에서:

```sh
flutter clean
flutter pub get
flutter build ios --config-only --no-codesign
open ios/Runner.xcworkspace
```

Flutter에서 생성된 워크스페이스를 열고 실제 iPhone을 선택합니다. 설정 → 게임 피드백에서 햅틱과 효과음 각각의 재생 요청을 시험하고, 기기의 미디어 볼륨 및 시스템 햅틱 설정을 확인합니다. 배경 음악은 라운드 중 게임 카테고리별 5곡 중 하나를 재생합니다(숨은 5초 타이머 제외). 설정에서 6초 미리듣기 또는 스타일 고정 선택이 가능합니다. iOS 무음 모드에서도 앱의 오디오 스위치가 켜져 있으면 소리가 날 수 있습니다. 실제 기기에서 확인하기 전까지 감각 연출 품질을 보장하지 않습니다.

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

- `lib/multiplayer/`: 방장 중심 다기기 게임, LAN/Nearby, 선택적 EOS P2P.
- `lib/domain/`: 참가자, 게임 50종 정의, 승패·점수.
- `lib/ui/`: 50종 자체 벡터 일러스트와 마스코트, 게임 설명, 공통 연출.
- `lib/games/`: 다섯 게임군의 실제 인터랙션, 공통 게임 수명주기.
- `lib/core/`: 다국어·설정·로컬 저장소·효과음·햅틱·AdMob.
- `lib/features/`: 참가자 설정 및 세션 모드.
- `assets/audio/`: 직접 합성한 효과음 39종(WAV), BGM 5곡(M4A), 이전 버전 BGM 1개(예비).
- `tools/generate_party_audio.py`: 원본 음원 재생성 스크립트(개발 환경에 Python/NumPy/ffmpeg 필요, 앱 빌드에는 불필요).
- `android/`, `ios/`: 플랫폼 앱과 네이티브 피드백.
- `test/`: 도메인 규칙 및 위젯 테스트.


### v1.3.0 사용법

- 게임 설명에서 15초짜리 오프라인 애니메이션 가이드(준비/진행/결과), 재생·일시정지·구간 탐색·다시 보기 및 한/일/영 자막을 이용할 수 있습니다. 실사 촬영 영상이나 MP4가 아닌 앱 내 벡터 애니메이션입니다.
- 스피커 버튼으로 기기의 설치된 음성 팩을 이용해 설명을 들을 수 있습니다. 음성 팩이 없는 기기는 자막을 사용합니다.
- **연습**은 실제 게임 엔진을 사용하며, 가상의 참가자와 별도 상태로 실행됩니다. 기록, 세션 점수, 광고 완료에 반영되지 않습니다.
- 지원되는 11개 게임의 도전 난이도를 선택할 수 있습니다. 라운드 결과 캐릭터, 연승/역전 카드, 폭탄·룰렛·병뚜껑·주령구·컵 연출이 개선되었습니다.
- 실제 기기에서 햅틱·음향·음성 출력 및 터치 반응 검증은 출시 전 필수입니다.
