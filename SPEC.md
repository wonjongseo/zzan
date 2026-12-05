# ZZAN — 제품 및 개발 사양서

- 버전: 1.5.0+8 (출시 후보)
- 업데이트: 2026-12-04
- 저장소: https://github.com/wonjongseo/zzan
- 상태: 오프라인 50종 플레이 로직, 공통 시스템, 모바일 프로젝트 및 광고 통합을 구현. 출시 후보 소스이며, 실기기 검증·실광고 설정·서명·심사 전에는 출시 완료가 아니다.
- 이 문서는 실제 구현 상태와 향후 계획을 구분한다. 확정된 사양 변경은 해당 작업 브랜치에서 즉시 갱신한다.

## 1. 제품 목표

한국의 술자리 놀이 문화를 바탕으로 한 오프라인 종합 파티 게임. 단순 규칙 안내 앱이 아니라 스마트폰이 진행자 역할을 하며 친구, 커플, MT, 회식, 여행, 집들이 등에서 즐길 수 있어야 한다.
- iOS/Android 출시 및 Google AdMob 광고 수익을 주요 사업 목표로 한다.
- 초기 50종은 무료 제공하며, 선택형 비소모성 광고 제거 IAP는 코드 구현 완료·스토어 설정 전 비활성화. 핵심 게임은 결제로 잠그지 않는다.
- 한국어, 일본어, 영어. 최초 실행 시 기기 언어 목록 중 첫 지원 언어를 선택하고, 미지원 언어만 있으면 영어를 사용한다. 설정에서 기기 언어 또는 3개 언어를 선택·저장할 수 있다. 기존 수동 언어 설정은 유지한다.
- 기본 모드는 회원가입 없이 스마트폰 한 대에서 오프라인 플레이. 2~10명, 게임별 최소/최대 인원 검증. 일부 추첨/연습은 1인도 가능하도록 후속 검토.
- 서버 유지비 0원 목표(스토어 등록비, 개발·광고 관련 비용은 별도). 무료 한도 초과 과금 등 조건부 과금 서비스는 제외. 동일 Wi-Fi/핫스팟 및 Nearby 직접 연결만 사용한다.
- 술을 실제로 마시는 행위를 게임의 조건으로 강제하지 않는다. 기본 결과는 점수, 역할 교대, 건너뛸 수 있는 무해한 미션이다. 위험한 행동, 폭음·음주 경쟁, 강요, 모욕, 성적·금전적 대가를 조장하는 미션은 제외한다.
- 오프라인 게임 실행은 광고 응답, 결제 또는 통신 성공 여부에 종속되지 않는다.

### 시장 차별화 가설
- 한국식 게임과 실제 조작형 2D 미니게임을 한 앱에 결합.
- 50종 자체보다 각 게임의 완결성, 빠른 게임 시작, 고품질 햅틱·음향·애니메이션을 중시.
- 참가자별 점수, 여러 게임을 연속 진행하는 파티 세션, 인원별 추천, 재경기.
- 원래 한국식 규칙과 디지털 변형을 명확히 구별. 외국인도 짧은 튜토리얼로 참여.
- 검증할 KPI: 첫 게임 시작률, 세션당 완료 게임 수, 재방문율, 평균 세션 길이, 광고 노출/세션, 광고 후 이탈률. 실제 경쟁 우위와 수익은 출시 후 데이터로 검증하며 보장하지 않는다.

## 2. 기술 설계

| 항목 | 방향 |
|---|---|
| 프레임워크 | Flutter/Dart, iOS/Android |
| 상태 관리 | GetX (라우팅, 세션 상태, 의존성; 매 프레임 상태는 게임 엔진 내부 처리) |
| 실시간 2D | Flame (실시간 게임 루프, 충돌, 스프라이트, 파티클이 필요한 게임에 선택 적용) |
| 물리 | Flame 및 Dart 기반 경량 물리 (Forge2D 미사용) |
| 일반 UI | Flutter Widget, CustomPainter, Flutter 애니메이션 |
| 네이티브 연동 | 플랫폼 채널, iOS Swift/Core Haptics, Android Kotlin/VibrationEffect 등 |
| 센서 | 가속도계, 자이로스코프. 비지원 기기에는 터치 대안 제공 |
| 데이터 | 로컬 설정/즐겨찾기/기록, 번들 JSON 콘텐츠; 저장 패키지는 Phase 1에서 선정 |
| 광고 | Google Mobile Ads SDK, 개인정보 동의 흐름, 테스트 광고 지원 |
| 그래픽/음원 | 독자 제작 또는 상용 사용 권리 명확한 에셋만 사용. 라이선스 및 출처 기록 |
| 서버 | 자체 서버 / 과금형 서비스 없음. 참가자 기기가 방장이 되는 LAN/Nearby 직접 연결 |

Flutter/Flame 기반이지만 모든 게임에 Flame을 강제하지 않는다. 카드, 대화 및 순번 게임은 위젯 기반; 실시간 입력/충돌 및 물리 게임은 적합한 엔진을 선택한다. Unity 및 3D는 초기 범위 외.

### 권장 모듈 구조 (예정)
- lib/app/ : 앱 진입, 라우팅, 테마, 로컬라이제이션
- lib/core/ : 서비스, 저장소, 입력, 피드백, 접근성, 광고
- lib/domain/ : 게임 정의, 참가자, 세션, 점수, 결과, 게임 규칙
- lib/features/ : 홈, 게임 카탈로그, 참가자, 설정, 기록, 세션
- lib/games/ : 게임별 독립 모듈, Flutter 또는 Flame 화면
- assets/ : 번역·카드 콘텐츠, 효과음, BGM, 그래픽, 라이선스
- test/ : 규칙·엔진 단위 테스트, 위젯 테스트
- integration_test/ : 주요 사용 흐름
- ios/ 및 android/ : 네이티브 햅틱 등 플랫폼 모듈

공통 게임 인터페이스는 입력(인원·설정·시드), 시작/정지/재개/종료, 결과, 리소스 해제를 정의한다. 게임 ID는 안정적으로 유지하고 표시 이름과 번역은 별도 관리한다. GameResult는 승자/패자/동점/순위/점수/중단 여부를 표현하며, 결과 확정은 중복 실행되지 않게 한다.

### 공통 엔진
1. Turn Engine: 참가자, 차례, 순서, 건너뛰기, 시간 제한.
2. Rhythm Engine: 일정한 BPM, 판정 창, 템포 설정, 박자 이벤트 및 오디오 동기화.
3. Touch Engine: 다중 터치, 제스처, 반응 시간, 터치 취소, 동시 입력.
4. Random Engine: 공정한 추첨, 테스트용 결정론적 시드, 후보 집합.
5. Physics Engine: 이동, 충돌, 가속도 입력, 제한된 물리 시뮬레이션.
6. Role Engine: 비밀 역할·제시어, 인계 화면, 투표·동점 재투표.
7. Card Engine: 다국어 카드, 태그, 중복 방지, 사용자 건너뛰기.
8. Session Engine: 게임 목록, 라운드, 참가자, 점수, 결과, 세션 복원.

## 3. 화면 및 플레이 모드

### 화면
- 홈: 빠른 시작, 랜덤 추천, 즐겨찾기, 최근 플레이, 카테고리.
- 카탈로그: 게임명/카테고리/가능 인원/소요 시간/난이도 필터, 검색; 게임별 규칙과 짧은 연습.
- 참가자: 이름, 색, 순서, 팀, 프리셋; 익명 참가자 이름도 자동 생성.
- 게임 화면: 명확한 시작/일시정지/나가기, 현재 차례, 입력, 소리·햅틱 제어; 위험한 화면 주변 터치와 광고의 분리.
- 결과: 점수/승패/동점, 재경기, 다음 게임, 홈 복귀. 미션은 선택하고 언제든 건너뛸 수 있다.
- 기록: 세션, 최근 게임, 점수 등 로컬 관리, 삭제.
- 설정: 언어, 효과음/BGM 별도 볼륨, 햅틱 설정, 화면 흔들림·파티클·동작 감소, 개인정보, 라이선스.
- 시각 방향: 브랜드 ZZAN, 큰 조작 영역, 한 화면 한 가지 주요 행동, 높은 대비, 게임별 고유 색/아이콘과 통일된 레이아웃. 색상만으로 정답 여부 표시하지 않는다. 최종 디자인은 기획 검토 후 확정.

### 모드
- 개별 플레이: 게임 선택 → 인원/옵션 → 규칙/연습 → 게임 → 결과.
- 랜덤 플레이: 인원/시간/선호 카테고리로 적합한 게임만 추첨.
- 파티 모드: 참가자와 라운드 수 설정 → 적격 게임을 중복 최소화해 선택 → 라운드 순서 진행 → 최종 순위. 예: 6명, 10라운드.
- 토너먼트: 대진, 동점 처리, 우승 발표.
- 팀 대항전: 균형 팀, 팀 점수와 차례.
- 커플 모드: 2인 호환 게임 필터.
- 커스텀 모드: 사용자가 게임 순서와 목록 구성.
- 비밀 정보가 필요한 게임: 화면을 넘기기 전 내용을 감추고 수신자가 확인한 뒤 공개; 이전 참가자의 정보 유출 방지. 앱 전환/백그라운드에서 숨김 처리.

### 점수 원칙
- 자동 판정이 불가능한 구두/동작 게임은 진행자가 확인한다. 음성을 실제로 인식하지 않으면서 자동 판정한다고 표기하지 않는다.
- 파티 모드에서 게임별 결과를 통일된 점수로 환산; 예시 기본 규칙은 승자 3점, 그 외 완료 1점, 무승부 동점 점수. 최종 점수 규칙은 게임군별 설계에서 확정.
- 동점·중단·참가자 변경이 있어도 정산은 한 번만 수행. 무작위 추첨 결과는 조작하거나 광고 시청 여부로 변경하지 않는다.

## 4. 목표 게임 카탈로그: 50종

아래는 구현한 전체 50종의 기획 목표 규칙 목록이다. 디지털 변형/세부 구현 차이 및 미검증 항목은 §7의 실제 상태를 참조한다. 인원수·난이도·시간은 테스트 후 조정한다. 자동 = 앱이 규칙에 따라 결과 판정, 보조 = 사람의 판정 필요. 기존 놀이의 지식은 참고하되 게임 화면, 콘텐츠, 디자인, 사운드는 독립적으로 제작한다. 상표가 포함될 수 있는 이름은 출시 전에 일반 명칭 또는 권리 확인된 이름으로 변경한다.

### A. 한국식 술자리 게임 (10)

| ID | 게임 | 인원 | 규칙 및 실제 앱 플레이 | 판정 |
|---|---|---:|---|---|
| 01 | 369 | 2~10 | 순서대로 숫자를 진행. 3/6/9가 포함된 개수만큼 박수 입력, 그 외 숫자 버튼. 시간 초과/오입력 실패. 리듬 및 실제 구두 모드 제공. | 자동/보조 |
| 02 | 31 | 2~10 | 현재 숫자 다음부터 1~3개 연속 추가. 31에 도달하는 참가자가 라운드 패배. | 자동 |
| 03 | 눈치 | 3~10 | 각 참가자 영역에서 한 번 터치, 같은 판정 시간 창의 복수 입력 또는 마지막 미입력자를 판정. 실제 숫자 외치기 보조 모드. 화면 크기로 영역이 부족하면 구두 모드. | 자동/보조 |
| 04 | 아파트 | 3~10 | 참여자 순서대로 가상의 손을 쌓고 지정 층까지 아래쪽 손을 이동, 해당 손 주인 발표. 실제 손 쌓기 보조 모드. | 자동/보조 |
| 05 | 바니바니 | 4~10 | 대상과 좌우 참가자의 역할을 표시하고 박자에 맞춰 지목·동작. 실패 참가자는 그룹 확인. | 보조 |
| 06 | 홍삼 | 4~10 | 변형 규칙을 명시하고 박자별 지목과 역할 진행, 진행자 판정. | 보조 |
| 07 | 딸기 | 2~10 | 선택한 박자 규칙에 따라 증가/감소하는 횟수만큼 탭. 실제 구호 모드와 입력 판정 모드 구분. | 자동/보조 |
| 08 | 아이엠그라운드 | 3~10 | 별명 및 횟수 호출, 네 박자 안내, 참가자 확인. | 보조 |
| 09 | 훈민정음 | 2~10 | 한글 초성 제시, 제한 시간 내 해당 단어 말하기. 중복/정답은 참가자 확인. | 보조 |
| 10 | 007빵 | 4~10 | 순서/지목 단계와 반응 역할 안내, 잘못 반응한 참가자 확인. | 보조 |

### B. 순발력·집중력 (10)

| ID | 게임 | 인원 | 규칙 및 실제 앱 플레이 | 판정 |
|---|---|---:|---|---|
| 11 | 반응속도 | 2~10 | 랜덤 대기 후 초록 신호를 터치. 조기 입력 실패, 각 참가자 동일 시행 수로 평균 또는 중앙값 기록 비교. | 자동 |
| 12 | 연타 | 2~10 | 같은 제한 시간 동안 터치 횟수 경쟁. 입력 중복·멀티터치 활용 여부는 룰에 명시. | 자동 |
| 13 | 움직이는 과녁 | 2~10 | 동일 난이도·시간의 이동 과녁 터치, 적중 점수 비교. | 자동 |
| 14 | 색깔 함정 | 2~10 | 글자 의미가 아니라 글자색에 해당하는 버튼 선택. 접근성 대체 모드 제공. | 자동 |
| 15 | 기억력 | 2~10 | 짧게 표시된 도형 위치/순서 기억 후 재입력. 정답 수 또는 도달 레벨 비교. | 자동 |
| 16 | 5초 스톱워치 | 2~10 | 시간 표시를 숨긴 후 목표 5초에서 터치, 절대 오차가 작은 사람이 승리. | 자동 |
| 17 | 흔들기 | 2~10 | 앉아서 안전하게 휴대폰을 잡고 제한된 소폭 움직임을 센서로 집계. 터치 대체 모드. | 자동 |
| 18 | 숫자 순서 | 2~10 | 섞인 숫자를 제한 시간 동안 올바른 순서로 터치. 오입력 수/시간으로 비교. | 자동 |
| 19 | 금지 버튼 | 2~10 | 정해진 대상만 탭하고 금지 대상 회피. 시간·정답·오답을 종합 판정. | 자동 |
| 20 | 균형 | 2~10 | 작은 기울기 또는 터치로 공을 영역 안에 유지, 유지 시간 비교. | 자동 |

### C. 운·랜덤 (10)

| ID | 게임 | 인원 | 규칙 및 실제 앱 플레이 | 판정 |
|---|---|---:|---|---|
| 21 | 룰렛 | 2~10 | 인원별 같은 확률의 칸, 회전·감속·선택 결과 연출. 재추첨 기능. | 자동 |
| 22 | 폭탄 돌리기 | 2~10 | 숨겨진 무작위 타이머, 차례 전달 버튼, 타임아웃 시 현재 참가자 선택; 안전한 인계 안내. | 자동 |
| 23 | 랜덤 스위치 | 2~10 | 각 차례 아직 누르지 않은 스위치 선택, 숨겨진 꽝에 해당하면 라운드 종료. | 자동 |
| 24 | 손가락 추첨 | 2~10 | 다중 터치로 참가자 표식 등록, 추첨 시 현재 입력 집합에서 하나 선택. 기기 제한 시 참가자 버튼 대체. | 자동 |
| 25 | 사다리 | 2~10 | 유효한 가로 연결과 참가자별 고유 경로 생성, 경로 애니메이션과 결과. | 자동 |
| 26 | 업다운 | 2~10 | 숨겨진 범위의 정수 추측, 높다/낮다 안내 후 다음 참가자. 맞힌 결과 판정. | 자동 |
| 27 | 병뚜껑 | 2~10 | 손가락 스와이프로 가상 물체 이동, 경계 넘지 않고 목표 가까이 보내기. | 자동 |
| 28 | 주령구 | 2~10 | 한국 전통 14면체 주령구에 착안한 가상 주사위와 안전한 선택형 미션. | 자동 |
| 29 | 지목 체인 | 3~10 | 참가자마다 지목할 상대를 정한 후 임의 경로 길이만큼 따라가 결과 발표. | 자동 |
| 30 | 가라앉는 컵 | 2~10 | 가상 물 위 컵에 가상의 액체를 추가하고 임계치 도달 회피. 실제 음주를 요구하지 않음. | 자동 |

### D. 심리·추리 (10)

| ID | 게임 | 인원 | 규칙 및 실제 앱 플레이 | 판정 |
|---|---|---:|---|---|
| 31 | 라이어 | 3~10 | 다수에게 동일 제시어, 일부에 미공개/다른 제시어, 토론·비밀 투표·정체 확인. | 자동 |
| 32 | 마피아 | 5~10 | 역할 배정, 낮·밤, 행동·투표, 동점 처리, 팀 승리 조건. | 자동 |
| 33 | 비밀 미션 | 2~10 | 참가자별 무해한 임무 부여, 종료 후 완료 여부 확인. | 보조 |
| 34 | 금지어 | 2~10 | 비밀 단어를 배정하고 대화 중 사용 여부를 참가자가 확인. | 보조 |
| 35 | 진실 둘 거짓 하나 | 2~10 | 세 문장을 등록하고 작성자만 거짓 표시, 다른 참가자가 예측 후 공개. | 자동 |
| 36 | 이미지 | 3~10 | 중립적이고 긍정적인 질문에 어울리는 사람을 한 번씩 비밀 투표. 공격적 질문 제외. | 자동 |
| 37 | 스파이 | 3~10 | 공통 장소 배정, 스파이는 장소 미공개, 질문·투표·정답 추측. | 자동 |
| 38 | 가짜 질문 | 3~10 | 한 사람만 다른 질문을 받고 답변을 공개, 다른 질문을 받은 사람 투표. | 자동 |
| 39 | 선택 예측 | 2~10 | 선택지별 참가자 답변을 비밀리에 기록 후 예상과 실제 답 비교. | 자동 |
| 40 | 블러핑 상자 | 2~10 | 한 사람이 가상 상자 속 물건을 알고 설명, 상대가 믿기/거부 선택 후 공개. | 자동 |

### E. 대화·팀워크 (10)

| ID | 게임 | 인원 | 규칙 및 실제 앱 플레이 | 판정 |
|---|---|---:|---|---|
| 41 | 손병호 | 2~10 | 조건 카드에 해당하는 참가자의 가상 손가락을 줄이고 결과 표시. 자발적 응답. | 보조 |
| 42 | 밸런스 | 2~10 | 두 선택지 중 하나를 선택하고 공개 후 결과 집계. 단순 선호엔 패자를 강제하지 않음. | 자동 |
| 43 | 진실 게임 | 2~10 | 상황별 질문 카드, 건너뛰기·응답 완료; 민감한 정보 강요 금지. | 보조 |
| 44 | 지하철 | 2~10 | 노선 또는 카테고리 제시, 제한 시간 내 중복 없이 이름 말하기. 현장 판정. | 보조 |
| 45 | 끝말잇기 | 2~10 | 마지막 글자로 시작하는 단어, 중복·차례 검증, 단어 유효성은 언어별 사전 도입 전 수동 판정. | 보조 |
| 46 | 몸으로 말해요 | 4~10 | 팀별 제시어와 타이머, 정답/패스 입력에 따라 점수. | 보조 |
| 47 | 이심전심 | 2~10 | 공통 질문에 비밀 선택을 하고 동시에 공개, 일치 수로 점수. | 자동 |
| 48 | 그림 전달 | 3~10 | 첫 제시어 → 그림 → 추측을 순서대로 넘겨 공개. 철자/동의어 판단은 수동 확인. | 보조 |
| 49 | 이마 제시어 | 2~10 | 다른 참가자가 단서를 말하고 정답/패스 입력, 손에 든 채로 안전하게 플레이할 수 있는 대체 방식 제공. | 보조 |
| 50 | 5초 챌린지 | 2~10 | 주제에 대해 제한 시간 내 3개 답하기, 앱은 타이머·제시어 제공. | 보조 |

### 게임 완료 기준 (각 게임 공통)
- 시작부터 실제 플레이, 판정 또는 진행자 확인, 결과, 재시작까지 작동. 규칙 안내만 있는 화면은 완료로 세지 않는다.
- 참가자 수, 중단, 동점, 입력 중복, 타이머 만료, 앱 생명주기 및 화면 크기를 검증.
- 설명·튜토리얼, 각 언어의 콘텐츠가 자연스러워야 한다. 최초 플레이 인지 테스트.
- 게임별 원본 에셋/효과음, 햅틱, 성공/실패 피드백 구현 및 접근성 설정 적용.
- 검증된 게임만 배포 빌드 카탈로그에서 활성화. 미구현 게임은 출시 완성 게임 수로 표기하지 않는다.

## 5. 햅틱, 효과음 및 게임 연출

- HapticService: 공통 의미 기반 이벤트 (tap, tick, impact, correct, wrong, countdown, heartbeat, reveal, finish, celebration). iOS는 Core Haptics 지원 검사 후 패턴, 필요 시 UIKit 기본 피드백. Android는 지원하는 predefined/composition/waveform 등 적절한 API와 기능 탐지, fallback. 지원하지 않거나 설정에서 끄면 무진동으로 계속 진행.
- SoundService: 저지연 SFX 프리로드, 효과음 채널/볼륨, BGM 재생·일시정지, 겹침 제어, 오디오 포커스 및 인터럽트 처리.
- Animation/Particle: Flutter·Flame의 화면 전환, 룰렛 회전, 카드 뒤집기, 충돌, 폭발(비사실적), 축하. 화면 흔들림/밝은 번쩍임은 줄이거나 끌 수 있게 설계.
- FeedbackCoordinator: 단일 게임 이벤트를 기반으로 애니메이션·SFX·햅틱 시작 시점 조정. 리듬은 프레임 번호가 아니라 단조 증가 시간과 이벤트 타임라인 기준, 연속 메서드 채널 왕복 최소화.
- 일시중지/백그라운드/화면 이동 후 진동, 타이머, BGM, 센서 구독, 파티클 해제. 재개 시 명시적으로 재시작하고 시간 판정 정책을 일관되게 적용.
- 하드웨어에 따라 진동 강도와 응답이 다르며 동일 촉감을 보장하지 않는다. 실제 iPhone과 Pixel 등 Android 기기의 물리 테스트를 통해 조정.
- 목표: 일반적 지원 기기에서 60fps, 불필요한 프레임 전체 리빌드 금지, 즉각적인 터치 응답, 게임 전환 시 동작 중단/메모리 누수 방지. 출시 성능은 실기기 측정 후 판단.

| 상황 | 햅틱 | 소리/영상 |
|---|---|---|
| 룰렛 | 칸 단위 짧은 틱, 감속 연동 | 클릭음, 회전/감속/정지 |
| 폭탄 | 심장박동과 점진적 긴장, 종료 임팩트 | 긴장음, 불꽃, 안전한 화면 흔들림 |
| 369/딸기 | 박자별 짧은 신호(선택 사항) | 메트로놈/시각 박자 |
| 카드/추리 | 가벼운 터치와 정체 공개 임팩트 | 카드 뒤집기, 드럼롤 |
| 병뚜껑/공 | 충돌 강도에 맞춘 피드백 | 접촉/충돌음, 물리 애니메이션 |
| 결과 | 성공/실패를 구별하는 짧은 패턴 | 결과 강조, 선택형 색종이 |

## 6. 광고 및 출시 정책

AdMob이 주요 수익 모델이다. 다만 사용자 체류와 광고 정책을 우선 고려한다.
- 배너: 홈, 게임 목록, 결과 등 조작과 분리된 안정적 위치 검토. 실시간 게임·정답 버튼 근처 금지.
- 전면 광고: 자연스러운 세션 종료 또는 홈 복귀 등 논리적 구간에서만; 게임 도중, 카운트다운, 비밀 역할 공개, 광고 실패 시 대기 강제 금지. 빈도 제한 및 첫 플레이 보호 정책은 광고 구현 단계에서 테스트 후 확정.
- 보상형 광고: 명확한 사전 선택 후 선택형 부가 꾸미기/콘텐츠 등 제공 가능. 핵심 게임 접근이나 승패가 광고에 의존하지 않는다.
- Debug/Profile 및 ADMOB_TEST_MODE=true(Release도 가능)는 공식 테스트 광고 단위 ID만 사용. Release는 등록된 광고 단위 ID를 기본 사용하며 UMP 허용 후 요청. ADMOB_LIVE_MODE=false로 라이브 요청 비활성화 가능.
- 통상적인 개발자 테스트에서 실제 광고 클릭 금지. 광고 미수신, 네트워크 오류, 동의 여부와 무관하게 게임 진행 가능.
- 개인정보 처리방침, 동의/옵트아웃, ATT 필요 여부, 광고 개인화·지역별 동의 및 스토어 데이터 공개를 출시 이전에 점검. 게임에는 불필요한 민감 권한을 요구하지 않는다.
- 상표, 외부 에셋 권리, 등급/지역별 분류, 스토어 정책 검토 후 제출.
- Apple은 저품질·저노력 술게임을 포화 카테고리로 취급해 심사 위험이 있다. Google Play도 과음·폭음·음주 경쟁을 긍정적으로 묘사하는 콘텐츠를 금지한다. ZZAN은 실제 플레이 가능한 독창적 파티 게임, 음주 없이 완결되는 규칙, 자발적 참여 및 안전한 미션으로 설계한다. 심사 통과를 보장하지 않는다.

## 7. 전체 구현 현황 및 출시 게이트

별도 Phase별 승인 대기 없이 최초 전체 기능을 단일 브랜치에서 구현한다. 목표 사양과 실기기 검증은 구분한다.

| 영역 | 현재 구현 | 출시 전 확인 및 차이 |
|---|---|---|
| 게임 01~10 | 차례, 369 입력, 31, 눈치, 손 쌓기, 박자 및 진행자 판정 | 실제 구두/물리 손 모드, BPM 정밀 동기화는 후속 개선 |
| 게임 11~20 | 개인별 순차 경쟁, 타이머, 터치, Flame 이동 과녁, 센서 및 터치 대체 | 기기별 센서·입력 지연, 반응속도는 3시행 중앙값, 색 인지 대체 도형 모드 구현; 검증 필요 |
| 게임 21~30 | 룰렛, 폭탄, 랜덤 선택, 멀티터치 추첨, 사다리, 숫자·제스처 게임 | 간단한 수학 기반 움직임(Forge2D 미채택); 물리 체감 튜닝 |
| 게임 31~40 | 비밀 카드 전달, 라이어, 마피아, 투표/예측/블러핑 | 실제 참가자 그룹과 규칙·동점 및 정보 노출 QA |
| 게임 41~50 | 질문·선택·협동, 단어 입력, 제한시간, 팀 몸짓, 그림 전달 | 카드 콘텐츠 확장, 언어별 검수, 실제 모임 테스트 |
| 플레이 모드 | 개별/랜덤/파티/토너먼트/균형 팀/커플/커스텀 | 한 기기 순차 진행; 토너먼트 두 사람씩 단일 탈락, 동점 재경기 |
| 홈/저장 | 카탈로그, 이름/색, 즐겨찾기, 검색/카테고리, 세션 기록 및 삭제 | 인원/시간/난이도/분위기 필터·최근 게임·라운드 경계 복구 구현; 실기기 검증 및 이름 그룹 프리셋 구현 |
| 연출 | 다크+라임 테마, 50종 자체 벡터 일러스트, 마스코트, 150단계 게임 설명(3개 언어), 10개 피드백 이벤트, 결과 파티클/진입·카드 뒤집기/폭탄 박동/주사위, iOS·Android 네이티브 WAV 재생과 햅틱, 설정 테스트 | 실제 소리 지연, 기기별 촉감, 60fps, 성능·언어·접근성 실기기 QA |
| 광고 | UMP 동의 확인 및 개인정보 설정, 홈/카탈로그 배너, 세션 종료 전면광고, 등록된 앱 ID와 실광고 단위 ID, 공식 테스트 광고 단위 ID | 실기기 광고 노출, 동의 메시지/지역별 적용 및 노출 정책 확인 |
| 출시 | Android와 iOS 플랫폼 프로젝트, 아이콘, 버전, 가이드 | 스토어 제출·서명·계정·실기기 빌드 및 테스트는 별도 |
| 선택적 확장 | 초기 범위가 아닌 IAP/보상형 광고, 사용자 제작 콘텐츠 | 광고 제거 IAP 및 사용자 콘텐츠는 구현; 보상형 광고는 미포함 |

### 현재 결정한 세부 사양

- 배포 후보 카탈로그에는 50종의 플레이 코드가 포함된다. 테스트로 화면 진입을 확인하는 것과 모든 게임의 전체 규칙·실기기 품질을 검증하는 것은 다르다.
- 세션 점수: 승자 3점, 패자 0점, 그 외 1점. 동점 최고점 참가자는 공동 승자, 건너뛴 라운드는 점수 없음.
- 참가자 2~10명, 각 게임 최소 인원은 lib/domain/catalog.dart를 기준으로 한다. 단일 기기 및 가로/세로 적응형 화면. 팀 대항전은 4/6/8/10명. 커플 모드는 2명 호환 게임만.
- 앱을 백그라운드로 보내면 진행 타이머/센서/피드백을 정리하고 중단 안내 후 라운드를 종료할 수 있다. 진행 중 임의의 시간 판정 재개는 지원하지 않는다.
- 신규 설치 시 기본 BGM 켜짐(35%). 기존 저장값 유지. 무진동·무음 플레이 가능. 음성/동작의 실제 인식은 하지 않고 보조 게임에서 사람의 확인으로 처리.
- Debug/Profile은 공식 테스트 광고 사용. Release는 등록된 플랫폼 앱 ID와 광고 단위 ID를 기본 사용하고 UMP 허용 시에만 실제 광고 요청. 테스트 모드 또는 라이브 비활성화 플래그 지원. 첫 2개 완료 세션 보호, 3회차 이후 세션 종료 시에만 전면광고(30분 쿨다운), 로드 실패 시 건너뜀. 기본 광고는 게임 중 노출하지 않음.
- 양 플랫폼 스토어 앱 식별자는 com.wonjongseo.zzan으로 확정. Android Kotlin namespace는 기존 com.zzan.zzan 유지.
- 출시 절차, 실광고 및 배포 설정은 README.md와 docs/RELEASE_CHECKLIST.md에 관리한다.

### v1.1.0 체감 품질 개선

- 50종 각각의 독자적인 벡터 일러스트(`PartyArt`), 홈 마스코트, 카탈로그/설정/게임 시작·플레이 헤더에 시각적 정체성을 제공. 오프라인, 외부 이미지 권리·네트워크 의존 없음.
- 게임마다 준비·진행·결과 3단계를 실제 디지털 규칙에 맞추고 한·일·영으로 제공. 참가자 설정에서 설명을 열 수 있고, 매 라운드 시작 전에 규칙을 읽고 고정 시작 버튼으로 진행한다.
- 공통 피드백: 터치, 틱, 충격, 정답, 실패, 카운트다운, 심장박동, 공개, 종료, 축하. 물리 터치와 버튼 콜백 중복은 42ms 내 합치고 룰렛 틱은 75ms 간격으로 제한한다. 진입 확대, 이벤트별 테두리, 결과 파티클, 비밀 카드 뒤집기, 폭탄 박동, 주사위 공개. 동작 감소 및 시스템 애니메이션 설정을 존중한다(기존 게임별 애니메이션은 기존 정책 유지).
- 오디오: 원본 합성 WAV 10개 + 파티 BGM 1개, iOS AVAudioPlayer(복수 재생·믹싱)와 Android SoundPool/MediaPlayer. 별도 오디오 플러그인 제거; 프리로드 완료 전에도 로드 후 재생. 신규 설치 BGM 35% ON, SFX 75% ON, 기존 설정 유지. 설정에서 독립 햅틱·효과음 테스트를 제공. iOS에서 사용자가 오디오를 켜면 무음 모드 중에도 재생 가능; OS 볼륨 및 지원 하드웨어의 제한은 적용.
- 햅틱: 짧은 입력은 iOS UIKit, 중요 이벤트는 Core Haptics, Android VibrationEffect. 지원하지 못할 때 Flutter 기본 햅틱으로 대체. 네이티브 재생 요청 반환값은 실제 촉감·청취를 보장하지 않는다.
- 게임 종료는 BGM만 멈추고 결과 효과음·진동을 끝까지 재생; 라운드 이탈·백그라운드 시 모든 피드백 정리. 타이머의 숨겨진 정답/종료 시점을 피드백으로 노출하지 않는다.
- 출시 게이트: iPhone 실기기에서 Xcode 빌드 및 설정 테스트, Android 실기기 빌드·입력/오디오/진동, 각 게임의 작은 화면 레이아웃과 룰 검증 필요. 이번 구현은 체감 품질 개선이며 출시 승인이나 실기기 체감 검증을 의미하지 않는다.

### v1.2.0 직접 제스처·오디오 다양화

- 게임 17: 화면 좌우 번갈아 플릭(6초, 유효 방향 전환만 득점), 센서 선택은 유지. 게임 20: 슬라이더 제거, 공 직접 드래그·센서 제어와 시간별 드리프트, 중앙 누적 시간 판정.
- 게임 21: 손가락 플릭 방향/속도에 반응하는 룰렛 회전·감속·톱니 음향. 무작위 당첨은 제스처와 독립이며 양방향 최종 화살표 정합성 유지. 간편 회전 버튼은 보조 수단.
- 게임 27: 병뚜껑 시작 영역에서 위로 플릭. 화면 크기로 정규화한 거리·방향·속도 → 목표와의 2차원 착지 오차(낮을수록 좋음), 감속·회전·충돌음과 1인 1발사. 짧은 탭·아래쪽·취소 제스처는 무효.
- 게임 28: 주령구를 직접 튕기면 굴림 연출과 무작위 1~14면 공개. 간편 굴리기 유지. 게임 30: 컵 누름 3ml, 120ms당 1ml 증가(당시 12ml 제한, 현재 폐지), 손을 떼어 물 추가 확정, 취소는 무효. 물소리·침몰 효과음.
- 게임 24 멀티터치 추첨, 게임 48 그림 전달도 비스크롤 조작판으로 분리. 그림 좌표는 해상도 독립 정규화. 제스처 화면은 세로 스크롤과 입력 경쟁 방지. 답 선택·투표·숫자 선택 등 정밀 판단용 버튼은 유지.
- 자체 제작 음원: PCM WAV 효과음 39종(기본 10, 반복 변형 7, 게임 전용 13, 기억력 음계 9), 스테레오 BGM M4A 5곡(레트로/아케이드/그루브/미스터리/칠). 합성 원본과 생성 도구 포함; 외부 음원 불필요. 10개 기존 촉각의 의미는 유지, 게임별 효과음 매핑·반복 변주·종료 팬페어, 오디오 별도 볼륨. BGM 자동 카테고리 선택 또는 설정에서 고정·6초 미리듣기. 숨은 타이머 게임 16은 BGM 금지로 시간 힌트 제거.
- iOS AVAudioPlayer, Android SoundPool/MediaPlayer로 자체 WAV/M4A 프리로드/재생; 중요 이벤트 음향 우선순위 및 오래된 Android 대기 효과음 폐기. 네이티브 빌드/실기기 재생 품질 확인 필요.

### 승패 및 예외 처리 회귀 보강 (2026-12-05)
- 멀티플레이 33/34는 성공자만 승리, 실패자는 패배(전원 실패 포함). 35/40 오답자는 패배, 36 긍정 투표는 하위 득표자를 패자로 만들지 않음, 41은 0이 된 사람만 패배하고 생존자는 승리. 단일 기기 판정과 일치시킨다.
- 중복 참가자 ID, 대소문자만 다른 진실/거짓 문장, 중복 투표·지연 선택, 일시중지 후 점수 확정을 방어한다. 단일 기기 눈치 게임도 30초 제한을 적용한다.
- 네트워크 50종 종료 테스트를 최소 인원과 10인으로 확장하고 판정 회귀 테스트를 추가한다. CI 및 실기기 미검증 상태는 출시 승인과 구분한다.

## 8. 품질·작업 규칙

- 항상 최신 main 기준 별도의 브랜치; 구현과 SPEC.md 변경을 동일 브랜치에서 커밋·푸시.
- 명시 승인 없이 main 직접 수정/병합하지 않음. 초기 커밋은 사용자가 먼저 생성한 main을 기준으로 한다.
- 사용자에게 실제 브랜치명 기준 main 병합 명령 제공. 병합 커밋 편집기가 열리지 않도록 --no-edit 사용.
- 각 작업은 dart format, flutter analyze, flutter test 및 가능한 빌드/통합 테스트를 실행하고 결과를 사실대로 보고. 실행 불가 또는 실기기 미검증은 명시.
- 신규 기능은 빠른 시작, 오프라인, 화면 회전 지원 범위, 중단·복구, 데이터 삭제, 접근성, 광고 정책과의 정합성을 확인.
- 최종 배포 기준은 테스트·성능·스토어 정책·광고·라이선스 확인 및 실제 기기 QA. 미완성 기능이 완료된 것처럼 보이지 않게 관리.
- 의견 요청시 객관적이고 냉정하게 장단점·대안을 설명하고 인라인 도식/UI 예시 사용(이미지 파일은 요청 시에만).
- 작업 결과 보고는 변경사항, 검증 상태, 브랜치 및 병합 커맨드 위주로 간결하게 작성.

## 9. 참고자료

- Flutter platform channels: https://docs.flutter.dev/platform-integration/platform-channels
- Flame: https://docs.flame-engine.org/latest/
- Core Haptics: https://developer.apple.com/documentation/corehaptics/
- Android haptics: https://developer.android.com/develop/ui/views/haptics
- 한국민속대백과사전 술게임: https://folkency.nfm.go.kr/topic/detail/12048
- Apple App Review Guidelines: https://developer.apple.com/app-store/review/guidelines/
- Google Play inappropriate content: https://support.google.com/googleplay/android-developer/answer/9878810
- AdMob interstitial guidance: https://support.google.com/admob/answer/6066980
- AdMob test ads: https://support.google.com/admob/answer/9388275

## 10. 변경 이력

| 날짜 | 변경 |
|---|---|
| 2026-12-01 | v1.2.0: 8개 게임 조작면 개선, 독자 음원 39 SFX/5 BGM, 게임별 음향·음악 선택 및 미리듣기. 실기기 검증 필요. |
| 2026-12-01 | v1.1.0: 네이티브 효과음/BGM·햅틱, 50종 벡터 아트, 3개 언어 게임 가이드, 공통 및 주요 게임별 애니메이션, 피드백 테스트. 실기기 검증 필요. |
| 2026-12-01 | 전체 오프라인 50종, 공통 플레이 모드 및 연출, 로컬 설정·기록, 광고 통합을 한 작업 브랜치에서 구현. 실기기/스토어 검증 전 출시 후보. |
| 2026-12-01 | 초기 기획 및 50종 카탈로그, 오프라인·Flutter/Flame/GetX, 네이티브 햅틱과 연출, AdMob 중심 수익화, 단계별 개발 계획 및 브랜치 작업 원칙 정리. |


### v1.3.0 영상형 튜토리얼 및 파티 몰입감 (2026-12-02)

- 50종 전체: 게임별 독립 스토리보드, 15초(준비/진행/결과 3개 장면), 한/일/영 자막, 일시정지·재생·구간 선택/탐색·다시 보기. 네트워크, MP4, 실사 영상 없이 Flutter 벡터 렌더링. 예제와 실전의 랜덤값/역할은 완전히 분리한다. 실제 화면의 모든 조작을 재현하는 녹화물이 아닌 예시 애니메이션이다.
- 선택형 음성 설명: iOS AVSpeechSynthesizer, Android TextToSpeech(네트워크 미사용 음성 선택, 설치되지 않은 음성 제외). 미지원 기기는 자막으로 대체. 시작·종료·백그라운드·탐색 시 음성 정지, 모션 감소 설정 시 자동 재생 대신 수동 장면 탐색.
- 50종 연습 버튼: 일반 게임 엔진과 판정 기준을 그대로 사용하지만 가상 참가자 및 별도의 랜덤/상태를 생성. 연습 종료/뒤로가기/결과는 다시 가이드로 복귀, 실제 라운드의 점수·승패·히스토리·완료 광고에 미반영. 연습과 실전은 선택 난이도를 공유한다.
- 선택형 도전 난이도 11종: 369(3초), TAP(3초), 과녁(1.5배 속도/작은 크기), 색상(8초), 기억력(7개/12초), 스와이프(4초), 순서(20초), 초록 원(320ms 이동), 균형(강한 드리프트), 병뚜껑(범퍼), 컵(낮은 숨은 한계). 기존 표준 규칙 유지. 표준 영상 가이드와 도전 규칙 차이를 함께 표시.
- 룰렛 림/그라데이션/페그, 폭탄 심장박동과 불꽃 및 결과 폭발 연출(남은 시간 비공개), 병뚜껑 마찰 감속과 벽/범퍼 반사 및 실제 경로 잔상/착지 점수 일치, 주령구 원근 회전, 컵 수면 물결·물방울, 비밀 카드 캐릭터와 가림 화면, 참가자 색상별 얼굴, 결과 축하 입자. 모든 효과는 원본 코드 그래픽.
- 참가자 연승 및 단독 선두 역전 표시: 중복 정산 무효, 패스/승패 없는 라운드는 연승 유지, 실제 경쟁에서만 연승/역전 계산. 토너먼트는 선두 역전 배지 제외. 기존 세션 점수 계산 및 랜덤/파티 모드 유지.
- 이전 제스처·오디오 개선(v1.2.0)의 변경을 모두 포함. 테스트 코드에 스크립트/타임라인/경로/모멘텀/연습 분리 확인을 추가한다. 실행 환경의 Flutter/Dart SDK 부재로 앱 빌드·Flutter 테스트 미실행: 출시 전 iOS/Android 실기기와 CI에서 검증 필요.

| 2026-12-02 | v1.3.0: 50종 영상형 가이드, 연습, 선택 음성, 도전 난이도 11종, 물리·캐릭터·연승/역전 연출 코드 반영. 실기기/Flutter 검증 필요. |


## v1.4.0 — 다기기 멀티플레이 (2026-12-02)

- 한 기기의 기존 50게임과 인터랙티브 설명·소리·햅틱 유지. 별도 다기기 모드는 2~10명(게임별 최소 인원), 방장 중심 대기실·준비·게임 선택·랜덤 1~15라운드, 점수·결과·재접속, 비밀 카드/투표를 구현했다.
- 연결: LAN TCP + AES-GCM/256비트 초대 토큰, Google Nearby Connections iOS/Android 브리지 및 양쪽 인증 번호 확인. Wi-Fi 또는 핫스팟 접근 및 OS 권한이 필요하다.
- 조건부 비용이 발생하는 Firebase/클라우드 무료 티어/유료 TURN·릴레이/별도 서버 운영은 제외했다. AdMob 유지.
- 원거리 온라인 기능은 현재 출시 범위에서 제외한다.
- 50종의 별도 멀티플레이 진행 로직을 구현했으며 #11~20, #27은 기존 조작형 엔진의 실제 제스처를 각 기기에서 실행한다. 나머지는 공유 규칙·상태와 입력 변형을 사용한다(일부 원본과 다른 연출·방장 판정). 원거리 음성/영상, 공개방, 방장 이전, 프로세스 종료 후 원격 방 복구는 제외. QR 초대는 v1.5.0에서 LAN용 구현.
- 검증 상태: 정적 구조 검사만 실행 가능. Flutter 테스트 소스는 추가했으나 해당 환경에 Flutter/Dart/Xcode/모바일 SDK와 실기기가 없어 실행하지 못했다. 새 의존성 lock 해석, iOS/Android 컴파일, 실기기 LAN/Nearby 상호운용 검증 필수.
- 상세 설정, 제한과 QA: [docs/MULTIPLAYER.md](docs/MULTIPLAYER.md).

## v1.4.2 — Android 연결 및 다국어 (2026-12-02)

- 언어: 한국어·일본어·영어의 UI, 50종의 게임명·규칙·3단계 애니메이션 설명, 역할·로컬 연결 상태와 오류 안내를 제공. 기기 언어 자동 감지, 설정의 수동 선택 및 저장, 기기 언어 변경 시 다시 반영. 미지원 언어는 영어로 대체. OS의 앱별 언어 설정은 기기 언어 모드에서 적용된다. 앱 내부 선택은 OS의 앱별 언어 자체를 변경하지 않는다.
- 음성 설명은 선택한 언어의 기기 내 TTS 음성이 설치돼 있을 때만 재생하며 없으면 자막으로 안내. 번역 서버/유료 API를 추가하지 않는다.
- Android: Nearby 사용 전 Google Play 서비스 가용성 검사, Bluetooth/Wi-Fi/위치 권한 요청 및 명확한 3개 언어 오류 표시. Google Play 서비스가 없거나 업데이트가 필요하면 LAN 선택 안내. LAN 연결에는 Play 서비스 검사 없이 Android API 37 및 target SDK 37 이상에서 로컬 네트워크 런타임 권한만 요청한다.
- iOS: Bluetooth 및 로컬 네트워크 시스템 권한 설명의 한·일·영 지역화 리소스 추가. OS 권한 팝업은 OS 앱 언어를 따르며 앱 내부 선택과 다를 수 있다.
- 다기기 참가자의 UI 언어는 각자 선택하며 게임 상태는 동일한 프로토콜로 전달. 사용자 작성 텍스트·닉네임·언어 의존 단어 놀이를 자동 번역하지 않는다.
- 검증: 단위/위젯 테스트 코드 추가. Flutter/Dart와 모바일 SDK/실기기 미설치 환경으로 실제 Android/iOS 컴파일, 권한 동작, 빌드 및 다기기 검증은 미완료. 출시 전 릴리스 체크리스트 실행 필수.


## Face-to-face guide first
- Home suggests a classic game without participant registration. 35 suitable games have separate Korean/Japanese/English face-to-face guides, animated sequence examples and optional phone variants. Traditional rules may vary by group; no compulsory drinking.
- Other existing digital games remain available. Digital rules must be labelled as phone variants. Gesture demonstrations are enhanced; exact pose/rhythm and translations require human review.
- Floating cup: remove 12 ml turn cap; retain hidden sinking threshold and 100 ml absolute virtual capacity. Local and multiplayer validation allow up to 100 ml per input. Full capacity auto-commits; ordinary release commits a turn.


### App icon — full bleed
Preserve the original lime and lavender ZZ marks and dark inner background. Remove the baked-in outer border and rounded corners; enlarge artwork by 8/7 with a centered crop. Export opaque square iOS and Android launcher assets at every existing size. Platform launchers apply their own mask.


## Customer support — bug reports and inquiries
- Settings includes separate bug report and inquiry entries in Korean, Japanese and English. Users enter a subject and message and can copy the recipient or complete draft.
- Recipient: visionwill3322@gmail.com. Native iOS/Android mailto opens a user-controlled mail composer; ZZAN never sends automatically or uploads support data. No paid API, backend, extra dependency or mail permission. Mail delivery requires a user's configured mail app/service and connectivity.
- Bug prompts request reproduction details and optional manually entered device/OS information. No automatic identifiers, logs, history or device data collection. Users may attach screenshots in their own mail app.
- If no mail handler can be opened, show localized copy/manual-send guidance. Validate blank fields and keep draft on screen when returning.
- Test mailto Unicode/reserved-character encoding; verify native mail launch, cancellation, no-handler fallback, and localized screens on both platforms before release.


## Production AdMob configuration (2026-12-03)
- App identifier (Android applicationId and iOS bundle ID): `com.wonjongseo.zzan`.
- Android app: `ca-app-pub-9712392194582442~3779834920`; banner: `ca-app-pub-9712392194582442/8892560800`; interstitial: `ca-app-pub-9712392194582442/6932164768`.
- iOS app: `ca-app-pub-9712392194582442~3352012402`; banner: `ca-app-pub-9712392194582442/1679838084`; interstitial: `ca-app-pub-9712392194582442/5427511405`.
- Debug/Profile defaults to official test ad units. Release defaults to live ads only after consent permits requests; explicit test mode takes precedence. Placement retained; superseded by the 30-minute interstitial cooldown in release readiness. Actual serving, consent, store linkage and real-device builds remain unverified.
- Android applicationId change from com.zzan.zzan means earlier installs are separate apps and app-private data is not automatically migrated. Existing Kotlin namespace and channels retained.


## P0/P1 release-readiness (2026-12-03)
- Product direction: face-to-face first. 35 of 50 games (#1–10, #25–27, #29–30, #31–50) have independent three-step Korean/Japanese/English physical-play guides; all 50 digital guides can be opened without creating players. The other 15 remain device-centered. References for common Korean rules: https://hanpangaja.com/rules/ , https://kvillage.jp/school/tachikawa/blog/288832/ , https://10mag.com/10-korean-drinking-games-you-have-to-try/ . Rules are independently written, house variants are labelled and drinking is optional.
- Discovery: participant count, estimated 2/5/10 min, estimated difficulty and mood, face-to-face, favorites, recent history and filtered random suggestion avoiding recent games when possible. Duration/difficulty are editorial estimates, not measurements.
- Animated pose/hand sequences, hand stack, clapping, pointing, rabbit/carrot, sinking cup; generic card/role illustrations for other games. Finite playback, manual steps, device TTS, tempo, reduced motion. Metronome 50–160 BPM, timer presets 5–90 seconds and chants. Native installed voices only; exact rhythmic synchronization is not certified. House-rule choices for appropriate real-world games, separate from digital difficulty.
- Local custom questions/words/missions (up to 100 each); additional three-language built-in prompts. Custom content is used in the applicable single-device games, not automatically translated or sent to multiplayer rooms. Recent history and round-boundary checkpoints restore players, queue, round, scores, streaks and tournament bracket; an interrupted round restarts. No active secrets/timers/remote sessions are serialized.
- Android/iOS landscape allowed; compact navigation, scroll-safe filters, bounded content width, wide gesture board split, inactive tab ticker suppression and repaint isolation. Actual device layouts/performance remain unverified.
- Game fixes: distinct rhythm targets, duplicate floor draw prevented, timer ticks account for delayed callbacks, Japanese word ending in ん/ン loses, simultaneous network nunchi window retained, floating cup visual descent and splash with 100ml absolute capacity (not 12ml per turn). Preserve all other game modes.
- AdMob production IDs unchanged; 30-minute cooldown, UMP recheck on consent change and session completion, no in-game interstitial. Android optional release signing via ignored key.properties; no debug-key fallback for unsigned release. iOS provisioning remains external. In-app localized privacy information and deletion of saved party data. Only LAN/Nearby multiplayer is supported; no metered fallback.
- Validation: regression test source for guide coverage, discovery, session restoration, cup, multiplayer edge case, drawing and local-data deletion. SDK and real-device builds are not available in the editing environment; no successful Flutter analyzer/test or signed-release claim. Manual translation/rule review, gesture tuning, accessibility/performance measurements, store consent and publication remain release gates. See docs/P0_P1_STATUS.md.


## 원거리 멀티플레이 — 향후 검토 (2026-12-03)
- EOS(Epic Online Services)는 앱 용량, 빌드 복잡도, 외부 서비스 의존성과 실제 술자리 보조 앱의 사용 목적을 고려하여 현재 출시 범위에서 제외했다. SDK, 연결 코드, 설정, 오류 UI 및 전용 테스트를 제거한다. 현재 연결 방식은 동일 Wi-Fi/핫스팟과 Bluetooth/Wi-Fi 기반 Nearby 두 가지다.
- 향후 원거리 플레이 수요가 충분할 때 EOS 또는 다른 무료 P2P 방식을 재검토할 수 있다. 도입 전 최종 배포 용량, 무료 정책/사용 한도, 조건부 과금 부재, 개인정보, 유지보수 비용 및 iOS/Android 상호운용을 평가한다. 현재 구현 또는 출시 약속이 아니며 별도 사용자 승인 없이 재도입하지 않는다.
- 검증: 소스 및 설정 정리 후 Flutter analyze/test, 두 플랫폼 빌드 및 LAN/Nearby 회귀 확인 필요.


## v1.5.0 — 출시 품질 개선
- 모든 50종 디지털 가이드의 3개 언어·3단계 구조 점검, 35종 대면 가이드의 빠른 규칙/동작 시범 탭, 텍스트 규칙 카드 공유, 게임별 변형 선택 로컬 저장 및 삭제. 실제 모임의 다양한 룰은 변형으로 명시. 홍삼의 서로 다른 지목 연속 진행, 007의 재지목/재시작, 369의 별도 두 박수 예시, 일본어 끝말잇기 결과 안내 등 수정. 가이드 참고: https://hanpangaja.com/rules/ , https://hanpangaja.com/rules/bunny-bunny/ , https://hanpangaja.com/rules/zero-zero-seven/ , https://namu.moe/w/홍삼(게임) . 독립 작성한 설명이며 일부 제시어·대면 연출에 실제 모임 검수가 필요하다.
- 추천은 후보를 한 번씩 순환하며 최근 게임은 후순위로 사용. 같은 Wi-Fi/핫스팟 초대 QR 생성·읽기, 로컬 IP·포트·256비트 토큰 형식 검증, 확인 후 참가, 카메라 실패/권한 거부 시 복사 입력. QR은 방 접근 권한이므로 비공개로 공유. 별도 서버 없음. Android QR 라이브러리의 번들 모델은 오프라인 스캔을 지원하되 배포 용량 증가를 측정한다.
- 비소모성 광고 제거 상품 ID `zzan_remove_ads`. `ZZAN_IAP_ENABLED=true`와 Android 공개 라이선스 키 설정이 준비된 빌드에서만 활성화; 스토어 상품이 조회된 경우만 구매 가능. iOS StoreKit2 검증된 현재 권한, Android 서명·상품·패키지·상태 확인 후 제공/거래 완료. 스토어 조회 실패 시 이전 검증 결과 유지. 환불/복원/다중 기기는 실제 스토어 테스트가 출시 조건. 서버 기반 위변조 방어 및 실시간 환불 알림은 없으며 로컬 캐시의 한계가 있다. Android 최소 지원 API 24로 변경(결제 SDK 요구). 광고 기본 정책과 AdMob ID 유지.
- `docs/site/` 개인정보·지원 페이지 및 app-ads.txt 게시용 원본과 `docs/STORE_LISTING.md` 3개 언어 스토어 문구 제공. 운영자 검수·공개 URL·스토어 등록·서명·AdMob 검증은 계정 권한 및 실제 정보 확인 후 수행. EOS 재도입 없음.
- CI: 당시 Flutter 3.50.1 고정(현재 3.38.9로 변경), info 린트는 보고하되 실패 처리하지 않으며 경고/오류는 계속 실패 처리. 테스트/빌드 결과를 개별 확인한다. 실제 통과 여부는 Actions의 해당 커밋 결과 기준.


### Native build compatibility (2026-12-03)
- CI at `976419df` passed all 98 automated tests and Dart analysis; Android failed inside google_mobile_ads 6.0.0 (`configurations.all` on Gradle 9.5), and iOS could not obtain Xcode build settings (older AdMob plugin also lacked SPM support). Pin google_mobile_ads 9.2.0, which includes the Gradle 9 fix from 7.0.0 and SPM/UIScene support from 8.0.0. Keep ad unit IDs and existing ad policy. Set CocoaPods target explicitly to the existing iOS 15 deployment target; enable detailed iOS CI diagnostics. The iOS root cause is not yet established; successful native builds are still required. Regenerate dependency locks using the actual resolver before release, not fabricated lock entries.


### Dart 3.10.8 compatibility
- Target Flutter 3.38.9 (Dart 3.10.8) in both CI jobs to reproduce the developer environment; no global Flutter upgrade required for this baseline. Pin in_app_purchase 3.3.0, Android 0.5.0 and StoreKit 0.4.13; later Android plugin versions require Dart 3.12. Existing signed-purchase verification and restore APIs remain available in 0.5.0. Pin QR scanner 7.5.0 and share_plus 12.0.2, retain AdMob 9.2.0. Package manifests declare compatibility with the Dart/Flutter baseline. Re-resolve dependencies using flutter pub get; do not hand-edit generated locks. CI uploads resolved pubspec.lock for review. Android build tooling adjusted to AGP 8.13.2 (also used by AdMob 9.2.0), Gradle 8.14 and Kotlin 2.2.20 rather than newer 9.3/9.5/2.4 tooling outside Flutter 3.38's known range. Native build and resolver results remain subject to CI verification. No changes to game or purchase behavior, ad IDs or EOS exclusion.


## P0/P1 기존 요구사항 보완 (2026-12-04)
- 리듬: 단조 시계 기준으로 BPM 50~160, 반 박자 위치 계산 및 지연 시 지난 신호 생략. 디지털 5/6/7/8/10 게임의 네 박자, 딸기 선택형 정밀 판정(준비 1박자+8개 반 박자 슬롯, 최대 100ms 또는 슬롯 간격 1/3 허용, 각 슬롯 중복 불가), 설정을 라운드 중 고정. 구두·손동작은 진행자 판정. 네트워크 리듬은 기존 공유 변형 규칙 유지.
- 반응속도 3회 중앙값, 조기 입력·시간 초과 10000ms; 색깔 함정 도형 모드(시작 후 고정), 균형 타이머 누적 실제 시간 기준 및 병뚜껑 감속 궤적 개선.
- 참가자 이름 그룹 최대 10개를 저장·불러오기·덮어쓰기·삭제하고 팀/커플/게임 최소 인원 조건을 검증. 파티 데이터 삭제에 그룹 포함.
- 대면 시범: 1–10 및 25–30 중 대상 15종의 손동작/지목/이동/박자 시범 개선, 31–50은 각 게임의 독립 단계별 도식과 애니메이션. 41/46/48 기존 인물/손 그림 유지. 한국어·일본어·영어 규칙 문구와 일부 카탈로그 안내를 새 로직에 맞춤. 모든 35종은 예시 기반이며 실사 영상·완전한 손동작 인식이 아니다.
- 50종 가이드와 소스 구조 검토, 테스트 확장(3개 화면 크기와 큰 글꼴에서 전 게임 시작/건너뛰기, 반응속도 3회, 도형 모드, 그룹 저장, 박자 계산, 대면 시범 렌더링). 모든 게임의 모든 승패 분기 및 3개 언어 원어민 검수는 이 자동 테스트의 범위를 넘어선다.
- 기존 CI 확인: Flutter 3.38.9/Dart 3.10.8에서 의존성 해석·analyze(info 제외)·98 테스트 성공. Android Nearby 19.5.1 Kotlin 2.4 메타데이터 충돌로 19.3.0으로 조정; iOS AdMob 6.0.0의 기존 Podfile.lock 제거 및 재해석, CI에서 Podfile.lock 산출. 새 CI에는 Android AAB release 및 iOS 무서명 release 빌드 추가. 최신 커밋 자동검사 및 실제 빌드 결과는 Actions 기준, 성공으로 추정하지 않는다.
- 기존 Wi-Fi/핫스팟/Nearby Bluetooth 연결 로직 및 게임 50종 유지. SDK 버전 교체 후 실제 기기 상호운용 검증은 필요. EOS 및 서버 비용 도입 없음.
- 상세 점검 범위와 남은 검증: [docs/REQUIREMENT_AUDIT.md](docs/REQUIREMENT_AUDIT.md).


## 최종 안정화 점검 (2026-12-04)
- 기준 main `b478c4dd`, 이전 커밋 `47057014`의 Android CI 47136492766: 의존성 해결, analyze(info 비치명), 105개 테스트, Debug APK, Release AAB(61.0MB) 성공. 이는 이전 커밋 증거이며 최신 브랜치 및 iOS까지 통과했다는 뜻이 아니다.
- 다기기: 50종 전부 실제 종료 결과까지 진행하는 결정적 호스트 테스트, 중복 정산/위조 송신자/잘못된 단계·정수 버튼/잘못된 스냅샷/시간 초과·점수 동기화 점검 추가. LAN은 연결 객체별 종료, 읽기/쓰기 큐 64개 제한, 5초 flush 제한, 메시지 직렬화 시점 개선. 시스템 시각 변경에 영향을 받지 않는 방 시계. 실제 LAN/Nearby 무선 품질 및 보안 침투 검증은 별도.
- 로컬 게임: 눈치 동시 판정 180ms 포함 및 경계 정리, 일시중지 후 조작 방지, 타이머·구독 정리, 반응/균형/숫자 순서 점수 범위, 그림 메모리 상한(128획/4096점) 및 중복 가까운 점 생략. 화면 크기 변경 중 제스처 취소, 컵 입력 재동기화, 병뚜껑 궤적 유한/경계 검증과 이중 감속 제거. 전 게임의 모든 입력 분기/실측 성능 보증은 아님.
- UI: 실제 라운드 진행 중 회전, 단어 입력·가상 키보드, 대화/시간 초과/업다운 결과 테스트 추가. 다국어 카탈로그/가이드/시범 전체 구조 검사 강화, 일부 번역 불일치 수정. 원어민 전수 검수는 미완. 44번 네트워크 진행자 확인이 15초 내 없으면 벌점 없는 라운드 건너뛰기로 종료. 로컬/다기기 변형 규칙은 구분.
- 최신 검증 상태와 남은 범위는 docs/FINAL_STABILIZATION.md 및 GitHub Actions 참조. 실제 양 플랫폼 무선/음향/성능/결제/서명·스토어 게이트는 유지. 새로운 기능 또는 서버·EOS 도입 없음.

- 중간 커밋 `62969ced` 자동 검사에서 158개 테스트 및 analyze 성공. iOS CocoaPods 해석 성공 이후 Xcode 26.6 runner에 simulator destination이 없어 실패한 로그를 확인했으며, CI에 필요 시 iOS runtime 설치 및 독립 unsigned release 빌드를 추가했다. 최종 커밋 결과는 아직 미확정.


## 2026-12-05 — 출시 후보 CI 보완
- main `c6bfa7ac`의 Actions 47144469765에서 Flutter 테스트 167개, Android Debug APK/Release AAB, iOS unsigned Release 빌드 성공. 정적 분석은 정보 수준 114건을 허용한 설정으로 통과했다.
- iOS Debug 시뮬레이터 대상 선택 실패 대응: Runner 공유 스킴의 실행 구성을 Debug로 복원하고 Debug의 지원 SDK를 명시한다. CI는 Release 빌드 후 스킴을 복원하고 프로젝트 수준에서 시뮬레이터 대상을 검증한다. 새 변경의 CI와 실제 기기 QA는 미확정이다. 기존 게임 규칙, EOS 제외, LAN/Nearby, 3개 언어, 광고 정책은 변경하지 않는다.
