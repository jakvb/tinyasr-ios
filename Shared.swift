import Foundation
import Security

struct Packet: Codable {
  let id: String
  let value: String
  let time: Double
  init(_ id: String, _ value: String) {
    self.id = id
    self.value = value
    time = Date().timeIntervalSince1970
  }

  func fresh(_ seconds: Double) -> Bool { abs(Date().timeIntervalSince1970 - time) < seconds }
}
// Both targets declare the same single default keychain group in Shared.entitlements.
enum Box {
  static func query(_ key: String) -> [String: Any] {
    [
      kSecAttrAccessGroup as String: Bundle.main.object(forInfoDictionaryKey: "VoiceGroup")
        as? String ?? "",
      kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "tinyvoice.local",
      kSecAttrAccount as String: key,
    ]
  }
  @discardableResult static func put(_ key: String, _ p: Packet) -> Bool {
    let q = query(key)
    guard let data = try? JSONEncoder().encode(p) else { return false }
    let a = [kSecValueData as String: data] as [String: Any]
    let status = SecItemUpdate(q as CFDictionary, a as CFDictionary)
    if status != errSecItemNotFound { return status == errSecSuccess }
    var add = q.merging(a) { $1 }
    add[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    return SecItemAdd(add as CFDictionary, nil) == errSecSuccess
  }
  static func get(_ key: String) -> Packet? {
    var q = query(key)
    q[kSecReturnData as String] = true
    var result: CFTypeRef?
    guard SecItemCopyMatching(q as CFDictionary, &result) == errSecSuccess,
      let data = result as? Data
    else { return nil }
    return try? JSONDecoder().decode(Packet.self, from: data)
  }
  static func clear(_ key: String) { SecItemDelete(query(key) as CFDictionary) }
}
