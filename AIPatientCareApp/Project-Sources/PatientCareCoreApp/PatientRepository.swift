import Foundation

public enum PatientRepositoryError: Error, Equatable {
    case patientNotFound
    case invalidPatient
    case invalidResponse
    case server(statusCode: Int)
    case networkUnavailable
    case decodingFailed
}

public protocol PatientRepository: Sendable {
    func fetchPatient(id: UUID) async throws -> Patient
    func savePatient(_ patient: Patient) async throws
    func searchPatients(matching query: String) async throws -> [Patient]
}

/// Demo repository. In production, replace this with API-backed storage.
public actor InMemoryPatientRepository: PatientRepository {
    private var patients: [UUID: Patient]

    public init(seed: [Patient] = []) {
        self.patients = Dictionary(uniqueKeysWithValues: seed.map { ($0.id, $0) })
    }

    public func fetchPatient(id: UUID) async throws -> Patient {
        guard let patient = patients[id] else {
            throw PatientRepositoryError.patientNotFound
        }
        return patient
    }

    public func savePatient(_ patient: Patient) async throws {
        try validate(patient)
        patients[patient.id] = patient
    }

    public func searchPatients(matching query: String) async throws -> [Patient] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return patients.values.filter {
            term.isEmpty ||
            $0.name.localizedCaseInsensitiveContains(term) ||
            $0.email.localizedCaseInsensitiveContains(term)
        }.sorted { $0.name < $1.name }
    }

    private func validate(_ patient: Patient) throws {
        guard !patient.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              patient.email.contains("@"),
              (0...130).contains(patient.age) else {
            throw PatientRepositoryError.invalidPatient
        }
    }
}
