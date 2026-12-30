import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public enum APIError: Error, Equatable {
    case badStatus(Int)
    case decoding
}

/// Abstraction over URLSession so the client can be tested without a network.
public protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, Int)
}

public struct URLSessionTransport: HTTPTransport {
    public init() {}
    public func send(_ request: URLRequest) async throws -> (Data, Int) {
        let (data, response) = try await URLSession.shared.data(for: request)
        return (data, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
}

public struct InspectionAPI: Sendable {
    let baseURL: URL
    let transport: HTTPTransport

    public init(baseURL: URL, transport: HTTPTransport = URLSessionTransport()) {
        self.baseURL = baseURL
        self.transport = transport
    }

    static let decoder: JSONDecoder = { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }()
    static let encoder: JSONEncoder = { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e }()

    public func fetchInspections() async throws -> [Inspection] {
        let (data, status) = try await transport.send(URLRequest(url: baseURL.appendingPathComponent("inspections")))
        guard (200..<300).contains(status) else { throw APIError.badStatus(status) }
        do { return try Self.decoder.decode([Inspection].self, from: data) } catch { throw APIError.decoding }
    }

    public func upload(_ inspection: Inspection) async throws {
        var request = URLRequest(url: baseURL.appendingPathComponent("inspections/\(inspection.id.uuidString)"))
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try Self.encoder.encode(inspection)
        let (_, status) = try await transport.send(request)
        guard (200..<300).contains(status) else { throw APIError.badStatus(status) }
    }
}
