import Foundation

let now = ContinuousClock.now
let timed = SessionLimit(alwaysReady: false, now: now)
let unlimited = SessionLimit(alwaysReady: true, now: now)
for t in [0, 1, 299, 300, 301, 3600, 86400] {
  let at = now.advanced(by: .seconds(t))
  precondition(timed.remaining(at: at) == max(0, 300 - t))
  precondition(unlimited.remaining(at: at) == nil)
  precondition(unlimited.remaining(at: at) != 0)
}
let g = Gate()
precondition(!g.open())
g.set(true)
precondition(g.open())
g.set(false)
precondition(!g.open())
print("Session limits and mic gate passed")

let recognizer = try Decoder("en")
let croatian = try Decoder("hr")
precondition(croatian.stream != nil)
for level: Float in [0, 0.001, 0.1, 0.9] {
  recognizer.envelope = 0
  var samples = [level, -level]
  samples.withUnsafeMutableBufferPointer { recognizer.amplify($0.baseAddress!, $0.count) }
  precondition(samples[0] >= level && samples[0] <= level * 20)
  precondition(samples[0] == -samples[1])
  if level >= 0.35 { precondition(samples[0] == level) }
}
let partial = #" [{"type":"partial","open":[{"text":"test"}],"tail":[]}]"#
let commit = #"[{"type":"commit","words":[{"text":"Hello"},{"text":"!","join":true}]}]"#
precondition(partial.withCString { recognizer.read($0) } == "test")
precondition(commit.withCString { recognizer.read($0) } == "Hello!")
print("Model loading, gain and transcript events passed")
