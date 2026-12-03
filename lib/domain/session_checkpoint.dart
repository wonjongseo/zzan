import 'game.dart';
import 'catalog.dart';

/// A round-boundary checkpoint only. No private role cards or live timers.
class SessionCheckpoint {
  const SessionCheckpoint({required this.id,required this.mode,required this.players,required this.queue,required this.round,required this.scores,required this.streaks,required this.bracket});
  final String id,mode;
  final List<Player> players;
  final List<GameDef> queue;
  final int round;
  final Map<int,int> scores,streaks;
  final List<Player> bracket;
  Map<String,dynamic> toJson()=>{'v':1,'id':id,'mode':mode,'players':players.map((p)=>p.toJson()).toList(),'queue':queue.map((g)=>g.id).toList(),'round':round,'scores':scores.map((k,v)=>MapEntry('$k',v)),'streaks':streaks.map((k,v)=>MapEntry('$k',v)),'bracket':bracket.map((p)=>p.id).toList()};
  static SessionCheckpoint? parse(Object? raw){
    try{
      final j=Map<String,dynamic>.from(raw as Map);
      if(j['v']!=1||j['id'] is! String||!const {'single','random','party','tournament','teams','couple','custom'}.contains(j['mode']))return null;
      final players=(j['players'] as List).map((v)=>Player.fromJson(Map<String,dynamic>.from(v as Map))).toList();
      final ids=players.map((p)=>p.id).toSet();
      if(players.length<2||players.length>10||ids.length!=players.length)return null;
      final mode=j['mode'] as String;
      if(mode=='teams'&&(players.length<4||players.length.isOdd)||mode=='couple'&&players.length!=2)return null;
      final queue=(j['queue'] as List).map((id)=>games.firstWhere((g)=>g.id==id)).toList();
      if(queue.isEmpty||queue.length>50||queue.any((g)=>!g.supports(mode=='tournament'?2:players.length)))return null;
      final round=j['round'] as int;
      if(round<0||round>=(mode=='tournament'?players.length-1:queue.length))return null;
      Map<int,int> numbers(String key)=>Map<String,dynamic>.from(j[key] as Map).map((k,v)=>MapEntry(int.parse(k),v as int));
      final scores=numbers('scores'),streaks=numbers('streaks');
      if(scores.length!=ids.length||streaks.length!=ids.length||!ids.containsAll(scores.keys)||!ids.containsAll(streaks.keys)||scores.values.any((v)=>v<0||v>150)||streaks.values.any((v)=>v<0||v>50))return null;
      final bracket=(j['bracket'] as List).map((id)=>players.firstWhere((p)=>p.id==id)).toList();
      if(bracket.map((p)=>p.id).toSet().length!=bracket.length||mode=='tournament'&&bracket.length!=players.length-round)return null;
      return SessionCheckpoint(id:j['id'] as String,mode:mode,players:players,queue:queue,round:round,scores:scores,streaks:streaks,bracket:bracket);
    }catch(_){return null;}
  }
}
