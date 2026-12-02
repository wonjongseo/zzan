import Flutter
import Foundation
import NearbyConnections

/// Native Google Nearby bridge. Only local radio/LAN media are selected.
/// User confirmation is required on BOTH phones before a connection is trusted.
final class NearbyBridge: NSObject, FlutterStreamHandler, AdvertiserDelegate, DiscovererDelegate, ConnectionManagerDelegate {
  private let manager = ConnectionManager(serviceID: "com.zzan.zzan.party.v1", strategy: .star)
  private lazy var advertiser = Advertiser(connectionManager: manager)
  private lazy var discoverer = Discoverer(connectionManager: manager)
  private let mediums: Set<Medium> = [.bluetooth, .ble, .wifiLAN]
  private var sink: FlutterEventSink?
  private var active = false
  private var peers = Set<EndpointID>()
  private var requests = Set<EndpointID>()
  private var verified = Set<EndpointID>()
  private var approvals: [EndpointID: (Bool) -> Void] = [:]
  private var methodChannel: FlutterMethodChannel?
  private var eventChannel: FlutterEventChannel?

  init(messenger: FlutterBinaryMessenger) {
    super.init()
    manager.delegate = self
    advertiser.delegate = self
    discoverer.delegate = self
    methodChannel = FlutterMethodChannel(name: "com.zzan/nearby", binaryMessenger: messenger)
    eventChannel = FlutterEventChannel(name: "com.zzan/nearby_events", binaryMessenger: messenger)
    eventChannel?.setStreamHandler(self)
    methodChannel?.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { result(FlutterError(code: "closed", message: nil, details: nil)); return }
      let args = call.arguments as? [String: Any] ?? [:]
      let peer = args["peer"] as? String ?? ""
      let finish: (Error?) -> Void = { err in
        DispatchQueue.main.async {
          if let err = err { result(FlutterError(code: "connection_failed", message: err.localizedDescription, details: nil)) }
          else { result(nil) }
        }
      }
      switch call.method {
      case "host":
        active = true
        advertiser.startAdvertising(using: Data((args["name"] as? String ?? "ZZAN").prefix(28).utf8), mediums: mediums, completionHandler: finish)
      case "discover":
        active = true
        discoverer.stopDiscovery { _ in
          self.discoverer.startDiscovery(mediums: self.mediums, completionHandler: finish)
        }
      case "connect":
        guard active && !peer.isEmpty else { result(FlutterError(code: "invalid_peer", message: nil, details: nil)); return }
        requests.insert(peer)
        discoverer.requestConnection(to: peer, using: Data("ZZAN".utf8), mediums: mediums, completionHandler: finish)
      case "verify":
        guard let callback = approvals.removeValue(forKey: peer) else { result(FlutterError(code: "invalid_peer", message: nil, details: nil)); return }
        let allow = args["accept"] as? Bool == true
        if allow { verified.insert(peer) }
        callback(allow)
        result(nil)
      case "send":
        guard peers.contains(peer), let data = (args["data"] as? String)?.data(using: .utf8), data.count <= 18000 else {
          result(FlutterError(code: "invalid_payload", message: nil, details: nil)); return
        }
        _ = manager.send(data, to: [peer], completionHandler: finish)
      case "disconnect":
        forget(peer); manager.disconnect(from: peer); emit("disconnected", peer); result(nil)
      case "close":
        close(); result(nil)
      default: result(FlutterMethodNotImplemented)
      }
    }
  }
  private func emit(_ type: String, _ peer: String, _ data: Any? = nil) {
    guard active || type == "error" else { return }
    sink?(["type": type, "peer": peer, "data": data ?? NSNull()])
  }
  private func forget(_ endpoint: EndpointID) {
    approvals.removeValue(forKey: endpoint)?(false)
    requests.remove(endpoint); verified.remove(endpoint); peers.remove(endpoint)
  }
  func close() {
    active = false
    advertiser.stopAdvertising(); discoverer.stopDiscovery()
    let all = peers.union(requests).union(approvals.keys)
    for peer in all { forget(peer); manager.disconnect(from: peer) }
    peers.removeAll(); requests.removeAll(); verified.removeAll(); approvals.removeAll()
  }
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events; return nil
  }
  func onCancel(withArguments arguments: Any?) -> FlutterError? { close(); sink = nil; return nil }
  func advertiser(_ advertiser: Advertiser, didReceiveConnectionRequestFrom endpointID: EndpointID,
                  with context: Data, connectionRequestHandler: @escaping (Bool) -> Void) {
    guard active && requests.count + peers.count < 14 else { connectionRequestHandler(false); return }
    requests.insert(endpointID)
    connectionRequestHandler(true) // transport handshake only; pairing still needs approval below
  }
  func discoverer(_ discoverer: Discoverer, didFind endpointID: EndpointID, with context: Data) {
    emit("found", endpointID, String(data: context, encoding: .utf8) ?? "ZZAN")
  }
  func discoverer(_ discoverer: Discoverer, didLose endpointID: EndpointID) { emit("lost", endpointID) }
  func connectionManager(_ connectionManager: ConnectionManager, didReceive verificationCode: String,
                         from endpointID: EndpointID, verificationHandler: @escaping (Bool) -> Void) {
    guard active else { verificationHandler(false); return }
    approvals[endpointID] = verificationHandler
    emit("verify", endpointID, verificationCode)
    DispatchQueue.main.asyncAfter(deadline: .now()+30) { [weak self] in
      if let handler = self?.approvals.removeValue(forKey: endpointID) { handler(false) }
    }
  }
  func connectionManager(_ connectionManager: ConnectionManager, didReceive data: Data, withID payloadID: PayloadID,
                         from endpointID: EndpointID) {
    guard peers.contains(endpointID), data.count <= 18000, let json = String(data: data, encoding: .utf8) else { return }
    emit("packet", endpointID, json)
  }
  func connectionManager(_ connectionManager: ConnectionManager, didReceive stream: InputStream,
                         withID payloadID: PayloadID, from endpointID: EndpointID, cancellationToken token: CancellationToken) { token.cancel() }
  func connectionManager(_ connectionManager: ConnectionManager, didStartReceivingResourceWithID payloadID: PayloadID,
                         from endpointID: EndpointID, at localURL: URL, withName name: String,
                         cancellationToken token: CancellationToken) { token.cancel() }
  func connectionManager(_ connectionManager: ConnectionManager, didReceiveTransferUpdate update: TransferUpdate,
                         from endpointID: EndpointID, forPayload payloadID: PayloadID) {}
  func connectionManager(_ connectionManager: ConnectionManager, didChangeTo state: ConnectionState, for endpointID: EndpointID) {
    switch state {
    case .connected:
      guard active && verified.contains(endpointID) else { manager.disconnect(from: endpointID); return }
      requests.remove(endpointID); peers.insert(endpointID); discoverer.stopDiscovery()
      emit("connected", endpointID)
    case .connecting: break
    case .disconnected, .rejected: forget(endpointID); emit("disconnected", endpointID)
    }
  }
}
