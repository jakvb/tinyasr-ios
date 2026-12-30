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
  @Published var text = ""
  @Published var ready = false
  @Published var recording = false
  @Published var finishing = false
  var prefix = ""
  var paused = false
  @Published var current = ""
  var language = ""
  // A short-lived heartbeat lets the extension distinguish idle from unavailable.
  var lastBeacon = Date.distantPast
  var resultExpiry = Date.distantPast
  var generation = UUID()
  private var lastPreview = ""
  private var lostSince: Date?
  private var restart: Task<Void, Never>?
  private var interrupted = false
  private var enabled = false

  func suspendForInterruption() {
    interrupted = true
    restart?.cancel()
    end("Mic interrupted.")
  }

  func interruptionEnded(resume: Bool) {
    interrupted = false
    if resume { recover() }
  }

  func disable() {
    enabled = false
    interrupted = false
    restart?.cancel()
    end("Mic paused")
    Box.put("state", Packet("paused", ""))
  }

  func recover() {
    guard enabled, !interrupted, !language.isEmpty else { return }
    restart?.cancel()
    restart = Task { @MainActor [weak self] in
      for delay in [200, 700, 1800, 4000] {
        try? await Task.sleep(nanoseconds: UInt64(delay) * 1_000_000)
        guard let self, !Task.isCancelled, self.enabled, !self.interrupted else { return }
        if self.active {
          if self.ready && self.engine?.isRunning != true { self.end() } else { return }
        }
        await self.begin(self.language, recovering: true)
        if self.ready { return }
      }
    }
  }

  func begin(_ lang: String, recovering: Bool = false) async {
    if !recovering {
      enabled = true
      interrupted = false
      restart?.cancel()
      if ready && engine?.isRunning != true { end() }
    }
    guard enabled, !interrupted else { return }
    language = lang
    guard !active else { return }
    generation = UUID()
    let token = generation
    active = true
    note = "Connecting…"
    let granted = await AVAudioApplication.requestRecordPermission()
    guard token == generation else { return }
    guard granted else {
      end("Allow microphone access in Settings.")
      return
    }
    let entry = TinyLanguageCatalog.language(lang)
    if !ModelStore.isInstalled(entry.pack) {
      note = "Downloading \(entry.englishName) (\(entry.sizeText))…"
      do {
        _ = try await ModelStore.shared.ensure(entry.pack)
      } catch {
        guard token == generation else { return }
        end("Download failed: \(error.localizedDescription)")
        return
      }
      guard token == generation else { return }
      note = "Connecting…"
    }
    let modelPath = ModelStore.modelURL(forPack: entry.pack).path
    do {
      guard recovering || UIApplication.shared.applicationState == .active else {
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
      language = lang
      let target = DecoderTarget()
      let local = localGate
      node.installTap(onBus: 0, bufferSize: 2048, format: inputFormat) {
        [gate, weak self] buffer, _ in
        guard gate.open(), let recognizer = target.get(), buffer.frameLength > 0,
          let copy = AVAudioPCMBuffer(pcmFormat: inputFormat, frameCapacity: buffer.frameLength),
          let source = buffer.floatChannelData, let destination = copy.floatChannelData
        else { return }
        copy.frameLength = buffer.frameLength
        for c in 0..<Int(inputFormat.channelCount) {
          destination[c].update(from: source[c], count: Int(copy.frameLength))
        }
        let showPreview = local.open()
        recognizer.queue.async { [weak self] in
          let partial = recognizer.push(copy, converter, boost: !showPreview)
          guard let partial else { return }
          DispatchQueue.main.async { [weak self] in
            guard let self, self.decoder === recognizer, !self.finishing else { return }
            if showPreview && self.recording {
              self.text = self.prefix + partial
            } else if !showPreview && !self.current.isEmpty && !partial.isEmpty
              && self.lastPreview != partial
            {
              if Box.put("preview", Packet(self.current, partial)) { self.lastPreview = partial }
            }
          }
        }
      }
      // Activate while the app is foregrounded, before model loading can outlast an app switch.
      try audioEngine.start()
      let path = modelPath
      let languageCode = lang
      let recognizer = try await Task.detached(priority: .userInitiated) {
        try Decoder(languageCode, modelPath: path)
      }.value
      guard token == generation else { return }
      guard audioEngine.isRunning else {
        end("Mic interrupted.")
        recover()
        return
      }
      target.set(recognizer)
      decoder = recognizer
      ready = true
      paused = false
      lostSince = nil
      lastBeacon = .distantPast
      for k in ["cmd", "result", "state", "pulse", "preview"] { Box.clear(k) }
      timer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
        Task { @MainActor in self?.tick() }
      }
      tick()
    } catch { if token == generation { end(error.localizedDescription) } }
  }

  let localGate = Gate()
  func startNote() {
    guard ready, current.isEmpty, !finishing, !recording else { return }
    prefix = text.isEmpty ? "" : text + "\n"
    recording = true
    localGate.set(true)
    gate.set(true)
  }
  func stopNote() {
    guard recording, let recognizer = decoder else { return }
    gate.set(false)
    localGate.set(false)
    recording = false
    finishing = true
    let token = generation
    recognizer.resetSession(language: language, submit: true) { result, ok in
      guard token == self.generation else { return }
      self.text = (self.prefix + result).trimmingCharacters(in: .whitespacesAndNewlines)
      self.finishing = false
      if !ok { self.end("Tap to reconnect.") }
    }
  }
  func end(_ message: String = "") {
    guard active else { return }
    generation = UUID()
    timer?.invalidate()
    timer = nil
    gate.set(false)
    localGate.set(false)
    recording = false
    ready = false
    engine?.stop()
    engine?.inputNode.removeTap(onBus: 0)
    engine = nil
    decoder = nil
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    for k in ["cmd", "result", "state", "pulse", "preview"] { Box.clear(k) }
    current = ""
    active = false
    finishing = false
    note = message
  }

  func tick() {
    guard let recognizer = decoder, engine?.isRunning == true else {
      end("Mic disconnected.")
      recover()
      return
    }
    guard UIApplication.shared.isProtectedDataAvailable else {
      gate.set(false)
      if recording || !current.isEmpty {
        end("Mic disconnected.")
        recover()
      } else {
        paused = true
      }
      return
    }
    if paused {
      paused = false
      lostSince = nil
      lastBeacon = .distantPast
      for key in ["cmd", "result", "pulse", "preview"] { Box.clear(key) }
    }
    if resultExpiry < Date(), resultExpiry != .distantPast {
      Box.clear("result")
      resultExpiry = .distantPast
    }
    if Date().timeIntervalSince(lastBeacon) > 0.8 {
      lastBeacon = Date()
      guard Box.put("state", Packet(current, language)) else {
        if lostSince == nil { lostSince = Date() }
        lastBeacon = .distantPast
        if let lostSince, Date().timeIntervalSince(lostSince) > 3 {
          end("Keyboard unavailable.")
          recover()
        }
        return
      }
      lostSince = nil
      note = "Ready"
    }
    if recording { return }
    let cmd = Box.get("cmd")
    if cmd != nil { Box.clear("cmd") }
    guard !finishing else { return }
    if current.isEmpty {
      if let c = cmd, c.fresh(2), c.value == "start" {
        Box.clear("preview")
        lastPreview = ""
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
      let fallback = lastPreview
      recognizer.resetSession(language: language, submit: submit) { text, ready in
        guard token == self.generation else { return }
        guard ready else {
          self.end("Tap to reconnect.")
          return
        }
        Box.clear("preview")
        self.lastPreview = ""
        if submit {
          Box.put("result", Packet(id, text.isEmpty ? fallback : text))
          self.resultExpiry = Date().addingTimeInterval(12)
        }
        self.current = ""
        self.finishing = false
        self.lastBeacon = .distantPast
      }
    }
  }
}

private final class DecoderTarget {
  private let lock = NSLock()
  private var decoder: Decoder?
  func set(_ value: Decoder) {
    lock.lock()
    decoder = value
    lock.unlock()
  }
  func get() -> Decoder? {
    lock.lock()
    defer { lock.unlock() }
    return decoder
  }
}
