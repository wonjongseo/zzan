import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../core/l10n.dart';
import '../domain/game.dart';

String ruleCardText(GameDef game,List<String> steps,{String? variant,bool digital=false}){
  final labels=[tx('준비','準備','Setup'),tx('진행','遊び方','Play'),tx('결과','結果','Result')];
  return ['ZZAN · ${game.name}',digital?tx('앱 버전','スマホ版','Phone variant'):tx('대면 게임','対面ゲーム','Face-to-face game'),
    for(var i=0;i<steps.length;i++) '${labels[i]}: ${steps[i]}',
    if(variant!=null) '${tx('변형 규칙','アレンジ','House rule')}: $variant',
    tx('음주나 미션은 선택 사항입니다.','飲酒やミッションは任意です。','Drinking and challenges are optional.')].join('\n\n');
}
class RuleShareButton extends StatelessWidget{
  const RuleShareButton({super.key,required this.game,required this.steps,this.variant,this.digital=false});
  final GameDef game;
  final List<String> steps;
  final String? variant;
  final bool digital;
  @override Widget build(BuildContext context)=>IconButton(
    tooltip:tx('규칙 공유','ルールを共有','Share rules'),
    icon:const Icon(Icons.share_outlined),
    onPressed:()async{
      final value=ruleCardText(game,steps,variant:variant,digital:digital);
      final render=context.findRenderObject();
      final rect=render is RenderBox&&render.hasSize?render.localToGlobal(Offset.zero)&render.size:null;
      try{await SharePlus.instance.share(ShareParams(text:value,sharePositionOrigin:rect));}
      catch(_){await Clipboard.setData(ClipboardData(text:value));if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tx('규칙을 복사했어요','ルールをコピーしました','Rules copied'))));}
    },
  );
}
