import Foundation
import Security

/// アプリとキーボードで共有するキーチェーン項目。
/// kSecAttrAccessGroup を指定しないと entitlements の keychain-access-groups 先頭グループに保存されるため、
/// 両ターゲットに同じグループを設定するだけで共有される(チームIDをコードに書かずに済む)。
struct SharedStorage {
    private let service = "com.shoshominn.copipe"
    private let account = "history"

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    func read() -> Data? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    func write(_ data: Data) {
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        let status = SecItemUpdate(baseQuery as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var query = baseQuery
            query.merge(attributes) { $1 }
            SecItemAdd(query as CFDictionary, nil)
        }
    }
}
