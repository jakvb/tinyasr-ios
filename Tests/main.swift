import Foundation

let dir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "."

// Language catalog: every code unique, every pack has a download size and a
// catalog entry, and the selected language maps to a known pack.
precondition(TinyLanguageCatalog.languages.count >= 90)
let codes = TinyLanguageCatalog.languages.map(\.code)
precondition(Set(codes).count == codes.count)
precondition(TinyLanguageCatalog.byCode["sk"]?.pack == "pl-cs-sk")
precondition(TinyLanguageCatalog.byCode["en"] != nil)
precondition(TinyLanguageCatalog.byCode["zh-Hant"]?.pack == "zh")
for language in TinyLanguageCatalog.languages {
  precondition(TinyLanguageCatalog.packBytes[language.pack] != nil, "missing size for \(language.pack)")
  precondition(TinyLanguageCatalog.packSHA256[language.pack]?.count == 64, "missing SHA-256 for \(language.pack)")
  precondition(!language.nativeName.isEmpty && !language.englishName.isEmpty)
}
print("Language catalog passed (\(codes.count) languages)")

let g = Gate()
precondition(!g.open())
g.set(true)
precondition(g.open())
g.set(false)
precondition(!g.open())
print("Mic gate passed")

let vad = "\(dir)/vad.onnx"
let model = "\(dir)/sk.tzf"
let recognizer = try Decoder("sk", modelPath: model, vadPath: vad)
let czech = try Decoder("cs", modelPath: model, vadPath: vad)
precondition(czech.stream != nil)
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
let revision = #" [{"type":"partial","open":[{"text":"Hello"}],"tail":[{"text":"world"}]}]"#
precondition(revision.withCString { recognizer.read($0) } == "Hello world")
precondition(commit.withCString { recognizer.read($0) } == "Hello!")
print("Model loading, gain and transcript events passed")
