import 'dart:async';
import 'dart:math';

/// Beat deadlines are relative to a monotonic start, never accumulated timer delays.
class BeatGrid {
  const BeatGrid(this.bpm);
  final int bpm;
  int at(int subdivision,{int divisions=1})=>(subdivision*60000000/(bpm*divisions)).round();
  int indexAt(int micros,{int divisions=1})=>micros<0?-1:((micros+.5)*bpm*divisions/60000000).floor();
  int nearest(int micros,{int divisions=2})=>(micros*bpm*divisions/60000000).round();
  bool matches(int micros,int slot,{int divisions=2})=>(micros-at(slot,divisions:divisions)).abs()<=min(100000,at(1,divisions:divisions)~/3);
}

/// Drops stale ticks after a stall, rather than playing a burst of late cues.
class RhythmClock {
  Timer? _timer;
  final _watch=Stopwatch();
  bool _running=false;
  bool get running=>_running;
  int get elapsedMicros=>_watch.elapsedMicroseconds;
  void stop(){_timer?.cancel();_timer=null;_watch.stop();_running=false;}
  void start(BeatGrid grid,void Function(int) onBeat,{int? beats,int divisions=1,void Function()? onDone}){
    stop();_watch..reset()..start();_running=true;
    var last=-1;
    void tick(){
      if(!_running)return;
      final elapsed=elapsedMicros;
      if(beats!=null&&elapsed>=grid.at(beats)){
        stop();onDone?.call();return;
      }
      final beat=grid.indexAt(elapsed,divisions:divisions);
      if(beat>last){last=beat;onBeat(beat);}
      if(!_running)return;
      _timer=Timer(Duration(microseconds:max(1000,grid.at(beat+1,divisions:divisions)-elapsedMicros)),tick);
    }
    tick();
  }
}

int medianReaction(List<int> values){
  if(values.isEmpty)throw ArgumentError('empty reaction trials');
  final sorted=List<int>.of(values)..sort();
  final mid=sorted.length~/2;
  return sorted.length.isOdd?sorted[mid]:((sorted[mid-1]+sorted[mid])/2).round();
}
