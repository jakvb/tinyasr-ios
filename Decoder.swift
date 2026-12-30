import AVFoundation

struct Failure: LocalizedError {
  let message: String
  var errorDescription: String? { message }
}

final class Decoder {
  var envelope: Float = 0
  // Follow peaks with a one-second half-life. Never boost a block past 0.35.
  func amplify(_ samples: UnsafeMutablePointer<Float>, _ count: Int) {
    guard count > 0 else { return }
    var maximum: Float = 0
    for i in 0..<count { maximum = max(maximum, abs(samples[i])) }
    envelope = max(maximum, envelope * powf(0.5, Float(count) / 16000))
    let gain = min(20, 0.35 / max(0.001, envelope))
    if gain > 1 { for i in 0..<count { samples[i] *= gain } }
  }

  // Keep all session calls on this serial queue. Returned C strings expire on the next call.
  let queue = DispatchQueue(label: "speech", qos: .userInitiated)
  var model: OpaquePointer?
  var stream: OpaquePointer?
  var committed = ""
  var partial = ""
  init(_ language: String, modelPath: String? = nil, vadPath: String? = nil) throws {
    guard
      let file = modelPath ?? Bundle.main.path(forResource: language, ofType: "tzf"),
      let vad = vadPath ?? Bundle.main.path(forResource: "vad", ofType: "onnx")
    else { throw Failure(message: "Language pack missing.") }
    var err = [CChar](repeating: 0, count: 512)
    model = tinyasr_load_file(file, vad, &err, 512)
    guard model != nil else { throw Failure(message: String(cString: err)) }
    tinyasr_set_threads(model, 2)
    stream = tinyasr_session_new(model, language, nil, 0, 0, &err, 512)
    guard stream != nil else { throw Failure(message: String(cString: err)) }
  }
  deinit {
    tinyasr_session_free(stream)
    tinyasr_free(model)
  }

  func read(_ ptr: UnsafePointer<CChar>?) -> String {
    typealias Item = [String: Any]
    if let ptr,
      let events = (try? JSONSerialization.jsonObject(with: Data(String(cString: ptr).utf8)))
        as? [Item]
    {
      for event in events {
        func words(_ key: String) -> String {
          (event[key] as? [Item] ?? []).map {
            ($0["join"] as? Bool == true ? "" : " ") + ($0["text"] as? String ?? "")
          }.joined()
        }
        switch event["type"] as? String {
        case "commit":
          committed += words("words")
          partial = ""
        case "partial": partial = words("open") + words("tail")
        default: break
        }
      }
    }
    return (committed + partial).trimmingCharacters(in: .whitespacesAndNewlines)
  }

  func finish() -> String {
    partial = ""
    return read(tinyasr_session_finish(stream))
  }

  func push(_ pcm: AVAudioPCMBuffer, _ converter: AVAudioConverter, boost: Bool = false) -> String?
  {
    let size =
      AVAudioFrameCount(ceil(Double(pcm.frameLength) * 16000 / pcm.format.sampleRate)) + 128
    guard let out = AVAudioPCMBuffer(pcmFormat: converter.outputFormat, frameCapacity: size) else {
      return nil
    }
    var sent = false
    var error: NSError?
    converter.convert(to: out, error: &error) { _, status in
      if sent {
        status.pointee = .noDataNow
        return nil
      }
      sent = true
      status.pointee = .haveData
      return pcm
    }
    guard error == nil, let samples = out.floatChannelData?[0] else { return nil }
    if boost { amplify(samples, Int(out.frameLength)) }
    return read(tinyasr_session_push(stream, samples, Int(out.frameLength)))
  }

  // Finish all queued frames before replacing the session. Only value types cross back to the UI.
  func resetSession(
    language: String, submit: Bool, completion: @escaping @MainActor (String, Bool) -> Void
  ) {
    queue.async {
      let text = submit ? self.finish() : ""
      self.envelope = 0
      self.committed = ""
      self.partial = ""
      tinyasr_session_free(self.stream)
      self.stream = tinyasr_session_new(self.model, language, nil, 0, 0, nil, 0)
      let ready = self.stream != nil
      DispatchQueue.main.async { completion(text, ready) }
    }
  }
}
