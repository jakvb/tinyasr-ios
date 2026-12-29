import Foundation

struct SessionLimit {
  let deadline: ContinuousClock.Instant?
  init(alwaysReady: Bool, now: ContinuousClock.Instant = .now) {
    deadline = alwaysReady ? nil : now.advanced(by: .seconds(300))
  }

  func remaining(at now: ContinuousClock.Instant = .now) -> Int? {
    guard let deadline else { return nil }
    let span = now.duration(to: deadline)
    guard span > .zero else { return 0 }
    return Int(span.components.seconds) + (span.components.attoseconds > 0 ? 1 : 0)
  }
}

final class Gate {
  private let lock = NSLock()
  private var active = false
  func set(_ flag: Bool) {
    lock.lock()
    active = flag
    lock.unlock()
  }

  func open() -> Bool {
    lock.lock()
    defer { lock.unlock() }
    return active
  }
}
