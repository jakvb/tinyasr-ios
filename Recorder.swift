import AVFoundation
import SwiftUI

final class Recorder: ObservableObject {
  @Published var text = ""
  @Published var status = "Ready"
  @Published var busy = false
  @Published var live = false
  var engine: AVAudioEngine?
  var decoder: Decoder?
  var prefix = ""
  @MainActor func start(_ lang: String) async {
    guard !busy && !live else { return }
    busy = true
    status = "Preparing…"
    defer { busy = false }
    guard await AVAudioApplication.requestRecordPermission() else {
      status = "Allow microphone access in Settings."
      return
    }
    let audio = AVAudioSession.sharedInstance()
    do {
      let recognizer = try await Task.detached(priority: .userInitiated) { try Decoder(lang) }.value
      guard UIApplication.shared.applicationState == .active else {
        status = "Ready"
        return
      }
      try audio.setCategory(.record, mode: .measurement)
      try audio.setActive(true)
      let audioEngine = AVAudioEngine()
      let node = audioEngine.inputNode
      let inputFormat = node.outputFormat(forBus: 0)
      guard inputFormat.channelCount > 0, inputFormat.sampleRate > 0, !inputFormat.isInterleaved,
        inputFormat.commonFormat == .pcmFormatFloat32,
        let mono = AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1),
        let converter = AVAudioConverter(from: inputFormat, to: mono)
      else { throw Failure(message: "Microphone unavailable.") }
      prefix = text.isEmpty ? "" : text + "\n"
      decoder = recognizer
      engine = audioEngine
      node.installTap(onBus: 0, bufferSize: 4096, format: inputFormat) { [weak self] buffer, _ in
        // The input tap owns the buffer. Copy its frames before returning.
        guard
          let copy = AVAudioPCMBuffer(pcmFormat: inputFormat, frameCapacity: buffer.frameLength),
          let source = buffer.floatChannelData, let destination = copy.floatChannelData
        else { return }
        copy.frameLength = buffer.frameLength
        for channel in 0..<Int(inputFormat.channelCount) {
          destination[channel].update(from: source[channel], count: Int(copy.frameLength))
        }
        recognizer.queue.async { [weak self] in
          let result = recognizer.push(copy, converter)
          DispatchQueue.main.async { [weak self] in
            guard let self, self.decoder === recognizer, self.live else { return }
            if let result { self.text = self.prefix + result } else { self.stop() }
          }
        }
      }
      try audioEngine.start()
      live = true
      status = "Listening…"
    } catch {
      engine?.inputNode.removeTap(onBus: 0)
      engine = nil
      decoder = nil
      try? audio.setActive(false, options: .notifyOthersOnDeactivation)
      status = error.localizedDescription
    }
  }

  func stop() {
    guard live, let recognizer = decoder else { return }
    live = false
    busy = true
    status = "Finishing…"
    engine?.stop()
    engine?.inputNode.removeTap(onBus: 0)
    engine = nil
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    recognizer.queue.async {
      let result = recognizer.finish()
      DispatchQueue.main.async {
        self.text = (self.prefix + result).trimmingCharacters(in: .whitespacesAndNewlines)
        self.status = result.isEmpty ? "No speech detected" : "Ready"
        self.decoder = nil
        self.busy = false
      }
    }
  }
}
