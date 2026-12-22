import Foundation

public struct GetPatientUseCase: Sendable {
    private let repository: any PatientRepository
    public init(repository: any PatientRepository) { self.repository = repository }
    public func execute(patientID: UUID) async throws -> Patient {
        try await repository.fetchPatient(id: patientID)
    }
}

public struct UpdatePatientUseCase: Sendable {
    private let repository: any PatientRepository
    public init(repository: any PatientRepository) { self.repository = repository }
    public func execute(patient: Patient) async throws {
        try await repository.savePatient(patient)
    }
}

public struct SearchPatientsUseCase: Sendable {
    private let repository: any PatientRepository
    public init(repository: any PatientRepository) { self.repository = repository }
    public func execute(query: String) async throws -> [Patient] {
        try await repository.searchPatients(matching: query)
    }
}
