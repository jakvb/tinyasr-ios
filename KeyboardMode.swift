import AVFoundation
import SwiftUI

@MainActor
final class KeyboardMode: ObservableObject {
  @Published var active = false
  @Published var note = ""
  let gate = Gate()
  var timer: Timer?
  var engine: AVAudioEngine?
  var decoder: Decoder?
  var limit = SessionLimit(alwaysReady: false)
  var paused = false
  var current = ""
  var language = ""
  // A short-lived heartbeat lets the extension distinguish idle from unavailable.
  var lastBeacon = Date.distantPast
  var resultExpiry = Date.distantPast
  var finishing = false
  var generation = UUID()
  func begin(_ lang: String, alwaysReady: Bool) async {
    guard !active else { return }
    generation = UUID()
    let token = generation
    active = true
    note = "Preparing keyboard…"
    guard await AVAudioApplication.requestRecordPermission() else {
      end("Allow microphone access in Settings.")
      return
    }
    do {
      let recognizer = try await Task.detached(priority: .userInitiated) { try Decoder(lang) }.value
      guard token == generation else { return }
      guard UIApplication.shared.applicationState == .active else {
        end()
        return
      }
      let a = AVAudioSession.sharedInstance()
      try a.setCategory(
        .playAndRecord, mode: .measurement, options: [.mixWithOthers, .defaultToSpeaker])
      try a.setActive(true)
      let audioEngine = AVAudioEngine()
      let node = audioEngine.inputNode
      let inputFormat = node.outputFormat(forBus: 0)
      guard inputFormat.channelCount > 0, inputFormat.sampleRate > 0, !inputFormat.isInterleaved,
        inputFormat.commonFormat == .pcmFormatFloat32,
        let mono = AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1),
        let converter = AVAudioConverter(from: inputFormat, to: mono)
      else { throw Failure(message: "Microphone unavailable.") }
      engine = audioEngine
      decoder = recognizer
      language = lang
      node.installTap(onBus: 0, bufferSize: 2048, format: inputFormat) { [gate] buffer, _ in
        guard gate.open(), buffer.frameLength > 0,
          let copy = AVAudioPCMBuffer(pcmFormat: inputFormat, frameCapacity: buffer.frameLength),
          let source = buffer.floatChannelData, let destination = copy.floatChannelData
        else { return }
        copy.frameLength = buffer.frameLength
        for c in 0..<Int(inputFormat.channelCount) {
          destination[c].update(from: source[c], count: Int(copy.frameLength))
        }
        recognizer.queue.async { _ = recognizer.push(copy, converter, boost: true) }
      }
      try audioEngine.start()
      limit = SessionLimit(alwaysReady: alwaysReady)
      paused = false
      lastBeacon = .distantPast
      for k in ["cmd", "result", "state", "pulse"] { Box.clear(k) }
      timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
        Task { @MainActor in self?.tick() }
      }
      tick()
    } catch { end(error.localizedDescription) }
  }

  func end(_ message: String = "") {
    guard active else { return }
    generation = UUID()
    timer?.invalidate()
    timer = nil
    gate.set(false)
    engine?.stop()
    engine?.inputNode.removeTap(onBus: 0)
    engine = nil
    decoder = nil
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    for k in ["cmd", "result", "state", "pulse"] { Box.clear(k) }
    current = ""
    active = false
    finishing = false
    note = message
  }

  func tick() {
    let remaining = limit.remaining()
    guard let recognizer = decoder, engine?.isRunning == true, remaining != 0 else {
      end("Keyboard session ended.")
      return
    }
    guard UIApplication.shared.isProtectedDataAvailable else {
      gate.set(false)
      if remaining != nil || !current.isEmpty {
        end("Keyboard session ended.")
      } else {
        paused = true
      }
      return
    }
    if paused {
      paused = false
      lastBeacon = .distantPast
      for key in ["cmd", "result", "pulse"] { Box.clear(key) }
    }
    if resultExpiry < Date(), resultExpiry != .distantPast {
      Box.clear("result")
      resultExpiry = .distantPast
    }
    if Date().timeIntervalSince(lastBeacon) > 0.8 {
      lastBeacon = Date()
      guard Box.put("state", Packet(current, language)) else {
        end("Keyboard sharing unavailable.")
        return
      }
      note =
        (current.isEmpty ? "Keyboard ready" : "Dictating")
        + (remaining.map { " · \($0)s left" } ?? " · Always Ready")
    }
    let cmd = Box.get("cmd")
    if cmd != nil { Box.clear("cmd") }
    guard !finishing else { return }
    if current.isEmpty {
      if let c = cmd, c.fresh(2), c.value == "start" {
        current = c.id
        gate.set(true)
        lastBeacon = .distantPast
        Box.put("state", Packet(current, language))
      }
      return
    }
    let pulse = Box.get("pulse")
    let submit = cmd?.id == current && cmd?.value == "stop"
    if submit || (cmd?.id == current && cmd?.value == "cancel") || pulse?.id != current
      || pulse?.fresh(3) != true
    {
      gate.set(false)
      finishing = true
      let id = current
      let token = generation
      recognizer.resetSession(language: language, submit: submit) { text, ready in
        guard token == self.generation else { return }
        guard ready else {
          self.end("Restart keyboard mode.")
          return
        }
        if submit {
          Box.put("result", Packet(id, text))
          self.resultExpiry = Date().addingTimeInterval(12)
        }
        self.current = ""
        self.finishing = false
        self.lastBeacon = .distantPast
      }
    }
  }
}
