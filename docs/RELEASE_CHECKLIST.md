# ZZAN 출시 체크리스트

## 실제 기기
- [ ] Android APK/AAB 빌드 및 실기기 설치, iOS archive/IPA 빌드 및 실기기 설치
- [ ] 최소/최대 참가자, 50종 시작→실제 규칙 입력→결과→재경기, 동점·시간 초과·종료
- [ ] 작은 화면, 큰 글자, 읽기/색상 대안, 시스템 언어 및 로캘 변경
- [ ] 저사양 Android 및 iPhone에서 프레임, 소리 지연, 진동 강도/패턴, 화면 전환 및 장시간 세션
- [ ] 통화·백그라운드·광고 전환, 센서 권한/미지원, 오프라인/광고 로딩 실패
- [ ] 참가자 비밀 정보 노출, 안전한 미션 및 자발적 참여
- [ ] 한국어/일본어/영어 문구·놀이 규칙을 실제 현지 사용자에게 검수
- [ ] 신규 설치 기기 언어/영어 fallback, 수동 선택 저장, 기기 언어 복귀, OS 언어 권한 팝업 및 TTS 미설치 시 자막
- [ ] Android API별 Nearby 권한 허용/거부, Google Play 서비스 미지원/업데이트 안내, LAN 전환 및 Android/iOS 상호 연결 (혼합 언어 포함)

## 계정/정책/수익화
- [x] 앱 식별자 설정: Android/iOS `com.wonjongseo.zzan`
- [ ] 앱 이름, 상표/콘텐츠 권리 점검
- [ ] 스토어 개발자 계정, 서명 및 인증서 설정 (비밀키를 Git에 커밋하지 않음)
- [x] 사용자 제공 AdMob 앱 ID 및 배너/전면 단위 ID 코드 설정 (양 플랫폼)
- [ ] AdMob 앱 준비 상태/스토어 연결, 개인정보 동의 메시지, app-ads.txt
- [ ] Debug/Profile 및 Release 테스트 플래그로 광고 노출 검증; 실제 광고 클릭 테스트 금지
- [ ] Release 라이브 설정 및 UMP 요청 허용/거부 검증 (광고 자체 클릭 금지)
- [ ] 앱 추적 투명성 필요 여부, 개인정보 처리방침 공개 URL, 스토어 개인정보/데이터 안전 정보 정확히 작성
- [ ] 등급 설문: 알코올 언급 및 콘텐츠를 사실대로 표기; 음주 강제/폭음 경쟁 없음
- [ ] 심사용 소개, 실제 기기 스크린샷(언어별), 아이콘, 문의 이메일 및 지원 사이트
- [ ] Google Play 내부/비공개 테스트 요건 및 App Store TestFlight 검증 후 제출

## 소개 초안 (현지 검수 필요)
ZZAN — 한 대의 스마트폰으로 친구들과 함께 즐기는 50가지 파티 게임.
한국식 놀이부터 순발력·추리·랜덤·협동 게임까지 한 곳에서 플레이하세요.
참가자별 점수, 연속 파티 모드, 토너먼트와 팀 대항전을 제공해요.
인터넷 없이도 게임을 진행할 수 있으며 음주 없이도 모든 게임을 즐길 수 있습니다.

## 개인정보 처리방침 작성용 사실
- 게임을 위한 계정·자체 서버는 없음. 이름, 선택한 언어, 피드백 설정,
  즐겨찾기, 세션 기록은 기기에 저장. 세션 기록은 앱에서 삭제 가능.
- 광고 사용 시 Google Mobile Ads SDK 및 UMP가 네트워크 통신을 수행할 수 있음.
  실제 광고 설정, 적용 지역과 동의 구성에 맞춰 Google SDK의 수집·공유 항목 확인.
- 모션 센서 데이터는 지원 게임의 현지 판정에만 사용하도록 구현.
- 게시할 처리방침에는 실제 운영자/연락처/보관·삭제/권리 및 광고 처리 내용을
  확정하여 기재. 이 문서는 법적 정책 최종본이 아님.


## P0/P1 회귀 확인
- [ ] 대면 가이드 35종 및 디지털 가이드 50종: 준비→진행→실패/결과, 3언어, 실사용 규칙·동작·구호 정확성
- [ ] 인원/시간/난이도/분위기/최근/즐겨찾기 필터 조합과 랜덤 추천; 빈 목록 및 큰 글꼴
- [ ] BPM 변경, 수동/자동 시범, 음성 팩 유무, 타이머 및 앱 전환 시 중지
- [ ] 사용자 질문·제시어·미션 저장 및 사용/삭제, 언어 변경 시 사용자 입력 보존
- [ ] 단일 기기 세션 저장·앱 강제 종료·복구·중복 정산 방지, 토너먼트 복구, 이전 세션 교체 확인
- [ ] iPad/Android 태블릿 및 가로 화면: 목록, 모든 50종 조작면, 광고 배너, 키보드, 회전
- [ ] 가라앉는 컵 12ml 초과 입력, 물 채움/침몰 애니메이션, LAN/Nearby 검증
- [ ] 30분 광고 쿨다운 및 UMP 거부/철회/재허용, 낮은 화면 높이에서는 배너 숨김
- [ ] 실제 서명 키/프로비저닝, 공개 개인정보 처리방침 및 앱-ads.txt, 스토어 계정 준비
- [ ] Flutter analyze/test, Android debug/unsigned release build, iOS no-codesign build 또는 CI 확인

- [ ] 연결 선택 화면에 Wi-Fi/핫스팟과 Nearby만 표시되고 별도 원거리 SDK 없이 양 플랫폼 빌드 및 로컬 멀티플레이가 동작하는지 확인.

## v1.5.0 추가 확인
- [ ] 35개 대면 가이드 빠른 규칙/시범, 저장된 변형, 규칙 텍스트 공유, 읽기 보조, 동작 감소
- [ ] QR 생성/스캔, 유효하지 않은 초대 거부, 카메라 권한 거부 후 직접 입력, 동일 네트워크의 접속 및 QR 비공개 안내
- [ ] 광고 제거 상품 등록, 가격 조회, 검증된 구매·취소·대기·복원·환불·오프라인, 광고 차단 및 앱 재설치
- [ ] Android API 24 이상 및 QR 모델 포함 전후 APK/AAB 다운로드·설치 용량 비교
- [ ] [공개 사이트](SITE_PUBLISH.md)·[스토어 문구](STORE_LISTING.md) 운영자 검수 후 게시, 실제 등록 URL/AdMob 인증

- [ ] Re-run both native builds with google_mobile_ads 9.2.0 (Gradle 9 and iOS Swift Package Manager support); check actual ads and consent, no AdMob ID changes. Refresh generated dependency locks with flutter pub get / CocoaPods as applicable before release.

- [ ] Flutter 3.38.9 / Dart 3.10.8 dependency resolution, analyze, tests and both native builds; check generated lock files from CI before release.

## 기존 요구사항 보완 검증
- [ ] 50게임 × 3개 화면 크기 + 큰 글꼴 시작/종료, 반응속도 3회 및 도형 모드, 그룹 저장·삭제, 정밀 박자·대면 시범 렌더링 자동 테스트 통과
- [ ] BPM 50/90/160, 정밀 딸기 입력 허용 범위 및 실제 소리·진동 지연, 중단·재시작, 서로 다른 화면과 언어 검증
- [ ] Android Nearby 19.3.0 및 iOS Podfile.lock 재생성, Android Debug/AAB Release, iOS Simulator/unsigned Release 빌드 통과. CI 산출 lock 파일 검토
- [ ] 50종 전체 규칙의 결과 분기 및 현지 사용자 설명 이해도, 실제 성능·센서·네트워크 확인

## 최종 안정화 자동 검사 (실기기와 분리)
- [x] 이전 개선 커밋 47057014: 105 tests/analyze, Android APK/AAB CI 성공 ([로그](https://github.com/wonjongseo/zzan/actions/runs/47136492766))
- [ ] 최종 커밋: 전체 테스트, Android APK/AAB, iOS simulator/unsigned release. 실제 해석 lock 파일 검토 및 반영.
- [ ] 50종 네트워크 종료, 입력 경계/재접속/정산, 일부 로컬 결과, 활성 회전/키보드, 무작위 병뚜껑 궤적, 3언어 가이드 구조 검증 통과.
- [ ] 나머지 로컬 엔진 세부 승패 분기·수동 UI 경로 및 원어민 번역·규칙 검수. 실기기 필요 항목과 별개로 추적.
