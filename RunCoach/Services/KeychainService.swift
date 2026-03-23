import Foundation
import Security

// MARK: - Keychain Service
// Speichert sensible Daten (API Keys, Tokens) sicher im iOS Keychain.
// Der Keychain ist verschlüsselt und gerätespezifisch — viel sicherer als UserDefaults.

final class KeychainService {

    static let shared = KeychainService()
    private init() {}

    // MARK: - Token speichern
    @discardableResult
    func save(_ value: String, forKey key: String) -> Bool {
        guard let data = value.data(using: .utf8) else { return false }

        // Zuerst eventuell vorhandenen Eintrag löschen
        delete(key: key)

        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String:   data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }

    // MARK: - Token lesen
    func load(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String:  true,
            kSecMatchLimit as String:  kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess,
              let data = result as? Data,
              let string = String(data: data, encoding: .utf8)
        else { return nil }

        return string
    }

    // MARK: - Token löschen
    @discardableResult
    func delete(key: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String:       kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]
        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }

    // MARK: - Alle Tokens löschen (Logout)
    func deleteAll() {
        delete(key: Config.keychainStravaAccessToken)
        delete(key: Config.keychainStravaRefreshToken)
        delete(key: Config.keychainStravaExpiresAt)
        delete(key: Config.keychainStravaClientSecret)
        delete(key: Config.keychainClaudeAPIKey)
    }

    // MARK: - Hilfsmethoden für häufig gebrauchte Werte
    var stravaAccessToken: String? {
        load(key: Config.keychainStravaAccessToken)
    }

    var stravaRefreshToken: String? {
        load(key: Config.keychainStravaRefreshToken)
    }

    var stravaExpiresAt: Date? {
        guard let str = load(key: Config.keychainStravaExpiresAt),
              let timestamp = Double(str)
        else { return nil }
        return Date(timeIntervalSince1970: timestamp)
    }

    var claudeAPIKey: String? {
        load(key: Config.keychainClaudeAPIKey)
    }

    var isStravaTokenExpired: Bool {
        guard let expiresAt = stravaExpiresAt else { return true }
        // 5 Minuten Puffer vor Ablauf
        return expiresAt.timeIntervalSinceNow < 300
    }
}
