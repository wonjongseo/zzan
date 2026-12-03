import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/l10n.dart';
import '../core/services.dart';

class PartyToolsScreen extends StatefulWidget {
  const PartyToolsScreen({super.key});
  @override State<PartyToolsScreen> createState()=>_PartyToolsScreenState();
}
class _PartyToolsScreenState extends State<PartyToolsScreen> with WidgetsBindingObserver {
  int bpm=90, beat=0, seconds=30, remaining=30;
  Timer? rhythm,countdown;
  FeedbackService get fx=>Get.find<FeedbackService>();
  bool get running=>rhythm?.isActive??false;
  @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);}
  void stop(){rhythm?.cancel();countdown?.cancel();fx.stopNarration();if(mounted)setState((){});}
  void toggle(){
    if(running){rhythm?.cancel();setState((){});return;}
    beat=0;
    fx.emit(FeedbackKind.tick,cue:'clap');
    rhythm=Timer.periodic(Duration(milliseconds:(60000/bpm).round()),(_){
      if(!mounted)return;
      setState(()=>beat=(beat+1)%4);
      fx.emit(FeedbackKind.tick,cue:beat==0?'clap':'tick',gain:beat==0?1:.55);
    });
    setState((){});
  }
  void startCountdown(){
    countdown?.cancel();
    setState(()=>remaining=seconds);
    final duration=seconds;
    countdown=Timer.periodic(const Duration(seconds:1),(t){
      if(!mounted){t.cancel();return;}
      setState(()=>remaining=(duration-t.tick).clamp(0,duration).toInt());
      if(remaining<=0){t.cancel();fx.emit(FeedbackKind.finish);}
    });
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state){if(state!=AppLifecycleState.resumed)stop();}
  @override void dispose(){WidgetsBinding.instance.removeObserver(this);rhythm?.cancel();countdown?.cancel();fx.stopNarration();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(tx('박자·타이머','リズム・タイマー','Rhythm & timer'))),body:SafeArea(child:ListView(padding:const EdgeInsets.all(20),children:[
    Text(tx('4박자 연습','4拍の練習','Four-beat practice'),style:Theme.of(context).textTheme.headlineSmall),
    Text('$bpm BPM'),
    Slider(min:50,max:160,divisions:22,value:bpm.toDouble(),onChanged:(v){rhythm?.cancel();setState(()=>bpm=v.round());}),
    Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[for(var i=0;i<4;i++) CircleAvatar(radius:25,backgroundColor:running&&i==beat?Theme.of(context).colorScheme.primary:Colors.white24,foregroundColor:running&&i==beat?Colors.black:Colors.white,child:Text('${i+1}'))]),
    const SizedBox(height:12),
    FilledButton.icon(onPressed:toggle,icon:Icon(running?Icons.stop:Icons.play_arrow),label:Text(running?tx('정지','停止','Stop'):tx('박자 시작','開始','Start beat'))),
    const SizedBox(height:24),
    Text(tx('게임 타이머','ゲームタイマー','Round timer'),style:Theme.of(context).textTheme.headlineSmall),
    Wrap(spacing:8,children:[for(final n in [5,10,15,30,60,90]) ChoiceChip(label:Text('${n}s'),selected:seconds==n,onSelected:(_){countdown?.cancel();setState(()=>remaining=seconds=n);})]),
    Center(child:Text('$remaining',style:const TextStyle(fontSize:64,fontWeight:FontWeight.bold))),
    FilledButton(onPressed:startCountdown,child:Text(tx('타이머 시작','タイマー開始','Start timer'))),
    OutlinedButton(onPressed:(){countdown?.cancel();setState(()=>remaining=seconds);},child:Text(tx('초기화','リセット','Reset'))),
    Text(tx('구호 연습','掛け声の練習','Practice chants'),style:Theme.of(context).textTheme.titleLarge),
    for(final phrase in [tx('아파트 아파트','アパトゥ アパトゥ','Apateu apateu'),tx('바니바니 당근당근','バニバニ タングン タングン','Bani bani danggeun danggeun'),tx('아싸 홍삼 에브리바디 홍삼','アッサ ホンサム エブリバディ ホンサム','Assa hongsam everybody hongsam'),tx('아이엠그라운드 자기소개하기','アイアムグラウンド 自己紹介','I am ground introduce yourself')]) ListTile(title:Text(phrase),trailing:const Icon(Icons.volume_up),onTap:()async{final ok=await fx.speakTutorial(phrase,tx('ko-KR','ja-JP','en-US'));if(!ok&&mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tx('음성 팩을 확인하세요','音声パックを確認','Check installed voice pack'))));}),
    Text(tx('효과음·진동은 앱 설정을 따릅니다.','音・振動はアプリ設定に従います。','Sound and vibration follow app settings.')),
  ])));
}

class CustomContentScreen extends StatefulWidget{
  const CustomContentScreen({super.key});
  @override State<CustomContentScreen> createState()=>_CustomContentScreenState();
}
class _CustomContentScreenState extends State<CustomContentScreen>{
  final settings=Get.find<AppSettings>();
  late final List<TextEditingController> fields;
  @override void initState(){super.initState();fields=[for(final v in [settings.customQuestions,settings.customWords,settings.customMissions])TextEditingController(text:v.join('\n'))];}
  @override void dispose(){for(final c in fields)c.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:Text(tx('내 콘텐츠','マイコンテンツ','My content'))),body:SafeArea(child:ListView(padding:const EdgeInsets.all(18),children:[
    Text(tx('한 줄에 하나씩 입력하세요. 최대 100개씩 기기에만 저장되며, 기본 카드와 함께 사용돼요.','1行に1件、各100件まで端末だけに保存。既存カードと一緒に使います。','One item per line, up to 100 each; stored only on device and mixed with built-in cards.')),
    for(var i=0;i<3;i++) Padding(padding:const EdgeInsets.only(top:14),child:TextField(controller:fields[i],minLines:4,maxLines:8,maxLength:8000,decoration:InputDecoration(labelText:[tx('질문','質問','Questions'),tx('제시어','お題','Words'),tx('미션','ミッション','Missions')][i]))),
    FilledButton(onPressed:(){final values=[settings.customQuestions,settings.customWords,settings.customMissions];final keys=['customQuestions','customWords','customMissions'];for(var i=0;i<3;i++)settings.saveContent(keys[i],values[i],fields[i].text.split('\n').where((s)=>s.trim().length<=120).toList());Navigator.pop(context);},child:Text(tx('저장','保存','Save'))),
    Text(tx('각 항목은 120자 이내로 작성하세요. 원치 않는 미션은 언제든 건너뛸 수 있어요.','各項目120文字以内。嫌なミッションはパスできます。','Keep each item within 120 characters. Unwanted missions can always be skipped.')),
  ])));
}
