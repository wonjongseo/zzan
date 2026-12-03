import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/ad_purchase.dart';
import '../core/l10n.dart';

class AdPurchaseScreen extends StatelessWidget{
  const AdPurchaseScreen({super.key});
  @override Widget build(BuildContext context){
    final service=Get.find<AdPurchaseService>();
    return Scaffold(appBar:AppBar(title:Text(tx('광고 제거','広告を削除','Remove ads'))),body:SafeArea(child:Obx((){
      final item=service.product.value,owned=service.ads.removed.value,busy=service.busy.value;
      final message=switch(service.status.value){
        'owned'=>tx('구매 확인 완료','購入確認済み','Purchase verified'),
        'pending'=>tx('결제 확인 중입니다','購入確認中','Purchase pending'),
        'cancelled'=>tx('구매가 취소됐어요','購入をキャンセルしました','Purchase cancelled'),
        'verificationFailed'=>tx('구매를 확인할 수 없어요. 다시 복원하거나 문의해 주세요.','購入を確認できません。復元またはお問い合わせください。','Could not verify purchase. Restore or contact support.'),
        'restoreRequested'=>tx('복원 요청을 완료했어요. 확인된 구매만 적용됩니다.','復元を要求しました。確認済みの購入のみ適用されます。','Restore requested. Only verified purchases are applied.'),
        'unavailable'=>tx('현재 스토어 상품을 사용할 수 없어요','現在商品を利用できません','Store product unavailable'),
        'error'=>tx('스토어에 연결할 수 없어요. 다시 시도해 주세요.','ストアに接続できません。再試行してください。','Store request failed. Try again.'),
        _=>'',
      };
      return ListView(padding:const EdgeInsets.all(20),children:[
        Text(tx('한 번 구매로 배너·전면 광고를 제거합니다. 게임은 구매하지 않아도 모두 이용할 수 있습니다.','一度の購入でバナー・全画面広告を削除します。購入なしでも全ゲームを利用できます。','Remove banner and interstitial ads with a one-time purchase. All games remain available without purchase.'),style:Theme.of(context).textTheme.titleLarge),
        const SizedBox(height:18),
        if(owned)Text(tx('광고 제거 적용 중','広告削除済み','Ads removed'))else if(item!=null)FilledButton(onPressed:busy?null:service.buy,child:Text(tx('구매','購入','Buy')+' · '+item.price)),
        if(busy)const LinearProgressIndicator(),
        if(message.isNotEmpty)Padding(padding:const EdgeInsets.all(12),child:Text(message)),
        OutlinedButton(onPressed:busy?null:service.restore,child:Text(tx('구매 복원','購入を復元','Restore purchases'))),
        TextButton(onPressed:busy?null:service.refresh,child:Text(tx('상품 다시 불러오기','商品を再読み込み','Reload product'))),
        Text(tx('스토어 계정에 연결됩니다. 다른 플랫폼에는 자동 이전되지 않습니다.','ストアアカウントに紐づきます。別のプラットフォームへは自動移行されません。','Linked to your store account. Purchases do not automatically transfer between platforms.')),
      ]);
    })));
  }
}
