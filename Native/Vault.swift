import Foundation
import Security

enum Vault {
    private static let item: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "local.shawn.JLUCampus.Native",
        kSecAttrAccount as String: "campus-login"
    ]

    static func load() -> (String, String)? {
        var query = item
        query[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let bytes = result as? Data,
              let pair = try? JSONDecoder().decode([String].self, from: bytes),
              pair.count == 2 else { return nil }
        return (pair[0], pair[1])
    }

    static func store(_ account: String, _ password: String) -> Bool {
        guard let bytes = try? JSONEncoder().encode([account, password]) else { return false }
        let changes = [kSecValueData as String: bytes]
        let status = SecItemUpdate(item as CFDictionary, changes as CFDictionary)
        if status != errSecItemNotFound { return status == errSecSuccess }
        var new = item
        new[kSecValueData as String] = bytes
        new[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(new as CFDictionary, nil) == errSecSuccess
    }

    static func clear() -> Bool {
        let result = SecItemDelete(item as CFDictionary)
        return result == errSecSuccess || result == errSecItemNotFound
    }
}
