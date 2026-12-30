import CryptoKit
import Foundation
import zlib

enum ModelStoreError: LocalizedError {
  case http(Int)
  case missingFile
  case checksumMismatch
  case decompressFailed

  var errorDescription: String? {
    switch self {
    case .http(let status): "Server returned \(status)."
    case .missingFile: "Downloaded file is missing."
    case .checksumMismatch: "The downloaded model failed its integrity check."
    case .decompressFailed: "Could not unpack the language model."
    }
  }
}

/// Keeps downloaded TinyASR language packs in Application Support and unpacks
/// them on demand. Only the selected pack is downloaded (roughly 30–40 MB);
/// the rest of the 94 languages stay on Hugging Face until picked.
actor ModelStore {
  static let shared = ModelStore()

  private let fm = FileManager.default
  private var inFlight: [String: Task<URL, Error>] = [:]

  nonisolated static var directory: URL {
    FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
      .appendingPathComponent("TinyASR/Models", isDirectory: true)
  }

  nonisolated static func modelURL(forPack pack: String) -> URL {
    directory.appendingPathComponent("\(pack).tzf")
  }

  nonisolated static func isInstalled(_ pack: String) -> Bool {
    let url = modelURL(forPack: pack)
    guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
      let size = attrs[.size] as? NSNumber
    else { return false }
    return size.int64Value > 1_000_000
  }

  nonisolated static func remove(_ pack: String) {
    try? FileManager.default.removeItem(at: modelURL(forPack: pack))
  }

  /// Returns the local `.tzf` path, downloading and unpacking the pack first
  /// if it isn't installed yet.
  func ensure(_ pack: String) async throws -> URL {
    if Self.isInstalled(pack) { return Self.modelURL(forPack: pack) }
    if let running = inFlight[pack] {
      return try await running.value
    }
    let task = Task { try await Self.download(pack) }
    inFlight[pack] = task
    do {
      let url = try await task.value
      inFlight[pack] = nil
      return url
    } catch {
      inFlight[pack] = nil
      throw error
    }
  }

  private static func download(_ pack: String) async throws -> URL {
    let fm = FileManager.default
    let directory = Self.directory
    try fm.createDirectory(at: directory, withIntermediateDirectories: true)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    var backupDir = directory
    try? backupDir.setResourceValues(values)

    let destination = Self.modelURL(forPack: pack)
    let compressed = directory.appendingPathComponent("\(pack).tzf.gz")
    let partial = directory.appendingPathComponent("\(pack).tzf.part")

    let (temp, response) = try await URLSession.shared.download(
      from: TinyLanguageCatalog.modelURL(forPack: pack))
    if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
      try? fm.removeItem(at: temp)
      throw ModelStoreError.http(http.statusCode)
    }
    try? fm.removeItem(at: compressed)
    try fm.moveItem(at: temp, to: compressed)
    defer {
      try? fm.removeItem(at: compressed)
      try? fm.removeItem(at: partial)
    }

    guard let expected = TinyLanguageCatalog.packSHA256[pack],
      let input = try? FileHandle(forReadingFrom: compressed)
    else { throw ModelStoreError.missingFile }
    defer { try? input.close() }
    var hasher = SHA256()
    while true {
      let chunk = try input.read(upToCount: 1 << 20) ?? Data()
      if chunk.isEmpty { break }
      hasher.update(data: chunk)
    }
    let digest = hasher.finalize().map { String(format: "%02x", $0) }.joined()
    guard digest == expected else { throw ModelStoreError.checksumMismatch }

    let gz = compressed.path.withCString { gzopen($0, "rb") }
    guard let gz else { throw ModelStoreError.decompressFailed }
    defer { _ = gzclose(gz) }

    try? fm.removeItem(at: partial)
    _ = fm.createFile(atPath: partial.path, contents: nil)
    guard let output = FileHandle(forWritingAtPath: partial.path) else {
      throw ModelStoreError.missingFile
    }
    var closed = false
    defer { if !closed { try? output.close() } }

    let chunkSize = 1 << 20
    var buffer = [UInt8](repeating: 0, count: chunkSize)
    while true {
      let read = buffer.withUnsafeMutableBytes { raw -> Int32 in
        gzread(gz, raw.baseAddress, UInt32(chunkSize))
      }
      if read < 0 { throw ModelStoreError.decompressFailed }
      if read == 0 { break }
      try output.write(contentsOf: Data(buffer[0..<Int(read)]))
    }
    try output.close()
    closed = true

    if fm.fileExists(atPath: destination.path) {
      try fm.removeItem(at: destination)
    }
    try fm.moveItem(at: partial, to: destination)
    return destination
  }
}
