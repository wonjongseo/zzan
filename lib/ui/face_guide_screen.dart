import 'dart:async';
import 'package:flutter/material.dart';
import '../core/l10n.dart';
import 'package:get/get.dart';
import '../core/services.dart';
import 'party_tools.dart';
import 'face_demo.dart';
import '../domain/game.dart';
import '../domain/face_guide.dart';

class FaceGuideScreen extends StatefulWidget {
  const FaceGuideScreen({super.key, required this.game, required this.onDigital});
  final GameDef game;
  final VoidCallback onDigital;
  @override
  State<FaceGuideScreen> createState()=>_FaceGuideScreenState();
}
class _FaceGuideScreenState extends State<FaceGuideScreen> with WidgetsBindingObserver {
  bool voice=false;
  int bpm=80;
  FeedbackService? get fx=>Get.isRegistered<FeedbackService>()?Get.find<FeedbackService>():null;
  @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);}
  void stop(){timer?.cancel();fx?.stopNarration();if(mounted)setState((){});}
  @override void didChangeAppLifecycleState(AppLifecycleState state){if(state!=AppLifecycleState.resumed)stop();}
  void speak(){if(voice)fx?.speakTutorial(faceGuides[widget.game.id]!.frameAt(widget.game.id,frame),tx('ko-KR','ja-JP','en-US'));}
  int frame=0;
  Timer? timer;
  bool get playing=>timer?.isActive??false;
  void toggle(){
    if(playing){stop();return;}
    setState((){frame=0;speak();timer=Timer.periodic(Duration(milliseconds:(120000/bpm).round()),(_){
      if(!mounted)return;
      final n=faceGuides[widget.game.id]!.frames.length;
      if(frame+1>=n){timer?.cancel();setState((){});}else{setState(()=>frame++);speak();}
    });});
  }
  @override void dispose(){WidgetsBinding.instance.removeObserver(this);timer?.cancel();fx?.stopNarration();super.dispose();}
  @override Widget build(BuildContext context){
    final guide=faceGuides[widget.game.id]!;
    final labels=[tx('준비','準備','Setup'),tx('진행','進行','Play'),tx('실수·결과','ミス・結果','Mistakes & result')];
    return Scaffold(appBar:AppBar(title:Text(widget.game.name)),body:SafeArea(child:ListView(padding:const EdgeInsets.all(18),children:[
      Text(tx('휴대폰 없이 함께','スマホなしで遊ぶ','Play face to face'),style:Theme.of(context).textTheme.headlineSmall),
      Text(tx('규칙을 확인한 후 휴대폰을 내려놓고 즐기세요.','ルールを確認したらスマホを置いて遊ぼう。','Learn the rules, then put the phone down.' )),
      const SizedBox(height:12),
      Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[
        FaceDemo(id:widget.game.id,frame:frame),
        const SizedBox(height:18),
        SizedBox(height:90,child:Center(child:AnimatedSwitcher(duration:const Duration(milliseconds:250),child:Text(guide.frameAt(widget.game.id,frame),key:ValueKey(frame),textAlign:TextAlign.center,style:const TextStyle(fontSize:26,fontWeight:FontWeight.bold))))),
        Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          IconButton(tooltip:tx('이전','前へ','Previous'),onPressed:frame==0?null:(){timer?.cancel();setState(()=>frame--);},icon:const Icon(Icons.skip_previous)),
          FilledButton.icon(onPressed:toggle,icon:Icon(playing?Icons.pause:Icons.play_arrow),label:Text(playing?tx('정지','停止','Pause'):tx('시범 재생','見本再生','Play example'))),
          IconButton(tooltip:tx('다음','次へ','Next'),onPressed:frame+1>=guide.frames.length?null:(){timer?.cancel();setState(()=>frame++);},icon:const Icon(Icons.skip_next)),
        ]),
        Text('${frame+1} / ${guide.frames.length}'),
        Wrap(alignment:WrapAlignment.center,spacing:8,children:[
          FilterChip(label:Text(tx('음성','音声','Voice')),selected:voice,onSelected:(v){setState(()=>voice=v);if(v){speak();}else{fx?.stopNarration();}}),
          DropdownButton<int>(value:bpm,onChanged:(v){stop();setState(()=>bpm=v??80);},items:[for(final n in [60,80,100,120])DropdownMenuItem(value:n,child:Text('$n BPM'))]),
        ]),
      ]))),
      for(var i=0;i<guide.steps.length;i++) Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(labels[i],style:TextStyle(fontWeight:FontWeight.bold,color:Theme.of(context).colorScheme.primary)),const SizedBox(height:5),Text(guide.steps[i],style:const TextStyle(fontSize:17,height:1.5))]))),
      Text(tx('모임마다 규칙이 다를 수 있어요. 시작 전에 합의하고 음주나 미션은 강제하지 마세요.','グループごとにルールが異なります。事前に確認し、飲酒やミッションは強制しないでください。','House rules vary. Agree before starting; drinking and challenges are optional.')),
      const SizedBox(height:12),
      FilledButton.icon(onPressed:(){stop();if(Get.isRegistered<AppSettings>())Get.find<AppSettings>().played(widget.game.id);Navigator.pop(context);},icon:const Icon(Icons.groups),label:Text(tx('규칙 확인 완료 · 대면으로 시작','ルール確認・対面で開始','Ready · play face to face'))),
      OutlinedButton.icon(onPressed:(){stop();Navigator.push(context,MaterialPageRoute(builder:(_)=>const PartyToolsScreen()));},icon:const Icon(Icons.timer),label:Text(tx('박자·타이머 열기','リズム・タイマー','Open rhythm & timer'))),
      const SizedBox(height:16),
      OutlinedButton.icon(onPressed:(){timer?.cancel();setState((){});widget.onDigital();},icon:const Icon(Icons.smartphone),label:Text(tx('앱으로 플레이 (변형 규칙)','スマホ版で遊ぶ（アレンジ）','Play phone variant'))),
    ])));
  }
}
