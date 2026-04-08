import Foundation
import Security
import CryptoKit

class PasswordService {
    static let shared = PasswordService()

    private let service = "com.steelfocus.app"
    private let passwordAccount = "master_password_hash"
    private let emergencyCodeAccount = "emergency_code"

    // MARK: - Password Management

    func setPassword(_ password: String) -> Bool {
        let hash = hashPassword(password)
        return saveToKeychain(key: passwordAccount, value: hash)
    }

    func verifyPassword(_ password: String) -> Bool {
        guard let stored = loadFromKeychain(key: passwordAccount) else { return false }
        let hash = hashPassword(password)
        return hash == stored
    }

    func changePassword(current: String, new: String) -> Bool {
        guard verifyPassword(current) else { return false }
        return setPassword(new)
    }

    var isPasswordConfigured: Bool {
        loadFromKeychain(key: passwordAccount) != nil
    }

    // MARK: - Emergency Code

    func generateAndSaveEmergencyCode() -> String {
        let code = generateRandomCode()
        _ = saveToKeychain(key: emergencyCodeAccount, value: code)
        return code
    }

    func verifyEmergencyCode(_ code: String) -> Bool {
        guard let stored = loadFromKeychain(key: emergencyCodeAccount) else { return false }
        return code.trimmingCharacters(in: .whitespacesAndNewlines) == stored
    }

    // MARK: - Private Helpers

    private func hashPassword(_ password: String) -> String {
        let data = Data(password.utf8)
        // Add app-specific salt
        let saltedData = data + Data("SteelFocus_Salt_2024".utf8)
        let digest = SHA256.hash(data: saltedData)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private func generateRandomCode() -> String {
        let chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        var code = ""
        for i in 0..<20 {
            let randomIndex = Int.random(in: 0..<chars.count)
            let char = chars[chars.index(chars.startIndex, offsetBy: randomIndex)]
            code.append(char)
            if (i + 1) % 5 == 0 && i < 19 { code.append("-") }
        }
        return code  // Format: ABCDE-FGHIJ-KLMNO-PQRST
    }

    // MARK: - Keychain Operations

    private func saveToKeychain(key: String, value: String) -> Bool {
        let data = Data(value.utf8)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecValueData as String: data
        ]
        SecItemDelete(query as CFDictionary)
        let status = SecItemAdd(query as CFDictionary, nil)
        return status == errSecSuccess
    }

    private func loadFromKeychain(key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess,
              let data = result as? Data,
              let string = String(data: data, encoding: .utf8) else { return nil }
        return string
    }
}
