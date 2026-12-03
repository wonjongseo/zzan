import Flutter
import UIKit
import CoreHaptics
import AVFoundation
import StoreKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var nearbyBridge: NearbyBridge?
  private let narrator = AVSpeechSynthesizer()
  private var feedbackEngine: CHHapticEngine?
  private var feedbackPlayer: CHHapticPatternPlayer?
  private var effectPlayers: [String: [AVAudioPlayer]] = [:]
  private var partyMusic: AVAudioPlayer?
  private var musicTrack: String?
  private var audioConfigured = false
  private let effects = Set([
    "tap", "tick", "impact", "correct", "wrong", "countdown", "heartbeat", "reveal", "finish", "celebration",
    "tap_alt", "tick_alt", "impact_alt", "correct_alt", "wrong_alt", "reveal_alt", "celebration_alt",
    "clap", "ratchet", "flick", "land", "dice", "spin", "card", "pour", "splash", "bomb", "shake", "hit", "ready"
  ] + (0..<9).map { "note\($0)" })
  private let tracks = Set(["party_retro", "party_arcade", "party_groove", "party_mystery", "party_chill"])
  private let selection = UISelectionFeedbackGenerator()
  private let light = UIImpactFeedbackGenerator(style: .light)
  private let heavy = UIImpactFeedbackGenerator(style: .heavy)
  private let notification = UINotificationFeedbackGenerator()

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    nearbyBridge = NearbyBridge(messenger: engineBridge.applicationRegistrar.messenger())
    let support = FlutterMethodChannel(
      name: "com.zzan/support",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    support.setMethodCallHandler { call, result in
      guard call.method == "openEmail" else { result(FlutterMethodNotImplemented); return }
      guard let value = call.arguments as? String,
            let url = URL(string: value), url.scheme == "mailto",
            url.absoluteString.hasPrefix("mailto:visionwill3322@gmail.com?") else {
        result(false); return
      }
      DispatchQueue.main.async {
        UIApplication.shared.open(url, options: [:]) { opened in result(opened) }
      }
    }
    let purchase = FlutterMethodChannel(name: "com.zzan/purchase", binaryMessenger: engineBridge.applicationRegistrar.messenger())
    purchase.setMethodCallHandler { call, result in
      guard call.method == "verifyEntitlement" else { result(FlutterMethodNotImplemented); return }
      guard let product = call.arguments as? String, product == "zzan_remove_ads" else { result(false); return }
      Task { @MainActor in
        for await item in StoreKit.Transaction.currentEntitlements {
          if case .verified(let transaction) = item, transaction.productID == product, transaction.revocationDate == nil, !transaction.isUpgraded {
            result(true); return
          }
        }
        result(false)
      }
    }
    let channel = FlutterMethodChannel(
      name: "com.zzan/feedback",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { result(false); return }
      let args = call.arguments as? [String: Any] ?? [:]
      let kind = args["kind"] as? String ?? "tap"
      switch call.method {
      case "prepare":
        self.prepareFeedback()
        result(true)
      case "play":
        let strength = Float(min(1, max(0, args["strength"] as? Double ?? 1)))
        result(self.play(kind, strength: strength))
      case "sound":
        let volume = Float(min(1, max(0, args["volume"] as? Double ?? 0.75)))
        let sample = args["sample"] as? String ?? kind
        result(self.sound(self.effects.contains(sample) ? sample : kind, volume: volume))
      case "music":
        let enabled = args["enabled"] as? Bool ?? false
        let volume = Float(min(1, max(0, args["volume"] as? Double ?? 0.35)))
        let track = args["track"] as? String ?? "party_retro"
        result(self.music(enabled, volume: volume, track: track))
      case "speak":
        let locale = args["locale"] as? String ?? "ko-KR"
        let text = args["text"] as? String ?? ""
        result(self.speakTutorial(text, locale: locale))
      case "stopSpeech":
        self.narrator.stopSpeaking(at: .immediate)
        result(true)
      case "stopSounds":
        self.stopSounds()
        result(true)
      case "stopHaptics":
        self.stopHaptics()
        result(true)
      case "stop":
        self.stopFeedback()
        result(true)
      default: result(FlutterMethodNotImplemented)
      }
    }
    NotificationCenter.default.addObserver(
      self, selector: #selector(stopFeedback),
      name: UIApplication.willResignActiveNotification, object: nil
    )
    NotificationCenter.default.addObserver(
      self, selector: #selector(audioInterrupted(_:)),
      name: AVAudioSession.interruptionNotification, object: nil
    )
  }

  private func speakTutorial(_ text: String, locale: String) -> Bool {
    guard ["ko-KR", "ja-JP", "en-US"].contains(locale), !text.isEmpty,
          let voice = AVSpeechSynthesisVoice(language: locale), activateAudio() else { return false }
    narrator.stopSpeaking(at: .immediate)
    let utterance = AVSpeechUtterance(string: text)
    utterance.voice = voice
    utterance.rate = AVSpeechUtteranceDefaultSpeechRate
    narrator.speak(utterance)
    return true
  }

  private func prepareFeedback() {
    selection.prepare()
    light.prepare()
    heavy.prepare()
    notification.prepare()
    _ = setupHaptics()
    // Loading bundled WAVs does not activate the audio session.
    for effect in effects {
      if effectPlayers[effect] == nil, let player = loadAudio(effect) {
        effectPlayers[effect] = [player]
      }
    }
  }

  private func loadAudio(_ name: String, extension ext: String = "wav") -> AVAudioPlayer? {
    let key = FlutterDartProject.lookupKey(forAsset: "assets/audio/\(name).\(ext)")
    guard let path = Bundle.main.path(forResource: key, ofType: nil) else { return nil }
    guard let player = try? AVAudioPlayer(contentsOf: URL(fileURLWithPath: path)) else { return nil }
    player.prepareToPlay()
    return player
  }

  private func activateAudio() -> Bool {
    if audioConfigured { return true }
    do {
      // Game audio is an explicit app setting. Playback works in iOS silent
      // mode and mixes with music from other apps; app mute still wins.
      try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [.mixWithOthers])
      try AVAudioSession.sharedInstance().setActive(true)
      audioConfigured = true
      return true
    } catch {
      return false
    }
  }

  private func sound(_ kind: String, volume: Float) -> Bool {
    guard effects.contains(kind) else { return false }
    if volume <= 0 { return true }
    guard UIApplication.shared.applicationState == .active, activateAudio() else { return false }
    var voices = effectPlayers[kind] ?? []
    var available = voices.first(where: { !$0.isPlaying })
    if available == nil && voices.count < 3, let player = loadAudio(kind) {
      voices.append(player)
      effectPlayers[kind] = voices
      available = player
    }
    guard let player = available ?? voices.first else { return false }
    player.currentTime = 0
    player.volume = volume
    return player.play()
  }

  private func music(_ enabled: Bool, volume: Float, track: String = "party_retro") -> Bool {
    if !enabled {
      partyMusic?.stop()
      partyMusic?.currentTime = 0
      return true
    }
    guard UIApplication.shared.applicationState == .active, activateAudio() else { return false }
    let selected = tracks.contains(track) ? track : "party_retro"
    if partyMusic == nil || musicTrack != selected {
      partyMusic?.stop()
      partyMusic = loadAudio(selected, extension: "m4a") ?? loadAudio("party")
      musicTrack = selected
    }
    guard let player = partyMusic else { return false }
    player.numberOfLoops = -1
    player.volume = volume
    return player.isPlaying || player.play()
  }

  private func stopSounds() {
    for voices in effectPlayers.values {
      for player in voices { player.stop(); player.currentTime = 0 }
    }
  }

  @objc private func audioInterrupted(_ note: Notification) {
    if let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
       raw == AVAudioSession.InterruptionType.began.rawValue {
      stopFeedback()
    }
  }

  @objc private func stopFeedback() {
    narrator.stopSpeaking(at: .immediate)
    stopSounds()
    _ = music(false, volume: 0)
    stopHaptics()
    if audioConfigured {
      try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
      audioConfigured = false
    }
  }

  private func stopHaptics() {
    try? feedbackPlayer?.stop(atTime: CHHapticTimeImmediate)
    feedbackPlayer = nil
    feedbackEngine?.stop(completionHandler: nil)
    feedbackEngine = nil
  }

  private func setupHaptics() -> Bool {
    guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return false }
    if feedbackEngine != nil { return true }
    do {
      let engine = try CHHapticEngine()
      engine.isAutoShutdownEnabled = true
      engine.playsHapticsOnly = true
      engine.resetHandler = { [weak self, weak engine] in
        DispatchQueue.main.async {
          if self?.feedbackEngine === engine { self?.feedbackEngine = nil }
        }
      }
      engine.stoppedHandler = { [weak self, weak engine] _ in
        DispatchQueue.main.async {
          if self?.feedbackEngine === engine { self?.feedbackEngine = nil }
        }
      }
      try engine.start()
      feedbackEngine = engine
      return true
    } catch { return false }
  }

  private func fallbackHaptic(_ kind: String, strength: Float) {
    switch kind {
    case "tap", "tick": light.impactOccurred(intensity: CGFloat(strength)); light.prepare()
    case "correct", "celebration": notification.notificationOccurred(.success); notification.prepare()
    case "wrong": notification.notificationOccurred(.error); notification.prepare()
    case "finish", "impact": heavy.impactOccurred(intensity: CGFloat(strength)); heavy.prepare()
    default: selection.selectionChanged(); selection.prepare()
    }
  }

  private func play(_ kind: String, strength: Float) -> Bool {
    if strength == 0 { return true }
    guard UIApplication.shared.applicationState == .active else { return true }
    if kind == "tap" || kind == "tick" {
      fallbackHaptic(kind, strength: strength)
      return true
    }
    guard setupHaptics(), let engine = feedbackEngine else {
      fallbackHaptic(kind, strength: strength)
      return true
    }
    let points: [(Double, Float, Float)]
    switch kind {
    case "impact": points = [(0, 0.92, 0.65)]
    case "correct": points = [(0, 0.45, 0.5), (0.075, 0.85, 0.8)]
    case "wrong": points = [(0, 0.95, 0.2), (0.13, 0.65, 0.25)]
    case "countdown": points = [(0, 0.7, 0.65)]
    case "heartbeat": points = [(0, 0.7, 0.15), (0.125, 0.45, 0.1)]
    case "reveal": points = [(0, 0.35, 0.8), (0.065, 0.9, 0.6)]
    case "finish": points = [(0, 1.0, 0.35), (0.15, 0.65, 0.25)]
    case "celebration": points = [(0, 0.45, 0.55), (0.075, 0.7, 0.7), (0.17, 1.0, 0.9)]
    default: points = [(0, 0.4, 0.75)]
    }
    do {
      try engine.start()
      try? feedbackPlayer?.stop(atTime: CHHapticTimeImmediate)
      let events = points.map { point in
        CHHapticEvent(eventType: .hapticTransient, parameters: [
          CHHapticEventParameter(parameterID: .hapticIntensity, value: point.1 * strength),
          CHHapticEventParameter(parameterID: .hapticSharpness, value: point.2)
        ], relativeTime: point.0)
      }
      feedbackPlayer = try engine.makePlayer(with: CHHapticPattern(events: events, parameters: []))
      try feedbackPlayer?.start(atTime: CHHapticTimeImmediate)
      return true
    } catch {
      stopHaptics()
      fallbackHaptic(kind, strength: strength)
      return true
    }
  }
}
