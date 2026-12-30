import AVFoundation
import SwiftUI

@MainActor
final class KeyboardMode: ObservableObject {
  @Published var active = false
  @Published var note = ""
  let gate = Gate()
  var timer: Timer?
  var engine: AVAudioEngine?
  var keepAlive: AVAudioPlayer?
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
  private var capturing = false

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
    if active {
      if ready && (capturing || keepAlive?.isPlaying == true) { return }
      end()
    }
    restart?.cancel()
    restart = Task { @MainActor [weak self] in
      for delay in [200, 700, 1800, 4000] {
        try? await Task.sleep(nanoseconds: UInt64(delay) * 1_000_000)
        guard let self, !Task.isCancelled, self.enabled, !self.interrupted else { return }
        if self.active {
          if self.ready && (self.capturing || self.keepAlive?.isPlaying == true) { return }
          self.end()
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
      if active { end() }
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
      // Keep the app reachable in the background without holding the mic.
      try startKeepAlive()
      let path = modelPath
      let languageCode = lang
      let recognizer = try await Task.detached(priority: .userInitiated) {
        try Decoder(languageCode, modelPath: path)
      }.value
      guard token == generation else { return }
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

  /// A one-second silent WAV loop keeps the app alive in the background so
  /// the keyboard can start dictation on demand. No microphone is involved.
  private func makeSilentPlayer() throws -> AVAudioPlayer {
    var data = Data()
    func append32(_ value: UInt32) {
      var v = value.littleEndian
      withUnsafeBytes(of: &v) { data.append(contentsOf: $0) }
    }
    func append16(_ value: UInt16) {
      var v = value.littleEndian
      withUnsafeBytes(of: &v) { data.append(contentsOf: $0) }
    }
    let sampleRate: UInt32 = 8000
    let dataSize = sampleRate * 2
    data.append(contentsOf: Array("RIFF".utf8))
    append32(36 + dataSize)
    data.append(contentsOf: Array("WAVE".utf8))
    data.append(contentsOf: Array("fmt ".utf8))
    append32(16)
    append16(1)
    append16(1)
    append32(sampleRate)
    append32(sampleRate * 2)
    append16(2)
    append16(16)
    data.append(contentsOf: Array("data".utf8))
    append32(dataSize)
    data.append(Data(count: Int(dataSize)))
    let player = try AVAudioPlayer(data: data)
    player.numberOfLoops = -1
    player.volume = 0
    player.prepareToPlay()
    return player
  }

  private func startKeepAlive() throws {
    let session = AVAudioSession.sharedInstance()
    try? session.setActive(false, options: .notifyOthersOnDeactivation)
    try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
    try session.setActive(true)
    if keepAlive == nil { keepAlive = try makeSilentPlayer() }
    keepAlive?.currentTime = 0
    keepAlive?.play()
  }

  /// Starts the microphone and installs the capture tap. Callers set the
  /// gates they need (keyboard or in-app note) before calling this.
  private func startMic() throws {
    guard let recognizer = decoder else { throw Failure(message: "Speech model not loaded.") }
    keepAlive?.pause()
    let session = AVAudioSession.sharedInstance()
    try? session.setActive(false, options: .notifyOthersOnDeactivation)
    try session.setCategory(
      .playAndRecord, mode: .measurement, options: [.mixWithOthers, .defaultToSpeaker])
    try session.setActive(true)
    let audioEngine = AVAudioEngine()
    let node = audioEngine.inputNode
    let inputFormat = node.outputFormat(forBus: 0)
    guard inputFormat.channelCount > 0, inputFormat.sampleRate > 0, !inputFormat.isInterleaved,
      inputFormat.commonFormat == .pcmFormatFloat32,
      let mono = AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1),
      let converter = AVAudioConverter(from: inputFormat, to: mono)
    else { throw Failure(message: "Microphone unavailable.") }
    let target = DecoderTarget()
    target.set(recognizer)
    let local = localGate
    node.installTap(onBus: 0, bufferSize: 2048, format: inputFormat) {
      [gate, weak self] buffer, _ in
      guard gate.open(), let active = target.get(), buffer.frameLength > 0,
        let copy = AVAudioPCMBuffer(pcmFormat: inputFormat, frameCapacity: buffer.frameLength),
        let source = buffer.floatChannelData, let destination = copy.floatChannelData
      else { return }
      copy.frameLength = buffer.frameLength
      for c in 0..<Int(inputFormat.channelCount) {
        destination[c].update(from: source[c], count: Int(copy.frameLength))
      }
      let showPreview = local.open()
      active.queue.async { [weak self] in
        let partial = active.push(copy, converter, boost: !showPreview)
        guard let partial else { return }
        DispatchQueue.main.async { [weak self] in
          guard let self, self.decoder === active, !self.finishing else { return }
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
    do {
      try audioEngine.start()
    } catch {
      node.removeTap(onBus: 0)
      throw error
    }
    engine = audioEngine
    capturing = true
  }

  /// Stops the microphone immediately and returns to the silent keep-alive
  /// playback (unless the whole service is ending).
  private func stopMic(resumeKeepAlive: Bool) {
    capturing = false
    gate.set(false)
    localGate.set(false)
    engine?.stop()
    engine?.inputNode.removeTap(onBus: 0)
    engine = nil
    guard resumeKeepAlive, active else { return }
    do {
      try startKeepAlive()
    } catch {
      note = error.localizedDescription
    }
  }

  let localGate = Gate()
  func startNote() {
    guard ready, current.isEmpty, !finishing, !recording, !capturing else { return }
    prefix = text.isEmpty ? "" : text + "\n"
    localGate.set(true)
    gate.set(true)
    do {
      try startMic()
      recording = true
    } catch {
      gate.set(false)
      localGate.set(false)
      stopMic(resumeKeepAlive: true)
      note = error.localizedDescription
    }
  }
  func stopNote() {
    guard recording, let recognizer = decoder else { return }
    gate.set(false)
    localGate.set(false)
    recording = false
    finishing = true
    stopMic(resumeKeepAlive: true)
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
    stopMic(resumeKeepAlive: false)
    keepAlive?.stop()
    keepAlive = nil
    recording = false
    ready = false
    decoder = nil
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    for k in ["cmd", "result", "state", "pulse", "preview"] { Box.clear(k) }
    current = ""
    active = false
    finishing = false
    note = message
  }

  func tick() {
    guard let recognizer = decoder else {
      end("Mic disconnected.")
      recover()
      return
    }
    if capturing && engine?.isRunning != true {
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
        gate.set(true)
        do {
          try startMic()
          current = c.id
          lastBeacon = .distantPast
          Box.put("state", Packet(current, language))
        } catch {
          stopMic(resumeKeepAlive: true)
          note = error.localizedDescription
          Box.put("result", Packet(c.id, ""))
        }
      }
      return
    }
    let pulse = Box.get("pulse")
    let submit = cmd?.id == current && cmd?.value == "stop"
    if submit || (cmd?.id == current && cmd?.value == "cancel") || pulse?.id != current
      || pulse?.fresh(3) != true
    {
      stopMic(resumeKeepAlive: true)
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
