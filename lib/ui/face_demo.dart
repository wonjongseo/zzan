import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'face_storyboard.dart';

class FaceDemo extends StatelessWidget{
  const FaceDemo({super.key,required this.id,required this.frame,this.reduced=false});
  final int id,frame;
  final bool reduced;
  @override Widget build(BuildContext context){
    if(id>=31){return Column(mainAxisSize:MainAxisSize.min,children:[if(const {41,46,48}.contains(id)) gestureScene(context),FaceStoryboard(id:id,frame:frame,reduced:reduced)]);}
    return gestureScene(context);
  }
  Widget gestureScene(BuildContext context)=>SizedBox(height:168,width:double.infinity,child:RepaintBoundary(child:TweenAnimationBuilder<double>(key:ValueKey((id,frame)),tween:Tween(begin:0.0,end:1.0),duration:Duration(milliseconds:reduced||MediaQuery.disableAnimationsOf(context)?0:650),builder:(_,t,__)=>CustomPaint(painter:_FacePainter(id,frame,Theme.of(context).colorScheme.primary,t)))));
}
class _FacePainter extends CustomPainter{
  _FacePainter(this.id,this.frame,this.accent,this.progress);
  final double progress;
  final int id,frame;
  final Color accent;
  final colors=[const Color(0xffD6FF54),const Color(0xffC5A7FF),const Color(0xff64D9FF),const Color(0xffFF8C75),const Color(0xffFFC85B)];
  void line(Canvas c,Offset a,Offset b,Color color,[double w=4])=>c.drawLine(a,b,Paint()..color=color..strokeWidth=w..strokeCap=StrokeCap.round);
  void label(Canvas c,String s,Offset p,[double size=12]){
    final t=TextPainter(text:TextSpan(text:s,style:TextStyle(color:Colors.white,fontSize:size,fontWeight:FontWeight.bold)),textDirection:TextDirection.ltr)..layout();
    t.paint(c,p-Offset(t.width/2,t.height/2));t.dispose();
  }
  void hand(Canvas c,Offset p,Color color,{bool up=false}){
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:p,width:up?12:24,height:up?24:12),const Radius.circular(5)),Paint()..color=color);
    for(var i=0;i<4;i++){
      final a=up?p+Offset(-4+i*3.0,-8):p+Offset(8,-4+i*3.0);
      final b=up?a+const Offset(0,-7):a+const Offset(7,0);
      line(c,a,b,color,2.7);
    }
  }
  void person(Canvas c,Offset p,int n,bool active,{String gesture=''}){
    final color=colors[n%colors.length];final skin=Color.lerp(color,Colors.white,.35)!;
    if(active)c.drawCircle(p+const Offset(0,15),32,Paint()..color=accent.withValues(alpha:.15));
    c.drawCircle(p,14,Paint()..color=skin);
    c.drawCircle(p+const Offset(-5,-2),1.8,Paint()..color=Colors.black87);
    c.drawCircle(p+const Offset(5,-2),1.8,Paint()..color=Colors.black87);
    c.drawArc(Rect.fromCenter(center:p+const Offset(0,3),width:9,height:6),0,3.14,false,Paint()..color=Colors.black87..style=PaintingStyle.stroke..strokeWidth=1.5);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:p+const Offset(0,31),width:27,height:31),const Radius.circular(9)),Paint()..color=color);
    final left=p+const Offset(-12,22),right=p+const Offset(12,22);
    var l=p+const Offset(-23,39),r=p+const Offset(23,39);
    if(gesture=='clap'){l=p+const Offset(-4,24);r=p+const Offset(4,24);}
    if(gesture=='mouth'){l=p+const Offset(-10,6);r=p+const Offset(10,6);}
    if(gesture=='raise'){l=p+const Offset(-24,-12);r=p+const Offset(24,-12);}
    if(gesture=='point'){r=p+const Offset(35,12);}
    if(gesture=='pointBoth'){l=p+const Offset(-34,12);r=p+const Offset(34,12);}
    if(gesture=='circle'){final a=progress*math.pi*2;l=p+Offset(-25+8*math.cos(a),20+8*math.sin(a));r=p+Offset(25-8*math.cos(a),20+8*math.sin(a));}
    if(gesture=='carrot'){l=p+const Offset(-3,9);r=p+const Offset(3,14);}
    final motion=gesture=='clap'?(progress>=1?1.0:math.sin(progress*math.pi*(id==1&&frame==10?2:1)).abs()):progress;
    l=Offset.lerp(p+const Offset(-23,39),l,motion)!;r=Offset.lerp(p+const Offset(23,39),r,motion)!;
    line(c,left,l,skin,5);line(c,right,r,skin,5);hand(c,l,skin,up:true);hand(c,r,skin,up:true);
    label(c,String.fromCharCode(65+n),p+const Offset(0,57));
  }
  @override void paint(Canvas c,Size size){
    final scale=(size.width/320).clamp(0.0,1.0).toDouble();
    c.save();c.translate((size.width-320*scale)/2,8);c.scale(scale);
    if(id==4){
      for(var i=0;i<4;i++){
        final n=(i+frame+1)%4;
        final start=Offset(146,i==3?105:105-(i+1)*23.0);
        final end=Offset(146,105-i*23.0);
        final p=i==3?Offset(146+math.sin(progress*math.pi)*40,105-69*progress):Offset.lerp(start,end,progress)!;
        hand(c,p,colors[n]);label(c,String.fromCharCode(65+n),p-const Offset(34,0));
      }
      line(c,const Offset(195,105),const Offset(195,32),accent);line(c,const Offset(195,32),const Offset(185,42),accent);line(c,const Offset(195,32),const Offset(205,42),accent);
      label(c,'${frame+1}F',const Offset(234,66),20);
    }else if(id==25){
      for(var i=0;i<4;i++){final x=70+i*60.0;line(c,Offset(x,20),Offset(x,132),Colors.white38,2);label(c,String.fromCharCode(65+i),Offset(x,12));}
      line(c,const Offset(70,48),const Offset(130,48),Colors.white38,2);line(c,const Offset(130,88),const Offset(190,88),Colors.white38,2);
      final points=[const Offset(70,20),const Offset(70,48),const Offset(130,48),const Offset(130,88),const Offset(190,88),const Offset(190,132)];
      final end=[1,2,4,5][frame.clamp(0,3).toInt()];
      for(var i=1;i<=end;i++){line(c,points[i-1],i==end?Offset.lerp(points[i-1],points[i],progress)!:points[i],accent,4);}
      label(c,'★',const Offset(190,142));
    }else if(id==27){
      final board=RRect.fromRectAndRadius(const Rect.fromLTWH(22,18,276,108),const Radius.circular(12));c.drawRRect(board,Paint()..color=Colors.white12);
      line(c,const Offset(258,20),const Offset(258,124),accent,3);
      final x=frame==0?56.0:frame==1?56+progress*175:231.0;
      c.drawCircle(Offset(x,72),13,Paint()..color=colors[1]);c.drawCircle(Offset(x,72),9,Paint()..color=Colors.white24);
      if(frame==0)hand(c,const Offset(32,72),colors[0]);if(frame==2)label(c,'✓',const Offset(260,140));
    }else if(id==30){
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(70,52,180,80),const Radius.circular(12)),Paint()..color=Colors.blue.withValues(alpha:.35));
      final y=frame==2?40+43*progress:frame>=3?83.0:40.0;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(133,y,54,50),const Radius.circular(5)),Paint()..color=Colors.white54);
      c.drawRect(Rect.fromLTWH(137,y+44-frame*9.0,46,frame*9.0+2),Paint()..color=Colors.cyanAccent);
      if(frame==1)line(c,const Offset(160,12),const Offset(160,62),Colors.cyanAccent,6);
      if(frame>=2)label(c,'↓',const Offset(212,80),26);
    }else{
      final count=id==10?5:4;
      final step=id==5?[0,0,1,1][frame%4]:id==6?[0,1,3,3][frame%4]:id==10?math.min(frame,4):frame%count;
      for(var i=0;i<count;i++){
        var gesture='';
        if(id==1&&const {2,5,8,10}.contains(frame)&&i==step)gesture='clap';
        if(id==5){if(frame==0&&i==0||frame==2&&i==1)gesture='mouth';if(frame==1&&i==0||frame==3&&i==1)gesture='point';if(frame==2&&(i==0||i==2))gesture='carrot';}
        if(id==6){if(frame==0&&i==0)gesture='pointBoth';if(frame==1&&(i==1||i==2))gesture='point';if(frame==2&&i==3)gesture='circle';if(frame==3)gesture='circle';}
        if(id==10){if(frame<4&&i==frame)gesture='point';if(frame>=4&&(i==0||i==3))gesture='raise';}
        if(id==8&&i==step)gesture=frame==0?'clap':frame==1||frame==3?'point':'mouth';
        if(id==7&&i==step)gesture='clap';
        if(id==3&&(i==step||frame==2&&i==1))gesture='raise';
        if(const {2,9,26}.contains(id)&&i==step)gesture='mouth';
        if(id==41&&i==step)gesture='raise';
        if(id==36&&frame==2||id==29&&i==step)gesture='point';
        if(id==41&&frame<3||id==46&&i==step)gesture='raise';
        person(c,Offset(320/(count+1)*(i+1),45),i,i==step,gesture:gesture);
      }
      if((id==5&&(frame==1||frame==3))||id==10&&frame<4){
        final from=id==5?(frame==1?0:1):frame;final to=from+1;
        final x=320/(count+1)*(from+1),dest=320/(count+1)*(to+1);
        line(c,Offset(x+12,16),Offset(dest-10,16),accent,2);line(c,Offset(dest-10,16),Offset(dest-18,10),accent,2);line(c,Offset(dest-10,16),Offset(dest-18,22),accent,2);
      }
      if(id==6&&frame<=1){
        final spacing=320/5;
        final pairs=frame==0?[(0,1),(0,2)]:[(1,3),(2,3)];
        for(final p in pairs){final a=Offset(spacing*(p.$1+1),18),b=Offset(spacing*(p.$2+1),18);line(c,a,b,accent,2);line(c,b,b-const Offset(7,5),accent,2);}
      }
      if(id==41){final fingers=[5,5,4,0][frame.clamp(0,3).toInt()];for(var i=0;i<5;i++){final x=124+i*18.0;line(c,Offset(x,132),Offset(x,i<fingers?116:129),i<fingers?accent:Colors.white38,6);}label(c,'$fingers',const Offset(160,148),12);}
      if(id==48){
        final boxes=[const Rect.fromLTWH(60,118,54,34),const Rect.fromLTWH(133,118,54,34),const Rect.fromLTWH(206,118,54,34)];
        for(var i=0;i<3;i++){c.drawRRect(RRect.fromRectAndRadius(boxes[i],const Radius.circular(5)),Paint()..color=i<=frame?colors[i].withValues(alpha:.35):Colors.white12);label(c,i==1?'?':i<=frame?'✎':'…',boxes[i].center,16);}
        label(c,'→',const Offset(123,134));label(c,'→',const Offset(196,134));
      }
      if(id==3&&frame==2){label(c,'3',const Offset(128,12),16);label(c,'3 ✕',const Offset(196,12),16);}
      if(id==29){final links=[(0,1),(1,3),(3,2)];for(var i=0;i<links.length;i++){final p=links[i];final a=Offset(64.0*(p.$1+1),12+i*9.0);final b=Offset(64.0*(p.$2+1),12+i*9.0);if(i<=frame){final end=i==frame?Offset.lerp(a,b,progress)!:b;line(c,a,end,colors[i],2);line(c,end,end+Offset(a.dx<b.dx?-6:6,4),colors[i],2);}}if(frame==3)label(c,'C ★',const Offset(192,130),16);}
      if(id==8){for(var i=0;i<4;i++){c.drawCircle(Offset(112+i*32.0,135),9,Paint()..color=i==((progress*4).floor()%4)?accent:Colors.white24);label(c,'${i+1}',Offset(112+i*32.0,135),10);}}
      if(id==2||id==26||id==7||id==9||id==44||id==45||id==50){
        final examples=switch(id){2=>['1,2','3,4,5','6','28,29','30','31 ✕'],26=>['?','30 ↑','70 ↓','42 ✓'],7=>['1','2','3','4','3','2','1'],9=>['?','✓','✓','✕'],44||45=>['A','B','✕'],_=>['5s','1','2','3 ✓']};
        label(c,examples[frame.clamp(0,examples.length-1).toInt()],const Offset(160,128),18);
      }
      if(const {31,32,33,34,35,37,38,39,40,42,47,49}.contains(id)){
        final cards=switch(id){31=>frame==0?['?','?','?']:frame==1?['●','●','?']:['✓','✓','✕'],32=>frame==0?['☾','☾','☾']:frame==1?['?','✕','?']:['☀','?','✓'],33||34=>frame==0?['?','?','?']:['…','!','✓'],35=>['1','2','3'],37=>frame==0?['●','●','?']:['?','✓','✕'],38=>['A','A','B'],39||42||47=>frame<2?['?','?','?']:['A','B','A'],40=>['□','?','✓'],49=>['?','→','✓'],_=>['?','?','?']};
        for(var i=0;i<3;i++){final x=106+i*54.0;c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:Offset(x,130),width:36,height:22),const Radius.circular(4)),Paint()..color=colors[i].withValues(alpha:.3));label(c,cards[i],Offset(x,130));}
      }
    }
    c.restore();
  }
  @override bool shouldRepaint(covariant _FacePainter old)=>old.id!=id||old.frame!=frame||old.accent!=accent||old.progress!=progress;
}
