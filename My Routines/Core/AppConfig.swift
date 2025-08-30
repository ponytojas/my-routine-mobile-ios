import Foundation

// MARK: - App Config (env/Info.plist → URL)
enum AppConfig {
    static let pocketBaseURL: URL = {
        if let env = ProcessInfo.processInfo.environment["POCKETBASE_BASE_URL"], let url = URL(string: env), url.scheme != nil {
            return url
        }
        if let str = Bundle.main.object(forInfoDictionaryKey: "POCKETBASE_BASE_URL") as? String, let url = URL(string: str), url.scheme != nil {
            return url
        }
        return URL(string: "http://127.0.0.1:8090")!
    }()
}
