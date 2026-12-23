import Foundation
import Security

/// Contrato de persistência segura para metadados das instâncias isoladas.
protocol SpacePersistence {
    func loadInstances() -> [SpaceInstance]
    func saveInstances(_ instances: [SpaceInstance]) throws
    var isHardwareProtected: Bool { get }
}

/// Armazenamento local criptografado usando o Apple Keychain (Secure Enclave no iPhone 12).
/// Os dados nunca são gravados em texto plano em UserDefaults e permanecem restritos ao aparelho.
final class KeychainSpaceStore: SpacePersistence {
    private let service: String
    private let account: String
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    var isHardwareProtected: Bool { true }

    init(
        service: String = "com.multispace.ios.keychain",
        account: String = "isolated_instances_v1"
    ) {
        self.service = service
        self.account = account
        self.encoder = JSONEncoder()
        self.encoder.dateEncodingStrategy = .iso8601
        self.decoder = JSONDecoder()
        self.decoder.dateDecodingStrategy = .iso8601
    }

    func loadInstances() -> [SpaceInstance] {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else {
            return []
        }

        return (try? decoder.decode([SpaceInstance].self, from: data)) ?? []
    }

    func saveInstances(_ instances: [SpaceInstance]) throws {
        let payload = try encoder.encode(instances)

        let baseQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let attributesToUpdate: [String: Any] = [
            kSecValueData as String: payload
        ]

        let updateStatus = SecItemUpdate(
            baseQuery as CFDictionary,
            attributesToUpdate as CFDictionary
        )

        if updateStatus == errSecItemNotFound {
            var addQuery = baseQuery
            addQuery[kSecValueData as String] = payload
            addQuery[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw KeychainError.unhandledStatus(addStatus)
            }
        } else if updateStatus != errSecSuccess {
            throw KeychainError.unhandledStatus(updateStatus)
        }
    }

    enum KeychainError: LocalizedError {
        case unhandledStatus(OSStatus)

        var errorDescription: String? {
            switch self {
            case .unhandledStatus(let status):
                return "Erro no Keychain do iOS (código \(status))."
            }
        }
    }
}
