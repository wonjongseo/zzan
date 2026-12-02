import 'dart:async';
import 'package:flutter/material.dart';
import '../core/l10n.dart';
import '../domain/game.dart';
import '../domain/face_guide.dart';

class FaceGuideScreen extends StatefulWidget {
  const FaceGuideScreen({super.key, required this.game, required this.onDigital});
  final GameDef game;
  final VoidCallback onDigital;
  @override
  State<FaceGuideScreen> createState()=>_FaceGuideScreenState();
}
class _FaceGuideScreenState extends State<FaceGuideScreen> {
  int frame=0;
  Timer? timer;
  bool get playing=>timer?.isActive??false;
  void toggle(){
    if(playing){timer?.cancel();setState((){});return;}
    setState((){frame=0;timer=Timer.periodic(const Duration(milliseconds:1500),(_){
      if(!mounted)return;
      final n=faceGuides[widget.game.id]!.frames.length;
      if(frame+1>=n){timer?.cancel();setState((){});}else{setState(()=>frame++);}
    });});
  }
  @override void dispose(){timer?.cancel();super.dispose();}
  @override Widget build(BuildContext context){
    final guide=faceGuides[widget.game.id]!;
    final labels=[tx('준비','準備','Setup'),tx('진행','進行','Play'),tx('실수·결과','ミス・結果','Mistakes & result')];
    return Scaffold(appBar:AppBar(title:Text(widget.game.name)),body:SafeArea(child:ListView(padding:const EdgeInsets.all(18),children:[
      Text(tx('휴대폰 없이 함께','スマホなしで遊ぶ','Play face to face'),style:Theme.of(context).textTheme.headlineSmall),
      Text(tx('규칙을 확인한 후 휴대폰을 내려놓고 즐기세요.','ルールを確認したらスマホを置いて遊ぼう。','Learn the rules, then put the phone down.' )),
      const SizedBox(height:12),
      Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[
        Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:List.generate(widget.game.id==10?5:4,(i)=>Flexible(child:AnimatedScale(scale:frame%(widget.game.id==10?5:4)==i?1.15:1,duration:const Duration(milliseconds:250),child:Column(children:[Icon(Icons.person_rounded,size:40,color:frame%(widget.game.id==10?5:4)==i?Theme.of(context).colorScheme.primary:Colors.white54),Text(String.fromCharCode(65+i))]))))),
        const SizedBox(height:18),
        SizedBox(height:90,child:Center(child:AnimatedSwitcher(duration:const Duration(milliseconds:250),child:Text(guide.frames[frame],key:ValueKey(frame),textAlign:TextAlign.center,style:const TextStyle(fontSize:26,fontWeight:FontWeight.bold))))),
        Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          IconButton(tooltip:tx('이전','前へ','Previous'),onPressed:frame==0?null:(){timer?.cancel();setState(()=>frame--);},icon:const Icon(Icons.skip_previous)),
          FilledButton.icon(onPressed:toggle,icon:Icon(playing?Icons.pause:Icons.play_arrow),label:Text(playing?tx('정지','停止','Pause'):tx('시범 재생','見本再生','Play example'))),
          IconButton(tooltip:tx('다음','次へ','Next'),onPressed:frame+1>=guide.frames.length?null:(){timer?.cancel();setState(()=>frame++);},icon:const Icon(Icons.skip_next)),
        ]),
        Text('${frame+1} / ${guide.frames.length}'),
      ]))),
      for(var i=0;i<guide.steps.length;i++) Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(labels[i],style:TextStyle(fontWeight:FontWeight.bold,color:Theme.of(context).colorScheme.primary)),const SizedBox(height:5),Text(guide.steps[i],style:const TextStyle(fontSize:17,height:1.5))]))),
      Text(tx('모임마다 규칙이 다를 수 있어요. 시작 전에 합의하고 음주나 미션은 강제하지 마세요.','グループごとにルールが異なります。事前に確認し、飲酒やミッションは強制しないでください。','House rules vary. Agree before starting; drinking and challenges are optional.')),
      const SizedBox(height:16),
      OutlinedButton.icon(onPressed:(){timer?.cancel();setState((){});widget.onDigital();},icon:const Icon(Icons.smartphone),label:Text(tx('앱으로 플레이 (변형 규칙)','スマホ版で遊ぶ（アレンジ）','Play phone variant'))),
    ])));
  }
}
