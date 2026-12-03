import 'dart:async';
import 'package:flutter/material.dart';
import '../core/l10n.dart';
import 'package:get/get.dart';
import '../core/services.dart';
import 'party_tools.dart';
import 'face_demo.dart';
import 'rule_share.dart';
import '../domain/party_discovery.dart';
import '../domain/house_rules.dart';
import '../domain/game.dart';
import '../domain/face_guide.dart';
import '../domain/rhythm.dart';

class FaceGuideScreen extends StatefulWidget {
  const FaceGuideScreen({super.key, required this.game, required this.onDigital});
  final GameDef game;
  final VoidCallback onDigital;
  @override
  State<FaceGuideScreen> createState()=>_FaceGuideScreenState();
}
class _FaceGuideScreenState extends State<FaceGuideScreen> with WidgetsBindingObserver {
  bool voice=false;
  int variant=0;
  bool quick=true;
  void selectVariant(int value){
    setState(()=>variant=value);
    if(Get.isRegistered<AppSettings>())unawaited(Get.find<AppSettings>().saveRuleVariant(widget.game.id,value));
  }
  int bpm=80;
  FeedbackService? get fx=>Get.isRegistered<FeedbackService>()?Get.find<FeedbackService>():null;
  @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);if(Get.isRegistered<AppSettings>()){variant=Get.find<AppSettings>().ruleVariant(widget.game.id).clamp(0,houseRules(widget.game.id).length).toInt();}}
  void stop(){timer.stop();fx?.stopNarration();if(mounted)setState((){});}
  @override void didChangeAppLifecycleState(AppLifecycleState state){if(state!=AppLifecycleState.resumed)stop();}
  Future<void> speak() async {if(!voice||fx==null)return;final ok=await fx!.speakTutorial(faceGuides[widget.game.id]!.frameAt(widget.game.id,frame),tx('ko-KR','ja-JP','en-US'));if(!ok&&mounted&&voice){setState(()=>voice=false);ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tx('기기 음성 팩이 필요해요. 자막은 계속 제공돼요.','端末の音声が必要です。字幕は利用できます。','Device voice pack unavailable. Captions remain available.'))));}}
  int frame=0;
  final timer=RhythmClock();
  bool get playing=>timer.running;
  void toggle(){
    if(playing){stop();return;}
    if(MediaQuery.disableAnimationsOf(context)||(fx?.settings.reduced.value??false)){setState(()=>frame=(frame+1)%faceGuides[widget.game.id]!.frames.length);speak();return;}
    final n=faceGuides[widget.game.id]!.frames.length;
    setState(()=>frame=0);
    timer.start(BeatGrid(bpm),(beat){if(!mounted)return;final next=beat~/2;if(next==frame&&beat!=0)return;setState(()=>frame=next.clamp(0,n-1).toInt());speak();},beats:n*2,onDone:(){if(mounted)setState((){});});
  }
  @override void dispose(){WidgetsBinding.instance.removeObserver(this);timer.stop();fx?.stopNarration();super.dispose();}
  @override Widget build(BuildContext context){
    final guide=faceGuides[widget.game.id]!;
    final variants=houseRules(widget.game.id);
    final labels=[tx('준비','準備','Setup'),tx('진행','進行','Play'),tx('실수·결과','ミス・結果','Mistakes & result')];
    return Scaffold(appBar:AppBar(title:Text(widget.game.name),actions:[RuleShareButton(game:widget.game,steps:guide.steps,variant:variant>0?variants[variant-1].$2:null)]),body:SafeArea(child:ListView(padding:const EdgeInsets.all(18),children:[
      Text(tx('휴대폰 없이 함께','スマホなしで遊ぶ','Play face to face'),style:Theme.of(context).textTheme.headlineSmall),
      Text(tx('규칙을 확인한 후 휴대폰을 내려놓고 즐기세요.','ルールを確認したらスマホを置いて遊ぼう。','Learn the rules, then put the phone down.' )),
      const SizedBox(height:12),
      Wrap(spacing:8,children:[Chip(label:Text('${widget.game.minPlayers}–10 ${tx('명','人','players')}')),Chip(label:Text('~${estimatedMinutes(widget.game.id)} ${tx('분','分','min')}')),Chip(label:Text(difficultyLabel(difficultyOf(widget.game.id))))]),
      SegmentedButton<bool>(segments:[ButtonSegment(value:true,label:Text(tx('빠른 규칙','簡単ルール','Quick rules'))),ButtonSegment(value:false,label:Text(tx('동작 시범','動作の見本','Demo')))],selected:{quick},onSelectionChanged:(values){stop();setState(()=>quick=values.first);}),
      if(quick) ...[for(var i=0;i<guide.steps.length;i++) Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(labels[i],style:TextStyle(fontWeight:FontWeight.bold,color:Theme.of(context).colorScheme.primary)),const SizedBox(height:5),Text(guide.steps[i],style:const TextStyle(fontSize:17,height:1.5))])))],
      if(!quick) Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(children:[
        Semantics(label:guide.frameAt(widget.game.id,frame),child:FaceDemo(id:widget.game.id,frame:frame,reduced:fx?.settings.reduced.value??false)),
        const SizedBox(height:18),
        ConstrainedBox(constraints:const BoxConstraints(minHeight:70),child:Center(child:AnimatedSwitcher(duration:const Duration(milliseconds:250),child:Text(guide.frameAt(widget.game.id,frame),key:ValueKey(frame),textAlign:TextAlign.center,style:const TextStyle(fontSize:22,fontWeight:FontWeight.bold))))),
        Row(mainAxisAlignment:MainAxisAlignment.center,children:[
          IconButton(tooltip:tx('이전','前へ','Previous'),onPressed:frame==0?null:(){stop();setState(()=>frame--);speak();},icon:const Icon(Icons.skip_previous)),
          FilledButton.icon(onPressed:toggle,icon:Icon(playing?Icons.pause:Icons.play_arrow),label:Text(playing?tx('정지','停止','Pause'):(MediaQuery.disableAnimationsOf(context)||(fx?.settings.reduced.value??false))?tx('다음 장면','次の場面','Next scene'):tx('시범 재생','見本再生','Play example'))),
          IconButton(tooltip:tx('다음','次へ','Next'),onPressed:frame+1>=guide.frames.length?null:(){stop();setState(()=>frame++);speak();},icon:const Icon(Icons.skip_next)),
        ]),
        Text('${frame+1} / ${guide.frames.length}'),
        Wrap(alignment:WrapAlignment.center,spacing:8,children:[
          FilterChip(label:Text(tx('음성','音声','Voice')),selected:voice,onSelected:(v){setState(()=>voice=v);if(v){speak();}else{fx?.stopNarration();}}),
          DropdownButton<int>(value:bpm,onChanged:(v){stop();setState(()=>bpm=v??80);},items:[for(final n in [60,80,100,120])DropdownMenuItem(value:n,child:Text('$n BPM'))]),
        ]),
      ]))),
      if(!quick) for(var i=0;i<guide.steps.length;i++) Card(child:Padding(padding:const EdgeInsets.all(15),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(labels[i],style:TextStyle(fontWeight:FontWeight.bold,color:Theme.of(context).colorScheme.primary)),const SizedBox(height:5),Text(guide.steps[i],style:const TextStyle(fontSize:17,height:1.5))]))),
      if(variants.isNotEmpty)...[
        Text(tx('실제 모임용 변형 규칙','対面用アレンジ','House-rule variants'),style:Theme.of(context).textTheme.titleLarge),
        Wrap(spacing:8,children:[ChoiceChip(label:Text(tx('기본','基本','Standard')),selected:variant==0,onSelected:(_)=>selectVariant(0)),for(var i=0;i<variants.length;i++) ChoiceChip(label:Text(variants[i].$1),selected:variant==i+1,onSelected:(_)=>selectVariant(i+1))]),
        if(variant>0) Text(variants[variant-1].$2),
        Text(tx('시범 영상은 기본 규칙 예시예요. 변형은 실제 대면 진행에 적용하세요.','見本は基本ルールです。アレンジは対面で適用。','The demonstration shows standard rules; use variants during face-to-face play.')),
      ],
      Text(tx('모임마다 규칙이 다를 수 있어요. 시작 전에 합의하고 음주나 미션은 강제하지 마세요.','グループごとにルールが異なります。事前に確認し、飲酒やミッションは強制しないでください。','House rules vary. Agree before starting; drinking and challenges are optional.')),
      const SizedBox(height:12),
      FilledButton.icon(onPressed:(){stop();if(Get.isRegistered<AppSettings>())Get.find<AppSettings>().played(widget.game.id);Navigator.pop(context);},icon:const Icon(Icons.groups),label:Text(tx('규칙 확인 완료 · 대면으로 시작','ルール確認・対面で開始','Ready · play face to face'))),
      OutlinedButton.icon(onPressed:(){stop();Navigator.push(context,MaterialPageRoute(builder:(_)=>const PartyToolsScreen()));},icon:const Icon(Icons.timer),label:Text(tx('박자·타이머 열기','リズム・タイマー','Open rhythm & timer'))),
      const SizedBox(height:16),
      OutlinedButton.icon(onPressed:(){stop();widget.onDigital();},icon:const Icon(Icons.smartphone),label:Text(tx('앱으로 플레이 (변형 규칙)','スマホ版で遊ぶ（アレンジ）','Play phone variant'))),
    ])));
  }
}
