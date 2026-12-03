# ZZAN — Party Club

한국식 놀이와 조작형 미니게임을 합친 오프라인 파티 게임. Flutter/GetX + Flame 기반의 iOS/Android 앱. 게임 50종, 한국어/일본어/영어를 제공하는 v1.5.0 출시 후보입니다.

- [제품 사양 및 현재 상태](SPEC.md)
- [출시 체크리스트](docs/RELEASE_CHECKLIST.md)
- [무료 멀티플레이 설정 및 테스트](docs/MULTIPLAYER.md)
- [개발 작업 규칙](AGENTS.md)

## 실행 (Flutter 3.38.9 / Dart 3.10.8)

Mac에서 Flutter, Xcode, Android Studio/SDK를 준비하고:

```sh
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter devices
flutter run
```

지원 기본값은 Android API 24 이상(Flutter 및 각 플러그인의 실제 최솟값 적용), iOS 15 이상, 세로·가로 적응형 화면입니다. 양 플랫폼의 스토어 앱 식별자는 `com.wonjongseo.zzan`입니다. Android Kotlin 소스 namespace는 기존 `com.zzan.zzan`을 유지합니다.

## Android 빌드 확인 및 다국어

```sh
flutter doctor -v
flutter pub get
flutter analyze --no-fatal-infos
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

Debug/Profile은 Google 공식 테스트 광고, Release는 등록된 ZZAN 광고 단위로 UMP 동의 확인 후 광고를 요청합니다. 전면광고는 세션 종료에만 최소 30분 간격으로 표시합니다. 앱 ID와 광고 단위 ID는 양 플랫폼에 기본값으로 설정되어 있습니다. 별도 빌드 플래그 없이 출시 빌드가 가능합니다.

- 출시 형태에서 테스트 광고 확인: `flutter run --release --dart-define=ADMOB_TEST_MODE=true`
- 광고 요청 비활성화(Release): `flutter run --release --dart-define=ADMOB_LIVE_MODE=false --dart-define=ADMOB_TEST_MODE=false`
- 기존 로컬 Gradle 속성 및 AdMob.local.xcconfig가 앱 ID를 덮어쓸 수 있으므로 이전 테스트 ID가 있다면 제거하거나 새 ID와 일치시킵니다.
- 실제 광고로 개발자 클릭 테스트를 하지 않습니다. UMP 동의 메시지, 개인정보 처리방침, app-ads.txt, 스토어 등록 및 AdMob 앱 준비 상태를 확인한 뒤 배포합니다.

## 배포

```sh
flutter build appbundle --release
flutter build ipa --release
```

위 명령만으로 출시 준비가 끝나는 것은 아닙니다. Android 정식 서명 설정(아래 key.properties, 미설정 시 미서명), iOS 배포 인증서/프로비저닝, 실기기 QA 및 스토어 계정 설정이 필요합니다. 자세한 절차는 출시 체크리스트를 참조하세요.

## 소스 구성

- `lib/multiplayer/`: 방장 중심 다기기 게임, LAN/Nearby 직접 연결.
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


## P0/P1 개선 및 빌드
- 홈에서 인원·시간·난이도·분위기를 선택하고 대면 게임을 추천받을 수 있습니다. 대면 가이드 35종, 디지털 가이드 50종을 등록 없이 열 수 있습니다. 실제 게임 시작과 앱 변형 플레이는 구분됩니다.
- 홈 → 박자·타이머: 50~160 BPM 및 구호 음성 연습, 5~90초 타이머. 설정 → 내 콘텐츠에서 질문·제시어·미션 추가. 중단된 단일 기기 세션은 홈에서 완료된 라운드 경계부터 복구합니다.
- Android 출시 서명: `android/key.properties`에 storeFile(절대 경로 또는 android 기준 상대 경로), storePassword, keyAlias, keyPassword를 설정합니다. 파일과 키는 Git에 포함하지 않습니다. 키 미설정 시 unsigned release이며 실기기 설치용은 debug를 사용합니다. iOS 서명은 Xcode에서 설정합니다.
- [P0/P1 구현 및 미검증 목록](docs/P0_P1_STATUS.md)

- 원거리 멀티플레이는 현재 제공하지 않습니다. 향후 검토 조건은 [SPEC.md](SPEC.md)의 원거리 멀티플레이 항목을 참조하세요.


## 출시 품질 v1.5.0
- 대면 가이드의 빠른 규칙과 시범 전환, 규칙 공유, 저장된 변형, 중복 없는 추천, LAN 초대 QR 지원. Android 오프라인 QR 모델은 포함 용량 측정 대상이며 결제 SDK 지원에 맞춰 최소 API 24.
- [스토어 등록 문구 및 설정](docs/STORE_LISTING.md), [공개 사이트 게시 안내](docs/SITE_PUBLISH.md), [광고 제거 구매 설정](docs/AD_REMOVAL.md).
- `flutter analyze --no-fatal-infos`는 CI 오류/경고를 실패 처리하고 info 린트는 출력합니다. 실기기 외 자동 검사는 GitHub Actions에서 확인합니다.

## 기존 요구사항 보완
- 반응속도: 참가자마다 3회 측정, 중앙값 비교. 조기 터치/시간 초과는 10000ms 벌점. 색깔 함정: 시작 전 전체 참가자의 도형 모드 선택. 멀티플레이는 기존 개인 조작형 점수 투영 유지.
- 박자: 50~160 BPM, 한 기준 시각에 맞춘 박자 및 반 박자. 딸기는 기존 횟수 모드와 선택형 타이밍 판정(준비 1박자 후 8개 반 박자 슬롯)을 제공. 실제 음성/동작 판정은 사람이 합니다.
- 참가자 그룹 최대 10개 저장/호출/삭제, 35종 대면 시범의 구체적인 단계 표시, 작은 화면/가로/태블릿 테스트 추가.
- Android Kotlin 2.2.20과 호환을 위해 Nearby 19.3.0 사용. iOS는 AdMob 변경으로 이전 CocoaPods lock을 재생성해야 합니다: `flutter pub get`, `cd ios && pod install --repo-update`. CI가 실제 해석한 lock을 확인합니다. 양 플랫폼 빌드/실기기 QA는 별개입니다.


## 최종 안정화
- [최종 안정화 현황](docs/FINAL_STABILIZATION.md): 50종 다기기 결과 테스트, 프로토콜·세션 경계, 조작/회전/키보드/데이터 상한 및 다국어 회귀. 이전 Android CI에서는 105개 테스트·APK·AAB가 통과했으며, 최신 커밋 및 iOS 결과는 Actions에서 별도로 확인해야 합니다. 앱을 배포하는 데는 실제 서명과 계정 설정도 필요합니다.
