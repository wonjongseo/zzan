import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../domain/game.dart';
import 'party_art.dart';

/// Unique, original mascot faces generated from player ID and their chosen color.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({super.key, required this.player, this.size = 40, this.happy = false});
  final Player player;
  final double size;
  final bool happy;
  @override
  Widget build(BuildContext context) => Semantics(
    label: player.name,
    child: CustomPaint(size: Size.square(size), painter: _AvatarPainter(player, happy)),
  );
}

class _AvatarPainter extends CustomPainter {
  _AvatarPainter(this.player, this.happy);
  final Player player;
  final bool happy;
  @override
  void paint(Canvas c, Size s) {
    final r = s.shortestSide / 2, p = Offset(s.width / 2, s.height / 2);
    final color = Color(player.color);
    final dark = Paint()..color = const Color(0xff1a1b2d);
    c.drawCircle(p, r, Paint()..color = color.withValues(alpha: .24));
    c.drawCircle(p.translate(0,r*.06),r*.87,Paint()..shader=RadialGradient(
      center: const Alignment(-.35,-.5),colors:[Color.lerp(color,Colors.white,.45)!,color],
    ).createShader(Offset.zero & s));
    for (final x in [-.32,.32]) {
      final eye=p.translate(r*x,-r*.12);
      if (happy) {
        c.drawArc(Rect.fromCenter(center:eye,width:r*.32,height:r*.3), math.pi,math.pi,false,
          Paint()..color=dark.color..strokeWidth=r*.09..style=PaintingStyle.stroke..strokeCap=StrokeCap.round);
      } else {
        c.drawOval(Rect.fromCenter(center:eye,width:r*.17,height:r*(player.id.isEven ? 0.24 : 0.32)),dark);
      }
      c.drawOval(Rect.fromCenter(center:p.translate(r*x*1.7,r*.17),width:r*.22,height:r*.12),
        Paint()..color=const Color(0xffff8399).withValues(alpha:.8));
    }
    c.drawArc(Rect.fromCenter(center:p.translate(0,r*.12),width:r*.37,height:r*.35),0,math.pi,false,
      Paint()..color=dark.color..strokeWidth=r*.08..style=PaintingStyle.stroke..strokeCap=StrokeCap.round);
    final hair=Path()..moveTo(p.dx-r*.38,p.dy-r*.65)
      ..quadraticBezierTo(p.dx-r*.02,p.dy-r*.95,p.dx+r*.3,p.dy-r*.64);
    c.drawPath(hair,Paint()..color=Colors.white.withValues(alpha:.6)..style=PaintingStyle.stroke..strokeWidth=r*.09..strokeCap=StrokeCap.round);
  }
  @override
  bool shouldRepaint(covariant _AvatarPainter old) => old.player!=player || old.happy!=happy;
}

class BombStage extends StatelessWidget {
  const BombStage({super.key, required this.beat, required this.active, required this.reduced});
  final int beat;
  final bool active, reduced;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 180,
    child: TweenAnimationBuilder<double>(
      key: ValueKey(beat),
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: reduced || !active ? 0 : 650),
      builder: (_, value, __) => CustomPaint(painter: _BombPainter(active ? value : 1)),
    ),
  );
}
class _BombPainter extends CustomPainter {
  _BombPainter(this.t);
  final double t;
  @override
  void paint(Canvas c, Size s) {
    final p=Offset(s.width/2,s.height*.58);
    final r=s.shortestSide*.30*(1+.07*math.sin(t*math.pi*2));
    c.drawOval(Rect.fromCenter(center:p.translate(0,r*.92),width:r*2.1,height:r*.35),Paint()..color=Colors.black38);
    c.drawCircle(p,r,Paint()..shader=const RadialGradient(center: Alignment(-.4,-.6),colors:[Color(0xff65708b),Color(0xff151827)]).createShader(Rect.fromCircle(center:p,radius:r)));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center:p.translate(r*.31,-r*.85),width:r*.55,height:r*.32),Radius.circular(r*.12)),Paint()..color=Colors.white38);
    final spark=p.translate(r*.92,-r*1.45);
    c.drawPath(Path()..moveTo(p.dx+r*.31,p.dy-r)..quadraticBezierTo(p.dx+r*.29,p.dy-r*1.6,spark.dx,spark.dy),
      Paint()..color=const Color(0xffffbe66)..strokeWidth=5..style=PaintingStyle.stroke..strokeCap=StrokeCap.round);
    for(var i=0;i<8;i++) {
      final a=i*math.pi/4+t;
      final d=Offset(math.cos(a),math.sin(a));
      c.drawLine(spark+d*5,spark+d*(9+7*math.sin(t*math.pi)),Paint()..color=Colors.orangeAccent..strokeWidth=3..strokeCap=StrokeCap.round);
    }
    c.drawCircle(spark,5,Paint()..color=Colors.amberAccent);
    c.drawCircle(p.translate(-r*.3,-r*.12),r*.07,Paint()..color=Colors.white);
    c.drawCircle(p.translate(r*.3,-r*.12),r*.07,Paint()..color=Colors.white);
    c.drawOval(Rect.fromCenter(center:p.translate(0,r*.2),width:r*.17,height:r*.22),Paint()..color=Colors.white70);
  }
  @override
  bool shouldRepaint(covariant _BombPainter old)=>old.t!=t;
}

class RoundCelebration extends StatelessWidget {
  const RoundCelebration({super.key, required this.gameId, required this.players, required this.skipped, required this.reduced});
  final int gameId;
  final List<Player> players;
  final bool skipped, reduced;
  @override
  Widget build(BuildContext context) {
    final celebration = !skipped && players.isNotEmpty;
    final burst = !skipped && (gameId==22 || gameId==30);
    return SizedBox(
      height: 160,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin:0,end:1),
        duration: Duration(milliseconds: reduced || MediaQuery.disableAnimationsOf(context) ? 0 : 950),
        builder: (_,t,__) => Stack(
          fit: StackFit.expand,
          children: [
            if (celebration || burst) CustomPaint(painter:_BurstPainter(t,burst?gameId:0)),
            Center(child: Transform.scale(
              scale: .80+.20*Curves.easeOutBack.transform(t),
              child: players.isNotEmpty
                ? Wrap(alignment:WrapAlignment.center,spacing:5,runSpacing:5,children:[
                    for(final p in players.take(6)) PlayerAvatar(player:p,size:players.length>4?43:58,happy:true),
                  ])
                : PartyArt(id:skipped?0:gameId,height:100,width:170),
            )),
          ],
        ),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.t,this.game);
  final double t;
  final int game;
  @override
  void paint(Canvas c,Size s) {
    final colors=game==22?[Colors.orangeAccent,Colors.redAccent,Colors.amber]:game==30?[Colors.cyanAccent,Colors.blueAccent,Colors.white]:[const Color(0xffd6ff54),Colors.pinkAccent,Colors.cyanAccent,Colors.amber];
    for(var i=0;i<38;i++) {
      final a=i*2.39996;
      final r=(28+i%7*11)*Curves.easeOut.transform(t);
      final p=Offset(s.width/2+math.cos(a)*r*1.9,s.height*.45+math.sin(a)*r+t*t*22);
      final color=colors[i%colors.length].withValues(alpha:(1-t*.75).clamp(0.0,1.0).toDouble());
      c.save();c.translate(p.dx,p.dy);c.rotate(a+t*4);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(-3,-5,6,10),const Radius.circular(2)),Paint()..color=color);
      c.restore();
    }
  }
  @override
  bool shouldRepaint(covariant _BurstPainter old)=>old.t!=t||old.game!=game;
}
