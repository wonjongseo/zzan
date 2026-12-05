# 최종 안정화 현황
기준 main b478c4dd. 이전 개선 커밋 47057014 Android [CI 47136492766](https://github.com/wonjongseo/zzan/actions/runs/47136492766): pub get, analyze --no-fatal-infos, 105 tests, Debug APK, Release AAB(61.0MB) 성공. 이전 CI에서 확인한 Kotlin 문제 해결. iOS와 새 커밋은 별도 결과를 확인해야 한다.

| 요청 | 코드 변경/테스트 추가 | 아직 확인되지 않은 범위 |
|---|---|---|
| P0 50종 판정 | 50종 네트워크 엔진 실제 종료 및 중복 정산 테스트, 로컬 일부 승패/시간 초과 테스트 | 모든 단일 기기 분기, 테스트 실행 결과 |
| P0 3언어 | 규칙/카탈로그 일치 보완, 연결 오류 3언어, 전체 가이드/시범 구조 테스트 | 원어민 전수 검수, 모든 UI 문장 |
| P0 멀티플레이 | 발신자/세션/순서/스냅샷, 점수 단위, 연결 재활용, 큐 제한, 메모리 링크 재연결 및 점수 검증 | 실제 Wi-Fi/Bluetooth와 iOS/Android 조합, 장시간 지연 및 패킷 손실 |
| P0 빌드 | 기존 Android 성공 기록, 최신 양 플랫폼 CI | 최신 CI 결과 및 실제 생성 lock, 배포 서명 |
| P1 물리 | 병뚜껑 감속/경계/비유한 입력, 컵 진행 동기화, 회전 제스처 취소 | 전체 물리 게임의 감각 튜닝 |
| P1 UI | 활성 게임 회전, 키보드/스크롤, 가로 일시정지 화면, 닉네임 줄바꿈 | 모든 UI 경로와 실기기 글꼴/센서 |
| P1 성능 | 타이머/구독 정리, 그림 점/획 상한, 네트워크 대기열 상한, 불필요 패킷 알림 감소 | 렌더링/메모리/발열 실측 및 추가 최적화 |
| P1 사양 | SPEC/README/QA 문서 현재 내용 보완 | 모든 역사적 내용 완전 정합성 검수 |

## 원칙
기능을 더 늘리지 않는다. 별도 게임 서버 없음. EOS 제외 유지. Flutter 3.38.9/Dart 3.10.8. 실기기 검증과 CI, 계정/스토어 설정은 각각 별도 게이트로 추적한다. 소스 추가만으로 테스트 통과를 주장하지 않는다. 이 문서는 출시 승인 또는 모든 분기/번역 검증 완료 선언이 아니다.

## CI 확인 추가
- 중간 안정화 커밋 `62969ced`의 [47140729497](https://github.com/wonjongseo/zzan/actions/runs/47140729497): Flutter pub get/analyze 및 158개 테스트 통과. 후속 커밋으로 빌드 취소. 최종 커밋에는 추가 테스트와 네트워크 경계 변경이 있어 독립 재검증 필요.
- 기존 47136492766 iOS job: config-only, pod install 및 lock 산출 성공. Xcode 26.6에서 generic iOS Simulator destination 부재로 실패; unsigned release는 실행되지 않았다. macos-26 고정, 필요 시 `xcodebuild -downloadPlatform iOS`, unsigned release 우선 및 simulator 빌드 독립 조건으로 CI 수정. 런타임 다운로드와 새 iOS 컴파일의 실제 성공은 미확정. Apple 안내: https://developer.apple.com/documentation/xcode/downloading-and-installing-additional-xcode-components

## 2026-12-05 — merged main CI follow-up
- Main `c6bfa7ac` [workflow 47144469765](https://github.com/wonjongseo/zzan/actions/runs/47144469765): pub get and analyze --no-fatal-infos succeeded (114 informational diagnostics), 167 tests passed; Android Debug APK and Release AAB (61.0 MB) succeeded. iOS pods and unsigned Release succeeded.
- iOS simulator Debug failed before compilation: Xcode 26.6 could not match `generic/platform=iOS Simulator` in project/workspace build requests. The checked-in Runner scheme launched Release, whose project configuration is device-only. Debug now explicitly supports both iOS SDK platforms, the shared launch action uses Debug, and CI restores the scheme after Release and checks the project-level simulator destination. The new branch requires independent CI confirmation; no device QA claimed.
