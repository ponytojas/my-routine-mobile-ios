import Foundation

// MARK: - Local persistence for RoutineBundle
struct LocalRoutineStore {
    static let shared = LocalRoutineStore()
    private let fm = FileManager.default

    private var folderURL: URL {
        let url = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return url.appendingPathComponent("MyRoutines", isDirectory: true)
    }

    private var bundleURL: URL { folderURL.appendingPathComponent("routine_bundle.json") }

    func save(bundle: RoutineBundle) throws {
        try ensureFolder()
        let data = try JSONEncoder().encode(bundle)
        try data.write(to: bundleURL, options: .atomic)
    }

    func load() -> RoutineBundle? {
        guard fm.fileExists(atPath: bundleURL.path) else { return nil }
        guard let data = try? Data(contentsOf: bundleURL) else { return nil }
        return try? JSONDecoder().decode(RoutineBundle.self, from: data)
    }

    func clear() {
        _ = try? fm.removeItem(at: bundleURL)
    }

    private func ensureFolder() throws {
        if !fm.fileExists(atPath: folderURL.path) {
            try fm.createDirectory(at: folderURL, withIntermediateDirectories: true)
        }
    }
}
