import 'dart:math' as math;
import 'package:flutter/material.dart';

class FaceDemo extends StatelessWidget{
  const FaceDemo({super.key,required this.id,required this.frame});
  final int id,frame;
  @override Widget build(BuildContext context)=>SizedBox(height:150,width:double.infinity,child:RepaintBoundary(child:TweenAnimationBuilder<double>(key:ValueKey((id,frame)),tween:Tween(begin:0.0,end:1.0),duration:Duration(milliseconds:MediaQuery.disableAnimationsOf(context)?0:280),builder:(_,t,__)=>CustomPaint(painter:_FacePainter(id,frame,Theme.of(context).colorScheme.primary,t)))));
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
    if(gesture=='carrot'){l=p+const Offset(-3,9);r=p+const Offset(3,14);}
    final motion=gesture=='clap'?math.sin(progress*math.pi*(id==1&&frame==6?2:1)).abs():progress;
    l=Offset.lerp(p+const Offset(-23,39),l,motion)!;r=Offset.lerp(p+const Offset(23,39),r,motion)!;
    line(c,left,l,skin,5);line(c,right,r,skin,5);hand(c,l,skin,up:true);hand(c,r,skin,up:true);
    label(c,String.fromCharCode(65+n),p+const Offset(0,57));
  }
  @override void paint(Canvas c,Size size){
    final scale=(size.width/320).clamp(0.0,1.0).toDouble();
    c.save();c.translate((size.width-320*scale)/2,8);c.scale(scale);
    if(id==4){
      for(var i=0;i<4;i++){final n=(i+frame)%4;hand(c,Offset(146,105-i*23.0),colors[n]);label(c,'${String.fromCharCode(65+n)}',Offset(112,105-i*23.0));}
      line(c,const Offset(195,105),const Offset(195,32),accent);line(c,const Offset(195,32),const Offset(185,42),accent);line(c,const Offset(195,32),const Offset(205,42),accent);
      label(c,'${frame+1}F',const Offset(234,66),20);
    }else if(id==30){
      c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(70,52,180,80),const Radius.circular(12)),Paint()..color=Colors.blue.withValues(alpha:.35));
      final y=frame>=2?83.0:40.0;
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(133,y,54,50),const Radius.circular(5)),Paint()..color=Colors.white54);
      c.drawRect(Rect.fromLTWH(137,y+44-frame*9.0,46,frame*9.0+2),Paint()..color=Colors.cyanAccent);
      if(frame==1)line(c,const Offset(160,12),const Offset(160,62),Colors.cyanAccent,6);
      if(frame>=2)label(c,'↓',const Offset(212,80),26);
    }else{
      final count=id==10?5:4;
      final step=id==5?[0,0,1,1][frame%4]:id==6?[0,1,3,3][frame%4]:frame%count;
      for(var i=0;i<count;i++){
        var gesture='';
        if(id==1&&(frame==2||frame==5||frame==6)&&i==step)gesture='clap';
        if(id==5){if(frame==0&&i==0||frame==2&&i==1)gesture='mouth';if(frame==1&&i==0||frame==3&&i==1)gesture='point';if(frame==2&&(i==0||i==2))gesture='carrot';}
        if(id==6){if(frame==0&&i==0||frame==1&&(i==1||i==2))gesture='point';if(frame==3)gesture='raise';}
        if(id==10){if(frame<4&&i==frame)gesture='point';if(frame>=4&&(i==0||i==3))gesture='raise';}
        if(id==8&&i==step)gesture='clap';
        if(id==36&&frame==2||id==29&&i==step)gesture='point';
        if(id==41&&frame<3||id==46&&i==step)gesture='raise';
        person(c,Offset(320/(count+1)*(i+1),45),i,i==step,gesture:gesture);
      }
      if(id==3&&frame==2){label(c,'3',const Offset(128,12),16);label(c,'3 ✕',const Offset(196,12),16);}
      if(const {31,32,33,34,35,37,38,39,40,42,47,49}.contains(id)){
        final cards=frame==0?['?','?','?']:frame==1?['A','B','?']:['✓','?','✓'];
        for(var i=0;i<3;i++){final x=106+i*54.0;c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:Offset(x,130),width:36,height:22),const Radius.circular(4)),Paint()..color=colors[i].withValues(alpha:.3));label(c,cards[i],Offset(x,130));}
      }
    }
    c.restore();
  }
  @override bool shouldRepaint(covariant _FacePainter old)=>old.id!=id||old.frame!=frame||old.accent!=accent||old.progress!=progress;
}
