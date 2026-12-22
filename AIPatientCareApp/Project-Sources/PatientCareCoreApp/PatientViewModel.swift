import Foundation

public enum PatientViewState: Equatable {
    case idle
    case loading
    case loaded(Patient)
    case searchResults([Patient])
    case error(String)
}

@MainActor
public final class PatientViewModel {
    public private(set) var state: PatientViewState = .idle
    private let getPatient: GetPatientUseCase
    private let updatePatient: UpdatePatientUseCase
    private let searchPatients: SearchPatientsUseCase

    public init(repository: any PatientRepository) {
        self.getPatient = GetPatientUseCase(repository: repository)
        self.updatePatient = UpdatePatientUseCase(repository: repository)
        self.searchPatients = SearchPatientsUseCase(repository: repository)
    }

    public func load(patientID: UUID) async {
        state = .loading
        do {
            state = .loaded(try await getPatient.execute(patientID: patientID))
        } catch {
            state = .error(Self.userMessage(for: error))
        }
    }

    public func update(patient: Patient) async {
        state = .loading
        do {
            try await updatePatient.execute(patient: patient)
            state = .loaded(patient)
        } catch {
            state = .error(Self.userMessage(for: error))
        }
    }

    public func search(query: String) async {
        state = .loading
        do {
            state = .searchResults(try await searchPatients.execute(query: query))
        } catch {
            state = .error(Self.userMessage(for: error))
        }
    }

    private static func userMessage(for error: Error) -> String {
        switch error {
        case PatientRepositoryError.patientNotFound:
            return "Patient was not found."
        case PatientRepositoryError.invalidPatient:
            return "Please check the patient details."
        case PatientRepositoryError.networkUnavailable:
            return "Network unavailable. Please try again."
        case PatientRepositoryError.server(let code):
            return "The service returned an error (\(code))."
        default:
            return "Unable to complete the request. Please try again."
        }
    }
}
