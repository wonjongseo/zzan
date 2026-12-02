// Optional Epic Online Services P2P. No metered fallback is implemented.
// SDK binaries and product credentials are provided by the release builder.
import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'package:ffi/ffi.dart';
import 'package:flutter/services.dart';
import 'eos_limits.dart';
import 'party_link.dart';

typedef _StartNative = Int32 Function(Pointer<Utf8>,Pointer<Utf8>,Pointer<Utf8>,Pointer<Utf8>,Pointer<Utf8>,Pointer<Utf8>);
typedef _StartDart = int Function(Pointer<Utf8>,Pointer<Utf8>,Pointer<Utf8>,Pointer<Utf8>,Pointer<Utf8>,Pointer<Utf8>);
typedef _SendNative = Int32 Function(Pointer<Utf8>,Pointer<Utf8>);
typedef _SendDart = int Function(Pointer<Utf8>,Pointer<Utf8>);
class _Api {
  _Api(DynamicLibrary lib):
    available=lib.lookupFunction<Int32 Function(),int Function()>('zz_eos_available'),
    start=lib.lookupFunction<_StartNative,_StartDart>('zz_eos_start'),
    tick=lib.lookupFunction<Void Function(),void Function()>('zz_eos_tick'),
    poll=lib.lookupFunction<Pointer<Utf8> Function(),Pointer<Utf8> Function()>('zz_eos_poll'),
    send=lib.lookupFunction<_SendNative,_SendDart>('zz_eos_send'),
    disconnect=lib.lookupFunction<Void Function(Pointer<Utf8>),void Function(Pointer<Utf8>)>('zz_eos_disconnect'),
    close=lib.lookupFunction<Void Function(),void Function()>('zz_eos_close'),
    foreground=lib.lookupFunction<Void Function(Int32),void Function(int)>('zz_eos_foreground');
  final int Function() available;
  final _StartDart start;
  final void Function() tick,close;
  final Pointer<Utf8> Function() poll;
  final _SendDart send;
  final void Function(int) foreground;
  final void Function(Pointer<Utf8>) disconnect;
}

class EosPartyLink extends PartyLink {
  static final retryGate=EosRetryGate();
  static const _enabled=bool.fromEnvironment('ZZAN_EOS_FREE_ONLY');
  static const _product=String.fromEnvironment('ZZAN_EOS_PRODUCT');
  static const _sandbox=String.fromEnvironment('ZZAN_EOS_SANDBOX');
  static const _deployment=String.fromEnvironment('ZZAN_EOS_DEPLOYMENT');
  static const _client=String.fromEnvironment('ZZAN_EOS_CLIENT');
  static const _secret=String.fromEnvironment('ZZAN_EOS_CLIENT_SECRET');
  static const _bootstrap=MethodChannel('com.zzan/eos_bootstrap');
  static _Api? _load(){
    if(!_enabled||[_product,_sandbox,_deployment,_client,_secret].any((v)=>v.isEmpty))return null;
    try{
      final lib=Platform.isAndroid?DynamicLibrary.open('libzzan_eos.so'):Platform.isIOS?DynamicLibrary.process():null;
      if(lib==null)return null;
      final api=_Api(lib);return api.available()==1?api:null;
    }catch(_){return null;}
  }
  static Future<bool> available() async {
    if(!_enabled)return false;
    try{
      if(Platform.isAndroid&&await _bootstrap.invokeMethod<bool>('prepare')!=true)return false;
      return _load()!=null;
    }catch(_){return false;}
  }

  _Api? api;
  Timer? timer;
  Completer<String>? login;
  Completer<void>? handshake;
  EosLimit? _blocked;
  String token='',remote='',local='';
  bool hosting=false,closed=false;
  int id=0;
  final peers=<String>{};
  final fragments=<String,_Fragments>{};
  final pending=<String,DateTime>{};
  // A limited link is terminal. It must be closed and a new room created
  // explicitly, rather than silently trying another online transport.
  void _abortForLimit(EosLimit limit,{bool record=true}){
    if(closed||_blocked!=null)return;
    _blocked=limit;
    if(record)retryGate.record(limit);
    timer?.cancel();
    api?.close();api=null;local='';
    // Deliver the precise reason before ordinary connection-loss callbacks.
    events.add(LinkEvent('error','',limit.code));
    for(final peer in peers.toList())_drop(peer);
    pending.clear();fragments.clear();
    final error=EosLimitException(limit);
    if(!(login?.isCompleted??true))login!.completeError(error);
    if(!(handshake?.isCompleted??true))handshake!.completeError(error);
  }
  void _checkLimit(){
    final limit=_blocked??retryGate.active;
    if(limit!=null){
      _abortForLimit(limit,record:false);
      throw EosLimitException(limit);
    }
  }
  void _checkNativeResult(int result,String fallback){
    if(result==1)return;
    final limit=EosLimit.fromNativeStatus(result);
    if(limit!=null){
      _abortForLimit(limit);
      throw EosLimitException(limit);
    }
    throw StateError(fallback);
  }
  Future<String> _start(String label) async {
    if(closed)throw StateError('closed');
    _checkLimit();
    if(api!=null&&local.isNotEmpty)return local;
    if(!await available()||closed)throw StateError('eos_unavailable');
    _checkLimit();
    final native=api=_load()!;
    final args=[_product,_sandbox,_deployment,_client,_secret,label].map((s)=>s.toNativeUtf8()).toList();
    try{
      _checkNativeResult(native.start(args[0],args[1],args[2],args[3],args[4],args[5]),'eos_unavailable');
    }catch(_){
      if(api!=null){native.close();api=null;}
      rethrow;
    }finally{for(final p in args)calloc.free(p);}
    login=Completer<String>();
    timer=Timer.periodic(const Duration(milliseconds:30),(_)=>_pump());
    try{return await login!.future.timeout(const Duration(seconds:25));}
    catch(_){timer?.cancel();if(api!=null)native.close();api=null;local='';rethrow;}
  }

  @override
  Future<String> host(String label) async {
    hosting=true;token=randomToken(32);
    final puid=await _start(label);
    return 'ZZANEOS1:$puid:$token';
  }
  @override
  Future<void> join(String invite) async {
    final v=invite.trim().split(':');
    if(v.length!=3||v.first!='ZZANEOS1'||!RegExp(r'^[a-fA-F0-9]{32}$').hasMatch(v[1])||decodeToken(v[2]).length!=32)throw const FormatException('invalid_invite');
    hosting=false;remote=v[1];token=v[2];
    await _start('ZZAN guest');
    handshake=Completer<void>();
    // Attach the waiter before sending, since synchronous native limit results
    // can terminate the handshake immediately.
    final waiter=handshake!.future.timeout(const Duration(seconds:20));
    void attempt(){
      if(closed||_blocked!=null||handshake!.isCompleted)return;
      try{_raw(remote,'hello:$token');}
      on EosLimitException { /* terminal error already delivered */ }
      catch(_){/* bounded retry for ordinary transient connection errors */}
    }
    final retry=Timer.periodic(const Duration(seconds:2),(_)=>attempt());
    try{
      // The microtask ensures the awaited future has an error handler.
      scheduleMicrotask(attempt);
      await waiter;
    }finally{retry.cancel();}
  }
  void _raw(String peer,String message){
    _checkLimit();
    final native=api;if(native==null||closed)throw StateError('eos_unavailable');
    final p=peer.toNativeUtf8(),m=message.toNativeUtf8();
    try{_checkNativeResult(native.send(p,m),'connection_failed');}
    finally{calloc.free(p);calloc.free(m);}
  }
  void _pump(){
    final native=api;if(native==null||closed||_blocked!=null)return;
    native.tick();
    for(var n=0;n<100;n++){
      final p=native.poll();if(p==nullptr)break;
      final s=p.toDartString();
      final fields=s.split('\n');
      if(fields.length<2)continue;
      switch(fields[0]){
        case 'login':
          local=fields[1];if(!(login?.isCompleted??true))login!.complete(local);break;
        case 'error':
          final limit=EosLimit.fromCode(fields[1]);
          if(limit!=null){_abortForLimit(limit);return;}
          if(!(login?.isCompleted??true))login!.completeError(StateError(fields[1]));
          else {for(final peer in peers.toList())_drop(peer);events.add(const LinkEvent('error','','connection_failed'));}
          break;
        case 'disconnected':
          _drop(fields[1]);break;
        case 'packet':
          if(fields.length==3)_packet(fields[1],fields[2]);
          if(_blocked!=null)return;
          break;
      }
    }
    final now=DateTime.now();
    fragments.removeWhere((_,f)=>now.difference(f.created).inSeconds>15);
    for(final peer in pending.keys.toList()){
      if(now.difference(pending[peer]!).inSeconds>20){pending.remove(peer);unawaited(disconnect(peer));}
    }
  }
  void _packet(String peer,String message){
    if(hosting&&message.startsWith('hello:')){
      if(message.substring(6)!=token||(!peers.contains(peer)&&peers.length>=10)){unawaited(disconnect(peer));return;}
      pending.remove(peer);
      try{_raw(peer,'ack');}catch(_){return;}
      if(peers.add(peer))events.add(LinkEvent('connected',peer));
      return;
    }
    if(!hosting&&peer==remote&&message=='ack'){
      if(peers.add(peer))events.add(LinkEvent('connected',peer));
      if(!(handshake?.isCompleted??true))handshake!.complete();
      return;
    }
    if(!peers.contains(peer)){
      if(pending.length<15)pending.putIfAbsent(peer,DateTime.now);
      else unawaited(disconnect(peer));
      return;
    }
    final parts=message.split(':');
    if(parts.length!=5||parts[0]!='data')return;
    final index=int.tryParse(parts[2]),total=int.tryParse(parts[3]);
    if(parts[1].length>15||index==null||total==null||total<1||total>36||index<0||index>=total||parts[4].length>700)return;
    final key='$peer:${parts[1]}';
    if(fragments.length>=80&&!fragments.containsKey(key))return;
    final f=fragments.putIfAbsent(key,()=>_Fragments(total));
    if(f.total!=total){fragments.remove(key);return;}
    f.chunks[index]=parts[4];
    if(f.chunks.length==total){
      fragments.remove(key);
      try{
        final bytes=base64Url.decode(List.generate(total,(i)=>f.chunks[i]!).join());
        if(bytes.length>16000)return;
        final packet=jsonDecode(utf8.decode(bytes));
        if(packet is Map<String,dynamic>)events.add(LinkEvent('packet',peer,packet));
      }catch(_){}
    }
  }
  @override
  Future<void> send(String peer,Map<String,dynamic> packet) async {
    _checkLimit();
    if(!peers.contains(peer))throw StateError('not_connected');
    final bytes=utf8.encode(jsonEncode(packet));
    if(bytes.length>16000)throw StateError('packet_too_large');
    final data=base64Url.encode(bytes),serial=++id;
    final count=(data.length+699)~/700;
    for(var i=0;i<count;i++){
      final end=(i+1)*700;
      _raw(peer,'data:$serial:$i:$count:${data.substring(i*700,end>data.length?data.length:end)}');
    }
  }
  void _drop(String peer){
    pending.remove(peer);fragments.removeWhere((k,_)=>k.startsWith('$peer:'));
    if(peers.remove(peer))events.add(LinkEvent('disconnected',peer));
  }
  @override
  Future<void> disconnect(String peer) async {
    final native=api;
    if(native!=null){final p=peer.toNativeUtf8();try{native.disconnect(p);}finally{calloc.free(p);}}
    _drop(peer);
  }
  @override
  void setForeground(bool active)=>api?.foreground(active?1:0);
  @override
  Future<void> close() async {
    if(closed)return;closed=true;
    timer?.cancel();api?.close();api=null;
    if(!(login?.isCompleted??true))login!.completeError(StateError('closed'));
    if(!(handshake?.isCompleted??true))handshake!.completeError(StateError('closed'));
    peers.clear();fragments.clear();await events.close();
  }
}
class _Fragments {
  _Fragments(this.total);
  final int total;
  final created=DateTime.now();
  final chunks=<int,String>{};
}
