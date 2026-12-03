import 'dart:math';

/// Avoid repeats even when a recommendation was viewed but not played.
class SuggestionCycle{
  final _seen=<int>{};
  int? _last;
  int? next(Iterable<int> candidates,Iterable<int> recent,Random random){
    final pool=candidates.toSet();
    if(pool.isEmpty)return null;
    var choices=pool.difference(_seen);
    if(choices.isEmpty){_seen.removeAll(pool);choices=pool.toSet();}
    if(choices.length>1)choices.remove(_last);
    final fresh=choices.difference(recent.take(5).toSet());
    final eligible=(fresh.isEmpty?choices:fresh).toList();
    final next=eligible[random.nextInt(eligible.length)];
    _seen.add(next);_last=next;
    return next;
  }
}
