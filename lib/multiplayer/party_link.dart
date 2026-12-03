import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/services.dart';

/// Only direct local sockets and Nearby Connections are allowed.
/// There is no metered cloud/relay fallback.
enum LinkMode { lan, nearby }

/// Only known localizable codes cross the native/UI boundary.
String connectionErrorKey(Object error, {String fallback = 'connection_failed'}) {
  if (error is FormatException) return 'invalid_invite';
  final code = switch (error) {
    PlatformException e => e.code,
    StateError e => e.message,
    _ => '',
  };
  const known = {
    'permission_denied', 'permission_pending', 'nearby_service_unavailable',
    'nearby_unavailable', 'no_local_network', 'invalid_invite', 'connection_failed',
  };
  return known.contains(code) ? code.toString() : fallback;
}

class LinkEvent {
  const LinkEvent(this.type, this.peer, [this.data]);
  final String type, peer;
  final Object? data;
}

abstract class PartyLink {
  final events = StreamController<LinkEvent>.broadcast();
  Stream<LinkEvent> get stream => events.stream;
  Future<String> host(String label);
  Future<void> join(String invite);
  Future<void> send(String peer, Map<String, dynamic> packet);
  Future<void> disconnect(String peer);
  Future<void> close();
  void setForeground(bool active) {}
  Future<void> verify(String peer, bool accept) async {}
  Future<void> discover() async {}
  Future<void> connect(String peer) async {}
}

String randomToken([int bytes = 24]) => base64Url.encode(
  List<int>.generate(bytes, (_) => Random.secure().nextInt(256)),
).replaceAll('=', '');

Uint8List decodeToken(String value) =>
    Uint8List.fromList(base64Url.decode(base64Url.normalize(value)));

/// Strict private invitation parser; never opens arbitrary links from a QR.
class LanInvite {
  const LanInvite(this.addresses,this.port,this.token);
  final List<InternetAddress> addresses;
  final int port;
  final Uint8List token;
  static LanInvite parse(String raw){
    final value=raw.trim();
    if(value.length>512)throw const FormatException('invalid_invite');
    final fields=value.split(':');
    if(fields.length!=4||fields[0]!='ZZAN1')throw const FormatException('invalid_invite');
    final port=int.tryParse(fields[2]);
    if(port==null||port<1||port>65535||!RegExp(r'^[A-Za-z0-9_-]{43} The invite is a 256-bit capability, NOT
/// a guessable public room PIN. Send it privately to intended participants.
/// Each packet is AES-GCM authenticated; the session layer rejects replays.
class LanPartyLink extends PartyLink {
  static const maxPacket = 18000;
  final cipher = AesGcm.with256bits();
  SecretKey? key;
  ServerSocket? server;
  final _sockets = <String, _LanPeer>{};
  bool closed = false;
  int serial = 0;

  static bool isLocalAddress(InternetAddress address) {
    if (address.type != InternetAddressType.IPv4) return false;
    final a = address.rawAddress;
    return a[0] == 10 || (a[0] == 172 && a[1] >= 16 && a[1] <= 31) ||
        (a[0] == 192 && a[1] == 168) || (a[0] == 169 && a[1] == 254);
  }

  Future<void> _prepareLan() async {
    if (Platform.isAndroid) {
      await const MethodChannel('com.zzan/nearby').invokeMethod<void>('prepareLan');
    }
  }

  @override
  Future<String> host(String label) async {
    await _prepareLan();
    final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    final addresses = interfaces.expand((i) => i.addresses).where(isLocalAddress).toList();
    if (addresses.isEmpty) throw StateError('no_local_network');
    final token = randomToken(32);
    key = SecretKey(decodeToken(token));
    final listener = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    if (closed) { await listener.close(); throw StateError('closed'); }
    server = listener;
    listener.listen((socket) {
      if (closed || !isLocalAddress(socket.remoteAddress) || _sockets.length >= 15) {
        socket.destroy(); return;
      }
      _attach('lan-${++serial}', socket);
    }, onError: (_) => events.add(const LinkEvent('error', '', 'connection_failed')));
    // Include every valid private address (Wi-Fi/hotspot may use different
    // interfaces). Clients try them until one succeeds; never access WAN IPs.
    return 'ZZAN1:${addresses.map((a) => a.address).join(",")}:${listener.port}:$token';
  }

  @override
  Future<void> join(String invite) async {
    final parsed=LanInvite.parse(invite);
    final port=parsed.port, token=parsed.token, addresses=parsed.addresses;
    await _prepareLan();
    key = SecretKey(token);
    for (final address in addresses) {
      try {
        final socket = await Socket.connect(address, port, timeout: const Duration(seconds: 3));
        if (closed) { socket.destroy(); return; }
        _attach('host', socket);
        return;
      } catch (_) {}
    }
    throw StateError('connection_failed');
  }

  void _attach(String id, Socket socket) {
    socket.setOption(SocketOption.tcpNoDelay, true);
    final peer = _LanPeer(socket);
    _sockets[id] = peer;
    // Serialize decrypt/dispatch: async decryption must not reorder packets.
    socket.listen((data) {
      peer.buffer.addAll(data);
      while (peer.buffer.length >= 4) {
        final header = ByteData.sublistView(Uint8List.fromList(peer.buffer.take(4).toList()));
        final length = header.getUint32(0);
        if (length < 29 || length > maxPacket) { unawaited(disconnect(id)); return; }
        if (peer.buffer.length < length+4) break;
        final frame = Uint8List.fromList(peer.buffer.sublist(4, length+4));
        peer.buffer.removeRange(0,length+4);
        peer.incoming = peer.incoming.then((_) async {
          if (closed || _sockets[id] != peer) return;
          try {
            final clear = await cipher.decrypt(SecretBox(
              frame.sublist(12, frame.length-16),
              nonce: frame.sublist(0,12),
              mac: Mac(frame.sublist(frame.length-16)),
            ), secretKey: key!);
            final decoded = jsonDecode(utf8.decode(clear));
            if (decoded is! Map<String,dynamic>) throw const FormatException('packet');
            events.add(LinkEvent('packet',id,decoded));
          } catch (_) { await disconnect(id); }
        });
      }
    }, onDone: () => _lost(id), onError: (_) => _lost(id), cancelOnError: true);
    events.add(LinkEvent('connected', id));
  }

  @override
  Future<void> send(String peer, Map<String, dynamic> packet) async {
    final p = _sockets[peer];
    if (p == null || closed) return;
    p.outgoing = p.outgoing.then((_) async {
      if (_sockets[peer] != p || closed) return;
      try {
        final box = await cipher.encrypt(utf8.encode(jsonEncode(packet)), secretKey: key!);
        final frame = [...box.nonce, ...box.cipherText, ...box.mac.bytes];
        if (frame.length > maxPacket) throw StateError('packet_too_large');
        final header = ByteData(4)..setUint32(0,frame.length);
        p.socket.add(header.buffer.asUint8List());
        p.socket.add(frame);
        await p.socket.flush();
      } catch (_) { await disconnect(peer); }
    });
    await p.outgoing;
  }

  void _lost(String id) {
    final p = _sockets.remove(id);
    if (p != null) {
      p.socket.destroy();
      if (!closed) events.add(LinkEvent('disconnected', id));
    }
  }

  @override
  Future<void> disconnect(String peer) async => _lost(peer);

  @override
  Future<void> close() async {
    if (closed) return;
    closed = true;
    await server?.close();
    for (final p in _sockets.values) { p.socket.destroy(); }
    _sockets.clear();
    await events.close();
  }
}

class _LanPeer {
  _LanPeer(this.socket);
  final Socket socket;
  final List<int> buffer = [];
  Future<void> incoming = Future.value(), outgoing = Future.value();
}

/// Native Nearby SDK sends only mutually verified connections. A separate
/// channel namespace prevents interference with existing sound/haptics.
class NearbyPartyLink extends PartyLink {
  static const methods = MethodChannel('com.zzan/nearby');
  static const nativeEvents = EventChannel('com.zzan/nearby_events');
  StreamSubscription<dynamic>? subscription;
  bool closed = false;
  Future<void> _listen() async {
    subscription ??= nativeEvents.receiveBroadcastStream().listen((dynamic item) {
      if (closed || item is! Map) return;
      final type = item['type']?.toString() ?? '';
      final peer = item['peer']?.toString() ?? '';
      final data = item['data'];
      if (type == 'packet') {
        try {
          final decoded = jsonDecode(data as String);
          if (decoded is Map<String,dynamic>) events.add(LinkEvent(type,peer,decoded));
        } catch (_) {}
      } else { events.add(LinkEvent(type,peer,data)); }
    }, onError: (Object e) {
      if (!closed) events.add(const LinkEvent('error','','nearby_unavailable'));
    });
  }
  @override
  Future<String> host(String label) async {
    await _listen();
    await methods.invokeMethod<void>('host', {'name':label});
    return label;
  }
  @override
  Future<void> join(String invite) => discover();
  @override
  Future<void> discover() async {
    await _listen();
    await methods.invokeMethod<void>('discover');
  }
  @override
  Future<void> connect(String peer) => methods.invokeMethod<void>('connect',{'peer':peer});
  @override
  Future<void> verify(String peer,bool accept) =>
      methods.invokeMethod<void>('verify',{'peer':peer,'accept':accept});
  @override
  Future<void> send(String peer,Map<String,dynamic> packet) =>
      methods.invokeMethod<void>('send',{'peer':peer,'data':jsonEncode(packet)});
  @override
  Future<void> disconnect(String peer) => methods.invokeMethod<void>('disconnect',{'peer':peer});
  @override
  Future<void> close() async {
    if (closed) return;
    closed=true;
    try { await methods.invokeMethod<void>('close'); } catch (_) {}
    await subscription?.cancel();
    await events.close();
  }
}
).hasMatch(fields[3]))throw const FormatException('invalid_invite');
    final token=decodeToken(fields[3]);
    final addresses=fields[1].split(',').map(InternetAddress.tryParse).toList();
    if(token.length!=32||addresses.isEmpty||addresses.length>8||addresses.any((a)=>a==null||!isLocalAddress(a)))throw const FormatException('invalid_invite');
    return LanInvite(addresses.cast<InternetAddress>(),port,token);
  }
  static bool accepts(String raw){try{parse(raw);return true;}on FormatException{return false;}}
}

/// Encrypted reliable LAN transport. The invite is a 256-bit capability, NOT
/// a guessable public room PIN. Send it privately to intended participants.
/// Each packet is AES-GCM authenticated; the session layer rejects replays.
class LanPartyLink extends PartyLink {
  static const maxPacket = 18000;
  final cipher = AesGcm.with256bits();
  SecretKey? key;
  ServerSocket? server;
  final _sockets = <String, _LanPeer>{};
  bool closed = false;
  int serial = 0;

  static bool isLocalAddress(InternetAddress address) {
    if (address.type != InternetAddressType.IPv4) return false;
    final a = address.rawAddress;
    return a[0] == 10 || (a[0] == 172 && a[1] >= 16 && a[1] <= 31) ||
        (a[0] == 192 && a[1] == 168) || (a[0] == 169 && a[1] == 254);
  }

  Future<void> _prepareLan() async {
    if (Platform.isAndroid) {
      await const MethodChannel('com.zzan/nearby').invokeMethod<void>('prepareLan');
    }
  }

  @override
  Future<String> host(String label) async {
    await _prepareLan();
    final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    final addresses = interfaces.expand((i) => i.addresses).where(isLocalAddress).toList();
    if (addresses.isEmpty) throw StateError('no_local_network');
    final token = randomToken(32);
    key = SecretKey(decodeToken(token));
    final listener = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    if (closed) { await listener.close(); throw StateError('closed'); }
    server = listener;
    listener.listen((socket) {
      if (closed || !isLocalAddress(socket.remoteAddress) || _sockets.length >= 15) {
        socket.destroy(); return;
      }
      _attach('lan-${++serial}', socket);
    }, onError: (_) => events.add(const LinkEvent('error', '', 'connection_failed')));
    // Include every valid private address (Wi-Fi/hotspot may use different
    // interfaces). Clients try them until one succeeds; never access WAN IPs.
    return 'ZZAN1:${addresses.map((a) => a.address).join(",")}:${listener.port}:$token';
  }

  @override
  Future<void> join(String invite) async {
    final parsed=LanInvite.parse(invite);
    final port=parsed.port, token=parsed.token, addresses=parsed.addresses;
    await _prepareLan();
    key = SecretKey(token);
    for (final address in addresses) {
      try {
        final socket = await Socket.connect(address, port, timeout: const Duration(seconds: 3));
        if (closed) { socket.destroy(); return; }
        _attach('host', socket);
        return;
      } catch (_) {}
    }
    throw StateError('connection_failed');
  }

  void _attach(String id, Socket socket) {
    socket.setOption(SocketOption.tcpNoDelay, true);
    final peer = _LanPeer(socket);
    _sockets[id] = peer;
    // Serialize decrypt/dispatch: async decryption must not reorder packets.
    socket.listen((data) {
      peer.buffer.addAll(data);
      while (peer.buffer.length >= 4) {
        final header = ByteData.sublistView(Uint8List.fromList(peer.buffer.take(4).toList()));
        final length = header.getUint32(0);
        if (length < 29 || length > maxPacket) { unawaited(disconnect(id)); return; }
        if (peer.buffer.length < length+4) break;
        final frame = Uint8List.fromList(peer.buffer.sublist(4, length+4));
        peer.buffer.removeRange(0,length+4);
        peer.incoming = peer.incoming.then((_) async {
          if (closed || _sockets[id] != peer) return;
          try {
            final clear = await cipher.decrypt(SecretBox(
              frame.sublist(12, frame.length-16),
              nonce: frame.sublist(0,12),
              mac: Mac(frame.sublist(frame.length-16)),
            ), secretKey: key!);
            final decoded = jsonDecode(utf8.decode(clear));
            if (decoded is! Map<String,dynamic>) throw const FormatException('packet');
            events.add(LinkEvent('packet',id,decoded));
          } catch (_) { await disconnect(id); }
        });
      }
    }, onDone: () => _lost(id), onError: (_) => _lost(id), cancelOnError: true);
    events.add(LinkEvent('connected', id));
  }

  @override
  Future<void> send(String peer, Map<String, dynamic> packet) async {
    final p = _sockets[peer];
    if (p == null || closed) return;
    p.outgoing = p.outgoing.then((_) async {
      if (_sockets[peer] != p || closed) return;
      try {
        final box = await cipher.encrypt(utf8.encode(jsonEncode(packet)), secretKey: key!);
        final frame = [...box.nonce, ...box.cipherText, ...box.mac.bytes];
        if (frame.length > maxPacket) throw StateError('packet_too_large');
        final header = ByteData(4)..setUint32(0,frame.length);
        p.socket.add(header.buffer.asUint8List());
        p.socket.add(frame);
        await p.socket.flush();
      } catch (_) { await disconnect(peer); }
    });
    await p.outgoing;
  }

  void _lost(String id) {
    final p = _sockets.remove(id);
    if (p != null) {
      p.socket.destroy();
      if (!closed) events.add(LinkEvent('disconnected', id));
    }
  }

  @override
  Future<void> disconnect(String peer) async => _lost(peer);

  @override
  Future<void> close() async {
    if (closed) return;
    closed = true;
    await server?.close();
    for (final p in _sockets.values) { p.socket.destroy(); }
    _sockets.clear();
    await events.close();
  }
}

class _LanPeer {
  _LanPeer(this.socket);
  final Socket socket;
  final List<int> buffer = [];
  Future<void> incoming = Future.value(), outgoing = Future.value();
}

/// Native Nearby SDK sends only mutually verified connections. A separate
/// channel namespace prevents interference with existing sound/haptics.
class NearbyPartyLink extends PartyLink {
  static const methods = MethodChannel('com.zzan/nearby');
  static const nativeEvents = EventChannel('com.zzan/nearby_events');
  StreamSubscription<dynamic>? subscription;
  bool closed = false;
  Future<void> _listen() async {
    subscription ??= nativeEvents.receiveBroadcastStream().listen((dynamic item) {
      if (closed || item is! Map) return;
      final type = item['type']?.toString() ?? '';
      final peer = item['peer']?.toString() ?? '';
      final data = item['data'];
      if (type == 'packet') {
        try {
          final decoded = jsonDecode(data as String);
          if (decoded is Map<String,dynamic>) events.add(LinkEvent(type,peer,decoded));
        } catch (_) {}
      } else { events.add(LinkEvent(type,peer,data)); }
    }, onError: (Object e) {
      if (!closed) events.add(const LinkEvent('error','','nearby_unavailable'));
    });
  }
  @override
  Future<String> host(String label) async {
    await _listen();
    await methods.invokeMethod<void>('host', {'name':label});
    return label;
  }
  @override
  Future<void> join(String invite) => discover();
  @override
  Future<void> discover() async {
    await _listen();
    await methods.invokeMethod<void>('discover');
  }
  @override
  Future<void> connect(String peer) => methods.invokeMethod<void>('connect',{'peer':peer});
  @override
  Future<void> verify(String peer,bool accept) =>
      methods.invokeMethod<void>('verify',{'peer':peer,'accept':accept});
  @override
  Future<void> send(String peer,Map<String,dynamic> packet) =>
      methods.invokeMethod<void>('send',{'peer':peer,'data':jsonEncode(packet)});
  @override
  Future<void> disconnect(String peer) => methods.invokeMethod<void>('disconnect',{'peer':peer});
  @override
  Future<void> close() async {
    if (closed) return;
    closed=true;
    try { await methods.invokeMethod<void>('close'); } catch (_) {}
    await subscription?.cancel();
    await events.close();
  }
}
