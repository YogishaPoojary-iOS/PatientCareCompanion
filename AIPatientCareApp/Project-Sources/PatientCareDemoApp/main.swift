import Foundation
import PatientCareAppCore

@main
struct PatientCareAppDemo {
    @MainActor
    static func main() async {
        // Offline demo uses in-memory repository; no backend is required.
        let patient = Patient(
            name: "Yogisha Poojary",
            email: "yogish@example.test",
            age: 35
        )
        let container = DependencyContainer(seedPatients: [patient])
        let viewModel = container.patientViewModel

        print("=== AI Patient Care: API Repository Milestone ===")
        await viewModel.load(patientID: patient.id)
        print("LOAD:", describe(viewModel.state))

        var updated = patient
        updated.age = 36
        await viewModel.update(patient: updated)
        print("UPDATE:", describe(viewModel.state))

        await viewModel.search(query: "Yogish")
        print("SEARCH:", describe(viewModel.state))

        print("\\nRemote API repository is included but needs your backend URL.")
    }

    @MainActor
    private static func describe(_ state: PatientViewState) -> String {
        switch state {
        case .idle: return "Idle"
        case .loading: return "Loading"
        case .loaded(let patient):
            return "\(patient.name), age \(patient.age)"
        case .searchResults(let patients):
            return "Found \(patients.count): \(patients.map(\.name).joined(separator: ", "))"
        case .error(let message): return message
        }
    }
}
