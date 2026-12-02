# 서버 운영비 없는 멀티플레이 (v1.4.2)

## 비용 정책

- 기본 지원: 동일 Wi-Fi/핫스팟 직접 TCP 연결 및 Google Nearby Connections (Bluetooth/BLE/Wi-Fi).
- 클라우드 프로젝트, 월별 과금, 무료 한도 초과 과금, 자체 TURN/매치메이킹 서버 또는 유료 대체 경로는 **사용하지 않는다**. 네트워크/핫스팟 사용료는 사용자 통신 요금에 따른다. 기존 AdMob 설정은 유지한다.
- EOS는 Epic의 현재 무료 게임 서비스 정책을 확인한 경우에만 선택적으로 빌드하는 별도 원거리 P2P 전송 경로다. 결제수단, 자동 유료 전환 또는 다른 서비스로의 자동 폴백을 추가하지 않는다. 향후 정책이 달라지면 온라인 기능을 비활성화한 앱 업데이트가 필요하다. 빌드 플래그는 가격 정책을 자동 조회하는 기능이 아니다.
- 기본 빌드에서 EOS를 초기화하거나 외부 EOS 계정을 생성하지 않는다. 무료 조건 확인, 개발자 포털 설정, 공식 SDK 설치, 이용약관/개인정보 검토 및 원거리 실기기 QA 이후에만 활성화할 수 있다.

### EOS 사용 제한 및 사용자 안내

EOS는 요청 빈도 제한과 서비스별 배포 단위 사용량 제한을 적용한다. 현재 ZZAN의 P2P에 대해 사용자별 일일 리셋 시간 또는 일일 잔여 사용량을 제공하는 공식 값을 확인할 수 없으므로 이를 임의로 표시하지 않는다.

| 감지된 오류 | 사용자 안내 |
|---|---|
| `EOS_TooManyRequests` | 온라인 요청이 너무 많아 일시적으로 제한되었어요. |
| 인증/서비스 요청의 `EOS_LimitExceeded` | 온라인 서비스 사용 한도에 도달했어요. |
| P2P 전송/수신의 `EOS_LimitExceeded`, 수신 패킷 큐 초과 | 온라인 데이터 전송 한도에 도달했거나 연결이 혼잡해요. |
| 일반 네트워크 실패/연결 종료 | 일반 연결 오류. 확인되지 않은 사용량 초과로 표시하지 않는다. |

제한 감지 시 해당 EOS 방은 연결이 종료되며 게임 진행과 자동 재접속·heartbeat·송수신을 중단한다. 사용자는 같은 Wi-Fi/핫스팟이나 Bluetooth·주변 연결을 선택해 새 방을 만들거나 참가할 수 있다(가까운 거리/네트워크가 필요하며 기존 온라인 방의 상태는 이관하지 않음). 제한을 직접 받지 않은 상대 단말은 일반 연결 종료를 수신할 수 있다.

같은 앱 프로세스에서 60초 동안 새 EOS 시도를 막는 로컬 보호를 적용한다. 이는 EOS의 실제 재시도 가능 시간이나 일일 한도가 아니고, 서비스 가용성 회복을 보장하지 않는다. 중복 오류로 보호 시간을 계속 연장하지 않으며, 이후에도 자동 재연결하지 않고 사용자가 새 방을 선택해야 한다. LAN/Nearby는 영향을 받지 않는다.

공식 제한 설명: https://dev.epicgames.com/docs/epic-online-services/working-with-the-eos-sdk/conventions-and-limitations

## 사용자 흐름

홈 → 각자 휴대폰으로 플레이 → 닉네임 및 연결 방식 → 방 만들기 / 참가 → 모두 준비 → 게임 또는 랜덤 1~15라운드 → 결과/누적 점수.

- Wi-Fi/핫스팟: 두 단말이 같은 네트워크에서 직접 접근할 수 있어야 한다. 호스트가 표시한 긴 초대 코드를 비공개로 복사해 참가자가 붙여넣는다. QR 스캔은 미구현. 게스트 격리 설정이 켜진 공유기나 일부 핫스팟에서는 직접 연결이 차단될 수 있다.
- 주변 검색: 두 휴대폰에서 Bluetooth/Wi-Fi 및 권한을 허용하고 방을 선택한다. 서로 표시된 인증 번호를 비교해 양쪽 모두 승인한다. Android는 Google Play Services가 필요하다. iOS↔Android 교차 플랫폼은 Google SDK에서 지원하지만 ZZAN 실기기 검증 전이다.
- 온라인: 선택적 EOS P2P 모드. 활성화된 빌드에서 호스트가 Product User ID와 비공개 토큰을 포함한 코드로 초대한다. EOS Device ID 기반 게스트 로그인을 사용한다. Epic 계정 로그인 UI나 공개 방 검색, 보이스 채팅은 제공하지 않는다.
- 최대 10명, 게임별 최소 인원 적용. 방장이 게임 상태·랜덤·판정·점수의 기준이다. 앱이 백그라운드로 가거나 진행 중 네트워크가 끊기면 라운드 일시정지; 참가자는 같은 방에 재접속하여 좌석 토큰 및 저장된 점수를 복원한다(앱 프로세스가 유지된 경우). 방장 앱이 종료되면 방과 진행 상태는 소멸한다. 호스트 이전, 서버 백업은 없다.
- 비공개 지인 게임이다. 코드 공유 대상에 따라 참여 가능하며, 온라인 공개 랭킹 및 안티치트는 제공하지 않는다. LAN은 AES-GCM과 256비트 초대 토큰, Nearby는 두 기기의 번호 확인, EOS는 SDK P2P 전송과 초대 토큰을 사용한다. 방장이 상대방별 비밀 카드만 전달한다. 방장 기기는 모든 규칙 상태를 갖고 있어 비신뢰 경기에는 적합하지 않다.

## 50종 네트워크 변형

한 기기의 기존 50게임·상호작용 튜토리얼은 유지. 멀티플레이는 별도의 규칙 투영을 사용한다.

| ID | 처리 |
|---|---|
| 1–4 | 순서/숫자/동시 입력/손 쌓기 상태 공유 |
| 5–10 | 리듬/박자/대화 진행 및 방장 판정; 타이머 동기화 |
| 11–20, 27 | 기존 조작형 엔진을 각 단말에서 직접 실행 → 개인 기록을 방장으로 전송 |
| 21–26, 28–30 | 추첨, 폭탄, 스위치, 사다리, 업다운, 주령구, 지목, 컵 상태 공유 |
| 31–40 | 역할마다 별도 비밀 카드, 투표, 진실/거짓, 미션 |
| 41–50 | 선택, 질문, 단어, 팀/그림 릴레이, 맞히기, 타이머 |

네트워크 변형은 같은 기기 버전과 시각/세부 규칙이 완전히 같지 않다(예: 룰렛/사다리 결과 추첨, 말·몸짓 게임 방장 판정). 원거리 대화/몸짓에는 외부 통화 수단을 이용한다. LAN/EOS 초대 코드는 PIN이 아니며 공유할 때 비공개로 전달한다.

## 기본 빌드 및 검증

```sh
flutter clean
flutter pub get
flutter analyze
flutter test
flutter build ios --config-only --no-codesign
open ios/Runner.xcworkspace
```

- iOS Swift Package Manager는 공식 Google Nearby 저장소를 고정 리비전으로 가져온다. Xcode Package Resolution 완료 후 빌드. Info.plist에 Bluetooth, Local Network, Bonjour 서비스 선언. 해당 연결에는 인터넷 서버 운영이 필요 없다.
- Android Google Nearby SDK 및 런타임 권한 연결. 권한 거부 시 재시도/동일 Wi-Fi 옵션 이용.
- 새 cryptography 직접 의존성의 lock 해석은 실제 Flutter 환경에서 `flutter pub get` 필요.
- 기본 빌드에서 EOS SDK는 필수가 아니다. EOS UI 비활성화 및 네이티브 stub은 안전하게 실패하도록 설계했다.

## EOS 선택 설치 (개발용 — 실제 SDK/실기기 미검증)

1. [Epic Developer Portal](https://dev.epicgames.com/portal/)에서 제품, Sandbox, Deployment, **게임 클라이언트 전용 최소 권한 정책**의 Client ID/Secret을 준비한다. Device ID Connect 및 P2P에 필요한 권한만 허용한다. 계정 관리/서버 권한을 넣지 않는다. 정책 및 무료 조건이 맞지 않으면 이 단계에서 중단한다. 클라이언트 자격증명은 모바일 바이너리에서 추출될 수 있으므로 신뢰할 수 있는 서버 비밀로 간주하지 않는다.
2. 공식 EOS SDK 다운로드. Android는 SDK 헤더를 `android/app/eos-sdk/include/`, static-STDC AAR을 `android/app/eos-sdk/EOSSDK.aar`, AAR의 `jni/<abi>/libEOSSDK.so`를 `android/app/eos-sdk/libs/<abi>/libEOSSDK.so`로 복사한다. 공식 SDK 버전의 Android 의존성 및 Client ID 리소스를 문서대로 확인/추가하고 64비트 지원 기기로 테스트한다. 이 폴더는 Git에서 제외된다. CMake는 해당 파일이 있을 때만 네이티브 브리지를 링크한다.
3. iOS는 SDK의 `EOSSDK.xcframework`를 `ios/EOSSDK/`에 배치하고 Xcode Runner 타깃에 Frameworks, Libraries, and Embedded Content (Embed & Sign)로 추가한다. 해당 SDK 헤더 경로를 Header Search Paths에 추가한다. 소스의 헤더 탐지 조건이 실제 SDK 헤더를 찾는지 확인한다. Git에 SDK 바이너리/설정 비밀을 올리지 않는다.
4. Git에서 제외한 `eos-defines.json`에 다음 키를 넣는다. 실제 포털 값은 로컬에만 보관한다.

```json
{
  "ZZAN_EOS_FREE_ONLY": "true",
  "ZZAN_EOS_PRODUCT": "YOUR_PRODUCT_ID",
  "ZZAN_EOS_SANDBOX": "YOUR_SANDBOX_ID",
  "ZZAN_EOS_DEPLOYMENT": "YOUR_DEPLOYMENT_ID",
  "ZZAN_EOS_CLIENT": "YOUR_CLIENT_ID",
  "ZZAN_EOS_CLIENT_SECRET": "YOUR_GAME_CLIENT_SECRET"
}
```

```sh
flutter run --dart-define-from-file=eos-defines.json
```

공식 SDK가 설치되지 않았거나 플래그/값/네이티브 심볼 중 하나라도 누락되면 온라인 선택을 비활성화한다. 실제 Device ID 생성, 로그인 및 P2P 연결에 실패하면 오류를 표시하며 유료 대체 연결은 없다. 이 브리지는 SDK가 없는 환경에서는 실제 연결을 검증할 수 없으므로 배포 승인 조건을 충족하지 않는다.

공식 가이드:
- https://developers.google.com/nearby/connections/overview
- https://github.com/google/nearby
- https://dev.epicgames.com/en-US/services
- https://dev.epicgames.com/docs/epic-online-services/platforms/android
- https://dev.epicgames.com/docs/epic-online-services/multiplayer/nat-p2p-interface

## 실기기 필수 QA (미실행)

1. iPhone↔iPhone, Android↔Android, iPhone↔Android, 각 Wi-Fi/핫스팟/주변 연결로 2명·5명·10명 방 생성/입장/인증/종료.
2. 잘못된 코드, 인증 불일치/권한 거부, 공유기 격리, 다른 방 선택, 재접속, 방장 앱 종료, 백그라운드→복귀.
3. 50게임의 인원 제한 및 전체 진행, 역할별 비밀 정보, 중복 입력, 타이머, 터치 조작, 햅틱/SFX, 점수/결과.
4. EOS SDK 설정 후 서로 다른 네트워크 및 NAT 환경에서 P2P/무료 EOS 릴레이, 인증 만료, reconnect, 오류 시 폴백 부재 확인. 선택적 SDK 연동은 이 검증을 통과하기 전에는 출시 기능으로 표시하지 않는다.
5. 제한 반환값 주입 테스트: 로그인·방 참가·플레이 도중 세 가지 제한을 발생시켜 올바른 번역, 송수신 중단, 수동 로컬 연결 전환, 60초 앱 자체 보호 및 일반 연결 오류 구분을 확인한다. 제한을 재현하려고 실제 운영 EOS에 과도한 요청을 보내지 않는다.


## Android 및 언어별 검증

- API 23~28: 기존 위치/Bluetooth 권한, API 29~30: 정밀 위치 권한, API 31~32: Bluetooth 및 위치 권한, API 33+: Bluetooth 및 주변 Wi-Fi 기기 권한 확인.
- API 37 및 target SDK 37 이상: LAN에도 로컬 네트워크 권한 허용/거부를 확인. LAN은 Google Play 서비스가 없어도 앱의 직접 소켓 연결을 이용한다(동일 네트워크의 기기 간 통신 차단 설정은 별도).
- Google Play 서비스가 없는/업데이트가 필요한 기기: Nearby 실패 시 정확한 안내 및 Wi-Fi 전환을 확인. 양쪽 기기의 인증 숫자 비교, 장거리 및 권한 거부 시 로컬 대안 확인.
- 한국어/일본어/영어로 각각 기기를 변경해 새로 실행, 설정 변경·재실행 및 혼합 언어 참가자의 방·게임·EOS 제한 안내 확인. 자동 번역은 하지 않으며 언어 게임은 참가자끼리 사용할 언어를 합의한다.
- 모든 항목은 실기기에서 별도로 검증해야 한다.
