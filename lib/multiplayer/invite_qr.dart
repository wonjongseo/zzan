import 'dart:async';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../core/l10n.dart';
import 'party_link.dart';

class InviteScanScreen extends StatefulWidget{
  const InviteScanScreen({super.key});
  @override State<InviteScanScreen> createState()=>_InviteScanScreenState();
}
class _InviteScanScreenState extends State<InviteScanScreen>{
  final controller=MobileScannerController(formats:[BarcodeFormat.qrCode],detectionSpeed:DetectionSpeed.noDuplicates);
  bool accepted=false,invalid=false;
  void detected(BarcodeCapture capture){
    if(accepted||!mounted)return;
    for(final barcode in capture.barcodes){
      final value=barcode.rawValue;
      if(value!=null&&LanInvite.accepts(value)){
        accepted=true;
        unawaited(controller.stop());
        Navigator.pop(context,value.trim());
        return;
      }
    }
    if(!invalid)setState(()=>invalid=true);
  }
  @override void dispose(){unawaited(controller.dispose());super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Text(tx('초대 QR 읽기','招待QRを読む','Scan private invite'))),
    body:SafeArea(child:Column(children:[
      Expanded(child:MobileScanner(controller:controller,onDetect:detected,errorBuilder:(_,error)=>Center(child:Padding(padding:const EdgeInsets.all(20),child:Text(tx('카메라를 사용할 수 없어요. 권한을 확인하거나 초대 코드를 복사해 참가하세요.','カメラを使用できません。権限を確認するか招待コードをコピーしてください。','Camera unavailable. Check permission or join using a copied invite.'),textAlign:TextAlign.center))))),
      Padding(padding:const EdgeInsets.all(16),child:Text(invalid?tx('ZZAN의 유효한 비공개 초대 QR만 읽을 수 있어요.','有効なZZAN招待QRのみ読み取れます。','Only valid private ZZAN invitations are accepted.'):tx('친구 화면의 QR을 비추세요. 같은 Wi-Fi에 연결해야 해요.','友達の画面のQRを読み取ってください。同じWi-Fiに接続してください。','Scan your friend’s QR. Connect to the same Wi-Fi.'),textAlign:TextAlign.center)),
      TextButton(onPressed:()=>Navigator.pop(context),child:Text(tx('취소 · 직접 입력','キャンセル・直接入力','Cancel · enter code manually'))),
    ])),
  );
}
