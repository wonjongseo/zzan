# 광고 제거 (옵션)
- iOS/Android 공통 상품 ID: `zzan_remove_ads`, 비소모성 1회 구매. 가격은 스토어의 현지화 가격을 표시하며 하드코딩하지 않습니다. 게임을 구매로 잠그지 않습니다.
- App Store Connect에서 Non-consumable 상품을 생성하고 계약/세금/은행/심사 설정을 확인합니다. Google Play Console에서 One-time product를 생성하고 활성화합니다. Android의 Base64 RSA 공개 라이선스 키를 확인합니다. 공개 키는 서버 비밀 키가 아닙니다.
- iOS 빌드: `flutter build ipa --dart-define=ZZAN_IAP_ENABLED=true`
- Android 빌드: `flutter build appbundle --dart-define=ZZAN_IAP_ENABLED=true --dart-define=ZZAN_GOOGLE_PLAY_PUBLIC_KEY=YOUR_PUBLIC_KEY`
- 플래그가 없으면 구매 메뉴를 숨깁니다. 실제 구매를 만들지 않은 상태의 일반 출시 빌드에서는 구매 기능을 활성화하지 않습니다.
- StoreKit2 현재 권한 검증 및 Google Play 서명/패키지/상품/결제 상태 검증 후 광고 제거 및 거래 완료. 사용자 데이터 삭제는 구매 권한 캐시를 지우지 않습니다. 스토어 연결 실패 시 마지막 검증된 권한을 유지합니다. 서버 없는 검증은 앱 변조·오프라인 환불 탐지·다중 플랫폼 동기화에 한계가 있습니다. 사용자에게 결제 테스트를 요청하기 전 샌드박스에서 신규/복원/대기/취소/환불/오프라인 및 재설치 테스트가 필요합니다.
