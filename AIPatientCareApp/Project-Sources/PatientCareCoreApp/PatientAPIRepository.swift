import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// A transport abstraction makes networking replaceable and testable.
public protocol HTTPClient: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

public struct URLSessionHTTPClient: HTTPClient, @unchecked Sendable {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        try await session.data(for: request)
    }
}

public struct PatientAPIConfiguration: Sendable {
    public let baseURL: URL
    public let bearerToken: String?

    public init(baseURL: URL, bearerToken: String? = nil) {
        self.baseURL = baseURL
        self.bearerToken = bearerToken
    }
}

/// Remote implementation of PatientRepository.
/// Expected routes:
/// GET    /patients/{uuid}
/// PUT    /patients/{uuid}
/// GET    /patients?query={text}
public actor PatientAPIRepository: PatientRepository {
    private let configuration: PatientAPIConfiguration
    private let client: any HTTPClient
    private let maxRetries: Int

    public init(
        configuration: PatientAPIConfiguration,
        client: any HTTPClient = URLSessionHTTPClient(),
        maxRetries: Int = 2
    ) {
        self.configuration = configuration
        self.client = client
        self.maxRetries = max(0, maxRetries)
    }

    public func fetchPatient(id: UUID) async throws -> Patient {
        let url = configuration.baseURL
            .appendingPathComponent("patients")
            .appendingPathComponent(id.uuidString)
        var request = makeRequest(url: url, method: "GET")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return try await send(request, decode: Patient.self)
    }

    public func savePatient(_ patient: Patient) async throws {
        let url = configuration.baseURL
            .appendingPathComponent("patients")
            .appendingPathComponent(patient.id.uuidString)
        var request = makeRequest(url: url, method: "PUT")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(patient)
        let _: Patient = try await send(request, decode: Patient.self)
    }

    public func searchPatients(matching query: String) async throws -> [Patient] {
        guard var components = URLComponents(
            url: configuration.baseURL.appendingPathComponent("patients"),
            resolvingAgainstBaseURL: false
        ) else {
            throw PatientRepositoryError.invalidResponse
        }
        components.queryItems = [URLQueryItem(name: "query", value: query)]
        guard let url = components.url else {
            throw PatientRepositoryError.invalidResponse
        }
        var request = makeRequest(url: url, method: "GET")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return try await send(request, decode: [Patient].self)
    }

    private func makeRequest(url: URL, method: String) -> URLRequest {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 20
        if let token = configuration.bearerToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    private func send<T: Decodable & Sendable>(
        _ request: URLRequest,
        decode type: T.Type
    ) async throws -> T {
        var attempt = 0
        while true {
            do {
                let (data, response) = try await client.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw PatientRepositoryError.invalidResponse
                }
                guard (200...299).contains(http.statusCode) else {
                    if http.statusCode == 404 {
                        throw PatientRepositoryError.patientNotFound
                    }
                    // Retry only transient server failures.
                    if http.statusCode >= 500 && attempt < maxRetries {
                        attempt += 1
                        try await Task.sleep(for: .milliseconds(250 * attempt))
                        continue
                    }
                    throw PatientRepositoryError.server(statusCode: http.statusCode)
                }
                do {
                    return try JSONDecoder().decode(T.self, from: data)
                } catch {
                    throw PatientRepositoryError.decodingFailed
                }
            } catch let error as PatientRepositoryError {
                throw error
            } catch is CancellationError {
                throw CancellationError()
            } catch {
                if attempt < maxRetries {
                    attempt += 1
                    try await Task.sleep(for: .milliseconds(250 * attempt))
                    continue
                }
                throw PatientRepositoryError.networkUnavailable
            }
        }
    }
}
