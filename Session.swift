import Foundation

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
