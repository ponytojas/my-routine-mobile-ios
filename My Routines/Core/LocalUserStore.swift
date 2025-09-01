import Foundation

// MARK: - Local persistence for PBUser
struct LocalUserStore {
    private let fm = FileManager.default

    private var folderURL: URL {
        let url = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return url.appendingPathComponent("MyRoutines", isDirectory: true)
    }

    private var userURL: URL { folderURL.appendingPathComponent("user.json") }

    func save(user: PocketBaseClient.PBUser) throws {
        try ensureFolder()
        let data = try JSONEncoder().encode(user)
        try data.write(to: userURL, options: .atomic)
    }

    func load() -> PocketBaseClient.PBUser? {
        guard fm.fileExists(atPath: userURL.path) else { return nil }
        guard let data = try? Data(contentsOf: userURL) else { return nil }
        return try? JSONDecoder().decode(PocketBaseClient.PBUser.self, from: data)
    }

    func clear() {
        _ = try? fm.removeItem(at: userURL)
    }

    private func ensureFolder() throws {
        if !fm.fileExists(atPath: folderURL.path) {
            try fm.createDirectory(at: folderURL, withIntermediateDirectories: true)
        }
    }
}
