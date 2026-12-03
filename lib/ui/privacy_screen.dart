import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/l10n.dart';
import '../core/services.dart';
import '../core/support_email.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  @override Widget build(BuildContext context){
    final settings=Get.find<AppSettings>();
    return Scaffold(appBar:AppBar(title:Text(tx('개인정보 안내','プライバシー','Privacy'))),body:SafeArea(child:ListView(padding:const EdgeInsets.all(20),children:[
      Text(tx('기기 내 저장','端末内の保存','On-device storage'),style:Theme.of(context).textTheme.titleLarge),
      Text(tx('ZZAN은 가입 없이 동작합니다. 이름, 참가자 그룹, 즐겨찾기, 게임 기록, 설정, 사용자 카드와 세션 복구 데이터는 기기에 저장됩니다.','ZZANは登録不要です。名前、参加者グループ、お気に入り、記録、設定、カード、復元データは端末に保存。','ZZAN requires no account. Names, player groups, favorites, history, settings, custom cards and session checkpoints are stored on your device.')),
      const SizedBox(height:16),
      Text(tx('네트워크 및 광고','通信と広告','Network and ads'),style:Theme.of(context).textTheme.titleLarge),
      Text(tx('선택한 멀티플레이에서 참가자 이름과 게임 상태가 다른 참가자에게 전송됩니다. Google 광고 SDK는 광고 제공 및 동의 처리를 위해 네트워크를 사용합니다. 광고 개인정보 설정은 앱 설정에서 변경할 수 있습니다.','マルチプレイでは名前とゲーム状態を参加者に送信します。Google広告SDKは広告と同意処理のため通信します。広告の設定はアプリ内で変更可能です。','Multiplayer sends player names and game state to other participants. Google ads SDK communicates for ads and consent. Use Ad privacy options in Settings.')),
      const SizedBox(height:16),
      Text(tx('QR 카메라','QRカメラ','QR camera'),style:Theme.of(context).textTheme.titleLarge),
      Text(tx('초대 QR 스캔을 선택할 때만 카메라를 사용하며 이미지는 저장하거나 전송하지 않습니다.','招待QRの読み取り時のみカメラを使用し、画像を保存・送信しません。','The camera is used only when scanning an invite. Images are not saved or transmitted.')),
      const SizedBox(height:16),
      Text(tx('문의','お問い合わせ','Support'),style:Theme.of(context).textTheme.titleLarge),
      Text(tx('문의 내용은 사용자가 메일 앱에서 직접 보낼 때만 전송됩니다.','お問い合わせはメールアプリで送信した場合のみ届きます。','Support messages are sent only when you send them in your mail app.')),
      const SelectableText(supportEmail),
      const SizedBox(height:24),
      OutlinedButton.icon(icon:const Icon(Icons.delete_outline),label:Text(tx('저장된 파티 데이터 삭제','保存したパーティーデータを削除','Delete saved party data')),onPressed:()async{
        final yes=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:Text(tx('저장 데이터를 삭제할까요?','保存データを削除しますか？','Delete saved data?')),content:Text(tx('이름, 참가자 그룹, 기록, 즐겨찾기, 최근 게임, 사용자 카드, 변형 규칙과 저장된 세션이 삭제됩니다. 광고 동의와 일반 설정은 유지됩니다.','名前、参加者グループ、記録、お気に入り、最近のゲーム、カード、アレンジ、セッションを削除。広告同意と設定は維持。','Deletes names, player groups, history, favorites, recent games, custom cards, house rules and saved sessions. Ad consent and general settings remain.')),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(tx('취소','キャンセル','Cancel'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(tx('삭제','削除','Delete')))]));
        if(yes==true){await settings.clearPartyData();if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tx('삭제 완료','削除完了','Deleted'))));}
      }),
    ])));
  }
}
