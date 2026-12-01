import Flutter
import UIKit
import CoreHaptics

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var feedbackEngine: CHHapticEngine?
  private var feedbackPlayer: CHHapticPatternPlayer?

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "com.zzan/feedback",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else { result(false); return }
      switch call.method {
      case "play":
        let args = call.arguments as? [String: Any] ?? [:]
        let strength = min(1, max(0, args["strength"] as? Double ?? 1))
        result(self.play(args["kind"] as? String ?? "tap", strength: Float(strength)))
      case "stop":
        self.stopHaptics()
        result(nil)
      default: result(FlutterMethodNotImplemented)
      }
    }
    NotificationCenter.default.addObserver(
      self, selector: #selector(stopHaptics),
      name: UIApplication.willResignActiveNotification, object: nil
    )
  }

  @objc private func stopHaptics() {
    try? feedbackPlayer?.stop(atTime: CHHapticTimeImmediate)
    feedbackPlayer = nil
    feedbackEngine?.stop(completionHandler: nil)
    feedbackEngine = nil
  }

  private func play(_ kind: String, strength: Float) -> Bool {
    if strength == 0 { return true }
    guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else {
      let generator = UIImpactFeedbackGenerator(style: kind == "finish" || kind == "wrong" ? .heavy : .light)
      generator.impactOccurred(intensity: CGFloat(strength))
      return true
    }
    let points: [(Double, Float, Float)]
    switch kind {
    case "tick": points = [(0, 0.22, 0.8)]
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
      if feedbackEngine == nil {
        feedbackEngine = try CHHapticEngine()
        feedbackEngine?.isAutoShutdownEnabled = true
      }
      guard let engine = feedbackEngine else { return false }
      try engine.start()
      try? feedbackPlayer?.stop(atTime: CHHapticTimeImmediate)
      let events = points.map { point in
        CHHapticEvent(eventType: .hapticTransient, parameters: [
          CHHapticEventParameter(parameterID: .hapticIntensity, value: point.1 * strength),
          CHHapticEventParameter(parameterID: .hapticSharpness, value: point.2)
        ], relativeTime: point.0)
      }
      let pattern = try CHHapticPattern(events: events, parameters: [])
      feedbackPlayer = try engine.makePlayer(with: pattern)
      try feedbackPlayer?.start(atTime: CHHapticTimeImmediate)
      return true
    } catch {
      stopHaptics()
      return false
    }
  }
}
