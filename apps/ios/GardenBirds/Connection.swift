import Foundation
import Security

extension BirdNET {
    static func endpoint(_ text: String) -> URL? {
        let input = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard var parts = URLComponents(string: input),
              let host = parts.host, !host.isEmpty,
              parts.user == nil, parts.password == nil, parts.query == nil, parts.fragment == nil,
              ["", "/", "/api/v2", "/api/v2/"].contains(parts.path),
              parts.port.map({ (1...65535).contains($0) }) ?? true else { return nil }
        let local = host == "localhost" || host == "127.0.0.1"
        guard parts.scheme == "https" || (local && parts.scheme == "http") else { return nil }
        parts.path = "/api/v2"
        return parts.url
    }
}

// Keep the address with its key. Never reuse a saved key for an edited destination.
final class ConnectionStore: @unchecked Sendable {
    static let shared = ConnectionStore()
    private let lock = NSLock()
    private var active: BirdNET?
    var current: BirdNET? { lock.withLock { active } }

    private let query: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "GardenBirds.Viewer",
        kSecAttrAccount as String: "connection"
    ]

    private init() {
        var read = query
        read[kSecReturnData as String] = true
        var result: CFTypeRef?
        if SecItemCopyMatching(read as CFDictionary, &result) == errSecSuccess,
           let data = result as? Data {
            active = try? JSONDecoder().decode(BirdNET.self, from: data)
        }
    }

    func save(_ client: BirdNET, zone: String) throws {
        let data = try JSONEncoder().encode(client)
        try lock.withLock {
            let values: [String: Any] = [
                kSecValueData as String: data,
                kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            ]
            var status = SecItemUpdate(query as CFDictionary, values as CFDictionary)
            if status == errSecItemNotFound {
                status = SecItemAdd(query.merging(values) { _, v in v } as CFDictionary, nil)
            }
            guard status == errSecSuccess else { throw CocoaError(.fileWriteNoPermission) }
            UserDefaults.standard.set(zone, forKey: "gardenZone")
            active = client
        }
    }

    func forget() -> Bool {
        lock.withLock {
            let result = SecItemDelete(query as CFDictionary)
            guard result == errSecSuccess || result == errSecItemNotFound else { return false }
            active = nil
            UserDefaults.standard.removeObject(forKey: "gardenZone")
            return true
        }
    }
}
