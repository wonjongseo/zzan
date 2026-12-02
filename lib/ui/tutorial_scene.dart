import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/l10n.dart';
import '../domain/tutorial_script.dart';
import 'party_art.dart';

/// A purpose-built, offline animated storyboard for every game's digital rules.
/// All numbers, roles, players and outcomes are illustrative.
class TutorialScene extends CustomPainter {
  TutorialScene(this.id, this.timeline) : locale = Get.locale?.languageCode;
  final String? locale;
  final int id;
  final TutorialTimeline timeline;
  late Canvas canvas;
  final white = const Color(0xffF4F5FC);
  final muted = const Color(0xffB9BBD5);
  final green = const Color(0xff8FFFB0);
  final red = const Color(0xffff768d);
  final blue = const Color(0xff7CA7FF);
  Color get accent => gameAccent(id);
  int get stage => timeline.chapter;
  double get t => timeline.progress;
  int get beat => (t * 4).floor().clamp(0, 3).toInt();
  bool get result => stage == 2;
  Paint ink(Color c, {double width = 0}) => Paint()
    ..color = c
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..style = width > 0 ? PaintingStyle.stroke : PaintingStyle.fill;
  void line(Offset a, Offset b, Color c, [double w = 2]) =>
      canvas.drawLine(a, b, ink(c, width: w));
  void dot(double x, double y, double r, Color c, {bool outline = false}) =>
      canvas.drawCircle(Offset(x, y), r, ink(c, width: outline ? 2 : 0));
  void box(double x, double y, double w, double h, Color c, {double radius = 11}) =>
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(radius)), ink(c));
  void word(String value, double x, double y, {double size = 20, Color? color, double width = 300}) {
    final p = TextPainter(
      text: TextSpan(text: value, style: TextStyle(color: color ?? white, fontSize: size, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: width);
    p.paint(canvas, Offset(x - p.width / 2, y - p.height / 2));
    p.dispose();
  }
  void tile(String s, double x, double y, {double w = 76, double h = 47, Color? color, bool active = false}) {
    final c = color ?? accent;
    box(x-w/2, y-h/2, w, h, c.withValues(alpha: active ? .92 : .16));
    word(s, x, y, size: 17, color: active ? const Color(0xff111425) : c, width: w-7);
  }
  void arrow(Offset a, Offset b, [Color? color]) {
    final c = color ?? accent;
    line(a, b, c, 3);
    final d = math.atan2(b.dy-a.dy, b.dx-a.dx);
    line(b, b-Offset(math.cos(d-.55)*10, math.sin(d-.55)*10), c, 3);
    line(b, b-Offset(math.cos(d+.55)*10, math.sin(d+.55)*10), c, 3);
  }
  void finger(double x, double y) {
    final pulse = 2 + 6 * (1 - (t * 4 % 1));
    dot(x, y, 11 + pulse, accent.withValues(alpha: .45), outline: true);
    box(x-7, y-3, 14, 31, const Color(0xffffd7aa), radius: 7);
    dot(x, y, 7, const Color(0xffffd7aa));
  }
  void face(double x, double y, String name, {bool selected = false, Color? color}) {
    final c = color ?? accent;
    if (selected) dot(x,y,25,c,outline:true);
    dot(x,y,20,c.withValues(alpha:.9));
    dot(x-7,y-3,2.7,const Color(0xff202139));
    dot(x+7,y-3,2.7,const Color(0xff202139));
    canvas.drawArc(Rect.fromCenter(center:Offset(x,y+1),width:15,height:12),0,math.pi,false,ink(const Color(0xff202139),width:2));
    word(name,x,y+34,size:12,color:muted);
  }
  void players({int active = -1, double y = 72}) {
    for (var i=0;i<3;i++) {
      face(65+i*95.0,y,String.fromCharCode(65+i),selected: i==active,color:[accent,blue,green][i]);
    }
  }
  void options(String a, String b, {int selected = -1, double y = 123}) {
    tile(a,92,y,w:126,active:selected==0);
    tile(b,228,y,w:126,active:selected==1);
    if (stage==1 && selected>=0) finger(selected==0?92:228,y);
  }
  void card(String s,double x,double y,{bool open=false,Color? color}) {
    final c = color??accent;
    box(x-36,y-49,72,98,c.withValues(alpha:open?.85:.18),radius:12);
    word(open?s:'?',x,y,size:open?16:34,color:open?const Color(0xff151829):c,width:66);
  }
  void grid(List<String> labels, {int selected=-1, int columns=3, Set<int> completed=const {}, bool trap=false}) {
    final cell = columns==4?31.0:43.0;
    final gap=6.0;
    final total=columns*(cell+gap)-gap;
    for(var i=0;i<labels.length;i++) {
      final x=160-total/2+(i%columns)*(cell+gap)+cell/2;
      final y=19+(i~/columns)*(cell+gap)+cell/2;
      final active=i==selected;
      tile(completed.contains(i)?'✓':labels[i],x,y,w:cell,h:cell,color:trap&&active?red:completed.contains(i)?green:accent,active:active||completed.contains(i));
      if(active && stage==1) finger(x,y);
    }
  }
  void drawBall(double x,double y,{double radius=13}) {
    dot(x,y,radius,accent);
    dot(x-radius*.3,y-radius*.35,radius*.23,white.withValues(alpha:.85));
  }
  void drawApple(double x,double y) {
    dot(x-11,y,18,red);
    dot(x+11,y,18,red);
    line(Offset(x,y-17),Offset(x+5,y-32),green,5);
    canvas.drawOval(Rect.fromCenter(center:Offset(x+11,y-28),width:19,height:8),ink(green));
  }
  @override
  void paint(Canvas c, Size size) {
    canvas=c;
    canvas.save();
    final scale=math.min(size.width/320,size.height/176);
    canvas.translate((size.width-320*scale)/2,(size.height-176*scale)/2);
    canvas.scale(scale);
    box(0,0,320,176,const Color(0xff14162b),radius:18);
    for(var i=0;i<8;i++) {
      dot(18+i*40.0,10,1.5,accent.withValues(alpha:.28));
    }
    switch(id) {
      case 1:
        word('33',160,48,size:48);
        for(var i=0;i<3;i++) tile('$i',75+i*85.0,121,active:stage>0&&i==2);
        if(stage==1) finger(245,121);
        if(result) word('✓  2',160,78,color:green,size:18);
        break;
      case 2:
        word(stage==0?'27':result?'31':'28 → 29 → 30',160,55,size:stage==1?29:50,color:result?red:white);
        for(var i=1;i<=3;i++) tile('+$i',75+(i-1)*85.0,126,active:stage==1&&i==3);
        if(stage==1) finger(245,126);
        if(result) word('×',160,126,size:43,color:red);
        break;
      case 3:
        players(active:stage==0?-1:beat%2);
        for(var i=0;i<3;i++) tile(result&&i==2?'×':stage>0&&i<=beat?'✓':'TAP',65+i*95.0,135,w:68,color:result&&i==2?red:green,active:stage>0&&i<=beat);
        if(stage==1) finger(65+math.min(beat,1)*95.0,135);
        break;
      case 4:
        for(var i=0;i<(stage==0?2:result?6:3+beat);i++) {
          box(104,140-i*22.0,112,20,[accent,blue,green][i%3],radius:6);
          word(result&&i==3?'★':String.fromCharCode(65+i%3),160,150-i*22.0,size:13,color:const Color(0xff151829));
        }
        if(stage==1) finger(195,150-(2+beat)*22.0);
        break;
      case 5:
        players(active:stage>0?1:-1);
        for(var i=0;i<2;i++) box(148+i*16.0,26-(stage==1?beat%2*5:0),10,30,accent,radius:5);
        for(final x in [65.0,255.0]) {
          line(Offset(x-15,119),Offset(x+(stage==1?beat%2*5:0),97),Colors.orangeAccent,8);
          line(Offset(x-15,119),Offset(x-21,127),green,4);
        }
        if(result) word('✓',160,143,color:green,size:34);
        break;
      case 6:
        players(active:stage>0?1:-1);
        if(stage>0) {
          arrow(const Offset(77,121),const Offset(145,102));
          arrow(const Offset(243,121),const Offset(175,102));
        }
        if(result) word('✓',160,147,color:green,size:29);
        break;
      case 7:
        word('3',160,45,size:37);
        for(var i=0;i<3;i++) dot(100+i*60.0,91,10,i<(stage==0?0:result?3:beat)?green:muted.withValues(alpha:.25));
        tile(result?'3 / 3':'TAP',160,132,w:150,active:stage>0);
        if(stage==1) finger(160,132);
        break;
      case 8:
        face(160,47,'A',selected:stage>0);
        for(var i=0;i<2;i++) tile(stage==0?'?':'A',110+i*100.0,125,active:stage>0&&i<beat);
        if(result) word('✓',160,96,size:22,color:green);
        break;
      case 9:
        word(tx('ㄱㄴ','か','B'),160,49,size:44);
        tile(stage==0?'?':tx('그네','かさ','Banana'),160,119,w:178,active:stage>0);
        if(result) word('✓',270,119,color:green);
        break;
      case 10:
        for(var i=0;i<4;i++) tile(['0','0','7','!'][i],43+i*78.0,49,w:59,active:stage>0&&(result||beat==i));
        players(active:stage==0?-1:beat%3,y:112);
        if(stage==1) arrow(Offset(65+beat%3*95.0,143),const Offset(160,162));
        break;
      case 11:
        final ready=result||stage==1&&t>.45;
        box(28,22,264,132,(ready?green:red).withValues(alpha:.22));
        dot(160,77,34,ready?green:red);
        word(result?'218 ms':ready?'TAP!':'WAIT',160,132,size:24,color:ready?green:red);
        if(stage==1&&ready) finger(160,78);
        break;
      case 12:
        word(stage==0?'5 s':result?'38': '${(t*38).floor()}',160,43,size:38);
        box(75,80,170,68,accent.withValues(alpha:.85),radius:33);
        word('TAP',160,114,size:29,color:const Color(0xff14162b));
        if(stage==1) finger(160,114);
        break;
      case 13:
        final x=160+math.sin(t*math.pi*4)*94,y=82+math.cos(t*math.pi*3)*40;
        dot(x,y,24,red); dot(x,y,15,white); dot(x,y,7,red);
        if(stage==1) finger(x,y);
        if(result) word('12 ✓',160,143,color:green,size:26);
        break;
      case 14:
        word(tx('파랑','青','BLUE'),160,52,size:40,color:red);
        tile(tx('빨강','赤','Red'),91,120,color:red,active:stage>0);
        tile(tx('파랑','青','Blue'),230,120,color:blue);
        if(stage==1) finger(91,120);
        if(result) word('+1 ✓',160,88,color:green);
        break;
      case 15:
        final sequence=[1,4,7,3,8];
        grid(List.filled(9,'•'),selected:sequence[(t*5).floor().clamp(0,4).toInt()],completed:result?sequence.toSet():{});
        break;
      case 16:
        dot(160,76,48,accent,outline:true);
        word(result?'5.08':stage==0?'5 s':'? : ?',160,76,size:29);
        tile(stage==0?'START':'STOP',160,141,w:120,active:stage>0);
        if(stage==1) finger(160,141);
        break;
      case 17:
        box(20,29,280,116,accent.withValues(alpha:.1));
        final x=160+math.sin(t*math.pi*4)*92;
        arrow(const Offset(70,85),const Offset(250,85),muted);
        arrow(const Offset(250,106),const Offset(70,106),muted);
        drawBall(stage==0?160:x,80,radius:24);
        if(stage==1) finger(x,80);
        if(result) word('18 ✓',160,131,color:green);
        break;
      case 18:
        final ns=['6','1','8','3','9','2','4','7','5'];
        final order=[1,5,3,6,8,0,7,2,4];
        final n=result?9:stage==1?(t*9).floor():0;
        grid(ns,selected:stage==1?order[n.clamp(0,8).toInt()]:-1,completed:order.take(n).toSet());
        break;
      case 19:
        final index=(t*6).floor()%9;
        for (var i=0;i<9;i++) {
          final x=111+(i%3)*49.0,y=40+(i~/3)*49.0;
          tile(i==index?'●':'×',x,y,w:43,h:43,color:i==index?green:red,active:i==index);
          if (stage==1&&i==index) finger(x,y);
        }
        dot(22,35,7,green); word('✓',22,53,size:12,color:green);
        if(result) word('+1 / −2',274,120,size:13,color:muted,width:83);
        break;
      case 20:
        box(19,53,282,57,muted.withValues(alpha:.15),radius:27);
        box(132,53,56,57,green.withValues(alpha:.25),radius:18);
        final x=stage==0?250.0:160+90*math.sin(t*6.28)*(1-t);
        drawBall(x,82,radius:19);
        if(stage==1) finger(x,82);
        word(result?'6.8 s':'↔',160,140,color:green);
        break;
      case 21:
        final a=stage==0?0.0:stage==1?13.0*(1-math.pow(1-t,3).toDouble()):13.0;
        for(var i=0;i<3;i++) {
          final start=a+i*2*math.pi/3;
          canvas.drawArc(Rect.fromCircle(center:const Offset(160,91),radius:67),start,2*math.pi/3,true,ink([accent,blue,green][i]));
          word(String.fromCharCode(65+i),160+math.cos(start+math.pi/3)*42,91+math.sin(start+math.pi/3)*42,color:const Color(0xff14162b),size:18);
        }
        dot(160,91,10,white);
        arrow(const Offset(160,4),const Offset(160,29),white);
        if(stage==1) finger(225,91);
        break;
      case 22:
        players(active:stage==0?0:result?2:beat%3);
        final x=65+(result?2:stage==0?0:beat%3)*95.0;
        if(result) {
          for(var i=0;i<12;i++) {
            final a=i*math.pi/6;
            line(Offset(x+math.cos(a)*17,127+math.sin(a)*17),Offset(x+math.cos(a)*32,127+math.sin(a)*32),red,5);
          }
          word('!',x,127,color:red,size:32);
        } else {
          dot(x,128,22,muted);
          line(Offset(x,106),Offset(x+13,96),accent,4);
          dot(x+13,96,4+beat%2*2.0,Colors.orangeAccent);
        }
        break;
      case 23:
        grid(List.filled(16,'?'),columns:4,selected:result?10:stage==1?5:-1,completed:stage>0?{1,5}:{},trap:result);
        if(result) word('×',160,176-10,size:20,color:red);
        break;
      case 24:
        for(var i=0;i<3;i++) {
          final x=70+i*89.0,y=65+i%2*48.0;
          dot(x,y,31,[blue,accent,green][i].withValues(alpha:result&&i!=1?.14:.65),outline:true);
          dot(x,y,16,[blue,accent,green][i].withValues(alpha:result&&i!=1?.14:.7));
          if(stage<2) finger(x,y);
        }
        if(result) word('B ✓',160,150,color:green);
        break;
      case 25:
        for(var i=0;i<3;i++) {
          line(Offset(80+i*80.0,25),Offset(80+i*80.0,149),muted,3);
          word(String.fromCharCode(65+i),80+i*80.0,15,size:12);
        }
        line(const Offset(80,56),const Offset(160,56),muted,3);
        line(const Offset(160,111),const Offset(240,111),muted,3);
        final pts=[const Offset(80,25),const Offset(80,56),const Offset(160,56),const Offset(160,111),const Offset(240,111),const Offset(240,149)];
        if(stage>0) {
          final p=result?5.0:t*5;
          for(var i=0;i<5;i++) if(p>i) line(pts[i],Offset.lerp(pts[i],pts[i+1],(p-i).clamp(0.0,1.0).toDouble())!,accent,6);
        }
        word('★',240,160,color:accent,size:18);
        break;
      case 26:
        word(stage==0?'?':result?'42':'30 ↑',160,52,size:43,color:result?green:white);
        line(const Offset(38,111),const Offset(282,111),muted,5);
        line(Offset(stage==0?38:111,111),const Offset(282,111),accent,5);
        dot(result?139:111,111,10,accent);
        word(stage==0?'1':'31',38,140,size:15); word('100',282,140,size:15);
        if(stage==1) finger(111,111);
        break;
      case 27:
        box(42,15,236,146,const Color(0xff353451),radius:12);
        for(var i=3;i>=1;i--) dot(160,48,i*9.0,i%2==0?red:white,outline:true);
        final y=stage==0?141.0:stage==1?141.0-92*(1-math.pow(1-t,2).toDouble()):49.0;
        if(stage==1) arrow(const Offset(160,137),Offset(160,y));
        drawBall(160,y,radius:13);
        if(stage==0) finger(160,141);
        if(result) word('✓',211,49,color:green,size:31);
        break;
      case 28:
        canvas.save();
        canvas.translate(160,79);
        canvas.rotate(stage==1?t*math.pi*5:0);
        final p=Path();
        for(var i=0;i<6;i++){final a=i*math.pi/3;final x=math.cos(a)*48,y=math.sin(a)*48;if(i==0){p.moveTo(x,y);}else{p.lineTo(x,y);}}
        p.close(); canvas.drawPath(p,ink(accent));
        for(var i=0;i<6;i++) line(Offset.zero,Offset(math.cos(i*math.pi/3)*48,math.sin(i*math.pi/3)*48),const Color(0xff14162b).withValues(alpha:.45),2);
        word(result?'7':stage==0?'14': '${1+beat*3}',0,0,size:27,color:const Color(0xff14162b));
        canvas.restore();
        if(stage==1) finger(220,110);
        if(result) tile(tx('미션 또는 패스','任意ミッション','Optional task'),160,146,w:195,h:32);
        break;
      case 29:
        final pts=[const Offset(65,80),const Offset(160,46),const Offset(255,80)];
        for(var i=0;i<3;i++) face(pts[i].dx,pts[i].dy,String.fromCharCode(65+i),selected:stage>0&&(result?2:beat%3)==i,color:[accent,blue,green][i]);
        arrow(const Offset(83,65),const Offset(137,51)); arrow(const Offset(180,51),const Offset(235,68)); arrow(const Offset(235,130),const Offset(83,130));
        break;
      case 30:
        final level=stage==0?35.0:result?124.0:35+t*65;
        box(109,29,102,128,muted.withValues(alpha:.23),radius:14);
        box(116,150-level,88,level,blue.withValues(alpha:.83),radius:8);
        if(stage==1) {
          line(const Offset(160,15),Offset(160,150-level),blue,6);
          finger(212,115);
        }
        if(result) {
          line(const Offset(110,39),const Offset(210,39),red,3);
          for(var i=0;i<6;i++) dot(117+i*17.0,20+i%2*9.0,3,blue);
          word('×',249,65,color:red,size:30);
        }
        break;
      case 31:
      case 32:
      case 37:
        final title=id==31?tx('단어','言葉','WORD'):id==32?tx('시민','市民','CITIZEN'):tx('장소','場所','PLACE');
        for(var i=0;i<3;i++) card(i==2?(id==32?tx('마피아','マフィア','MAFIA'):id==37?tx('스파이','スパイ','SPY'):'?'):title,65+i*95.0,77,open:stage==0?i==beat%3:result,color:i==2?red:accent);
        if(stage==1) {
          tile(id==32?tx('밤 → 낮','夜 → 昼','NIGHT → DAY'):tx('힌트 → 투표','ヒント → 投票','CLUES → VOTE'),160,146,w:220);
        }
        if(result) word('C ✓',160,145,color:green);
        break;
      case 33:
      case 34:
        card(id==33?tx('칭찬','ほめる','PRAISE'):tx('금지어','NGワード','NO WORD'),83,83,open:true);
        face(235,61,'A',selected:stage>0);
        tile(stage==0?'…':id==33?tx('멋져!','いいね！','Nice!'):'…',235,127,w:108,active:stage>0);
        if(result) word('✓',83,147,color:green);
        break;
      case 35:
        for(var i=0;i<3;i++) tile(result&&i==1?tx('거짓','嘘','LIE'):'${i+1}  ━━━',160,40+i*47.0,w:212,h:39,active:stage>0&&i==1,color:result&&i==1?red:accent);
        if(stage==1) finger(244,87);
        break;
      case 36:
        word(tx('여행 계획은 누가?','旅行の計画が得意？','Who plans the trip?'),160,27,size:18);
        for(var i=0;i<3;i++) {face(65+i*95.0,78,String.fromCharCode(65+i),selected:stage>0&&i==1);if(result) word(['1','3','1'][i],65+i*95.0,145,color:green);}
        if(stage==1) finger(160,78);
        break;
      case 38:
        for(var i=0;i<3;i++) {
          card(stage==0?(i==2?'Q2':'Q1'):(i==2?'12':'2'),65+i*95.0,81,open:true,color:result&&i==2?red:accent);
        }
        if(result) word('C ?',160,146,color:green);
        break;
      case 39:
        face(73,45,'A'); face(247,45,'B');
        arrow(const Offset(100,45),const Offset(220,45));
        tile(stage==0?'A ?':'A',73,125,active:stage>0);
        tile(stage==0?'?':'A',247,125,active:stage>0,color:green);
        if(result) word('+1',160,125,color:green,size:25);
        break;
      case 40:
        box(37,28,105,107,accent.withValues(alpha:.24));
        if(stage==0) {drawApple(89,83);} else {word('?',89,80,size:42);}
        face(235,52,'A');
        tile(result?'✓':stage==1?tx('사과?','リンゴ？','Apple?'):'…',235,126,w:112,active:stage>0);
        break;
      case 41:
        for(var i=0;i<3;i++) {
          final x=65+i*95.0;
          face(x,50,String.fromCharCode(65+i),selected:stage>0&&i==1);
          for(var j=0;j<5;j++) box(x-27+j*11.0,112,7,29,result&&i==1&&j==4?muted.withValues(alpha:.15):accent,radius:4);
        }
        if(stage==1) finger(160,100);
        break;
      case 42:
      case 47:
        if(!result) {word(tx('선택은?','どちら？','Which one?'),160,49,size:28);options('A','B',selected:stage==1?beat%2:-1);}
        else {players(active:id==47?1:-1);for(var i=0;i<3;i++) tile(i==0?'B':'A',65+i*95.0,142,w:62,active:true);if(id==47) word('+1',275,24,color:green);}
        break;
      case 43:
        face(160,46,'A',selected:stage>0);
        word(tx('좋아하는 계절?','好きな季節？','Favorite season?'),160,101,size:19);
        options(tx('완료','完了','Done'),tx('패스','パス','Pass'),selected:stage>0?0:-1,y:145);
        break;
      case 44:
        word(tx('과일','果物','FRUIT'),160,40,size:28);
        for(var i=0;i<3;i++) {
          tile([tx('사과','りんご','Apple'),tx('포도','ぶどう','Grape'),tx('딸기','いちご','Berry')][i],60+i*100.0,118,w:90,active:stage>0&&(result||beat>=i));
        }
        break;
      case 45:
        tile(tx('사과','ねこ','CAT'),82,78,w:118,active:true);
        arrow(const Offset(145,78),const Offset(175,78));
        tile(stage==0?'?':tx('과일','こま','TREE'),240,78,w:118,active:stage>0);
        if(result) word('✓  10 s',160,143,color:green);
        break;
      case 46:
        face(160,43,'',selected:false);
        line(const Offset(160,64),const Offset(160,111),accent,8);
        line(const Offset(160,76),Offset(120,stage==1?45.0+beat%2*38:90.0),accent,8);
        line(const Offset(160,76),Offset(200,stage==1?45.0+beat%2*38:90.0),accent,8);
        line(const Offset(160,111),const Offset(132,145),accent,8);
        line(const Offset(160,111),const Offset(188,145),accent,8);
        tile('A',40,45,w:42);tile('B',280,45,w:42);
        if(result) word('3 : 2',160,159,color:green);
        break;
      case 48:
        box(25,27,122,122,white,radius:12);
        drawApple(86,89);
        if(stage==0) finger(98,106);
        arrow(const Offset(153,87),const Offset(177,87));
        tile(stage==0?'?':tx('사과','りんご','Apple'),249,87,w:112,h:63,active:stage>0);
        if(result) word('✓',249,140,color:green);
        break;
      case 49:
        face(160,105,'A',selected:stage>0);
        tile(stage==0?tx('사과','りんご','APPLE'):'?',160,41,w:110,active:true);
        if(stage>0) {tile(tx('빨강','赤い','Red'),55,103,w:86);tile(tx('과일','果物','Fruit'),265,103,w:86);}
        if(result) word('✓',160,155,color:green);
        break;
      case 50:
        word(tx('과일 · 5초','果物 · 5秒','FRUIT · 5s'),160,35,size:25);
        for(var i=0;i<3;i++) tile(stage==0?'?':[tx('사과','りんご','Apple'),tx('딸기','いちご','Berry'),tx('포도','ぶどう','Grape')][i],60+i*100.0,100,w:85,active:stage>0&&(result||beat>=i));
        if(result) word('3 / 3 ✓',160,151,color:green);
        break;
    }
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant TutorialScene oldDelegate) => oldDelegate.id!=id || oldDelegate.timeline.fraction!=timeline.fraction || oldDelegate.locale!=locale;
}
