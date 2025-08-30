import Foundation

// MARK: - Core: PocketBase client (auth only)
struct PocketBaseClient {
    var baseURL: URL = AppConfig.pocketBaseURL
    var urlSession: URLSession = .shared

    struct PBUser: Codable, Equatable, Sendable {
        let id: String
        let email: String?
        let username: String?
        let selectedRoutine: String?

        enum CodingKeys: String, CodingKey {
            case id, email, username
            case selectedRoutine
        }
    }

    struct AuthResponse: Codable, Sendable {
        let token: String
        let record: PBUser
    }

    // Minimal list response wrapper from PB
    struct ListResponse<T: Decodable>: Decodable {
        let items: [T]
        // PB includes page/perPage/totalItems but we don't need them for now
    }

    enum PBError: Error, LocalizedError { case invalidResponse, http(Int), decoding, network(Error) }

    func authWithPassword(identity: String, password: String) async throws -> AuthResponse {
        var request = URLRequest(url: baseURL.appendingPathComponent("/api/collections/users/auth-with-password"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body = ["identity": identity, "password": password]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return try await send(request)
    }

    func authRefresh(token: String) async throws -> AuthResponse {
        var request = URLRequest(url: baseURL.appendingPathComponent("/api/collections/users/auth-refresh"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return try await send(request)
    }

    // MARK: - Records: generic list
    func listRecords<T: Decodable>(collection: String, query: [String: String] = [:], token: String) async throws -> ListResponse<T> {
        var comps = URLComponents(url: baseURL.appendingPathComponent("/api/collections/\(collection)/records"), resolvingAgainstBaseURL: false)!
        var q: [URLQueryItem] = []
        for (k, v) in query { q.append(URLQueryItem(name: k, value: v)) }
        comps.queryItems = q.isEmpty ? nil : q
        guard let url = comps.url else { throw PBError.invalidResponse }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return try await send(request)
    }

    // MARK: - Users: update selectedRoutine
    func updateUserSelectedRoutine(userId: String, routineId: String?, token: String) async throws -> PBUser {
        var request = URLRequest(url: baseURL.appendingPathComponent("/api/collections/users/records/\(userId)"))
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        // JSON with selectedRoutine (null to clear)
        let body: [String: Any?] = ["selectedRoutine": routineId]
        request.httpBody = try JSONSerialization.data(withJSONObject: body.compactMapValues { $0 })
        // Note: JSONSerialization drops nil keys; to explicitly clear, send explicit null
        if routineId == nil {
            // Manually craft JSON to include null
            request.httpBody = Data("{\"selectedRoutine\":null}".utf8)
        }
        return try await send(request)
    }

    private func send<T: Decodable>(_ request: URLRequest) async throws -> T {
        do {
            let (data, response) = try await urlSession.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw PBError.invalidResponse }
            guard (200..<300).contains(http.statusCode) else { throw PBError.http(http.statusCode) }
            do { return try JSONDecoder().decode(T.self, from: data) } catch { throw PBError.decoding }
        } catch {
            if let pb = error as? PBError { throw pb }
            throw PBError.network(error)
        }
    }
}
