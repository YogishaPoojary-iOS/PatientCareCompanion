import Foundation

@MainActor
public final class DependencyContainer {
    public let patientRepository: any PatientRepository
    public let patientViewModel: PatientViewModel

    /// Use this initializer for an online demo or previews.
    public init(seedPatients: [Patient] = []) {
        let repository = InMemoryPatientRepository(seed: seedPatients)
        self.patientRepository = repository
        self.patientViewModel = PatientViewModel(repository: repository)
    }

    /// Use this initializer when a real backend is available.
    public init(apiConfiguration: PatientAPIConfiguration) {
        let repository = PatientAPIRepository(configuration: apiConfiguration)
        self.patientRepository = repository
        self.patientViewModel = PatientViewModel(repository: repository)
    }
}
