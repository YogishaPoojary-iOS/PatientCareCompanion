import XCTest
@testable import PatientCareAppCore

final class PatientCareAppCoreTests: XCTestCase {
    func testInMemoryRepositoryFetch() async throws {
        let patient = Patient(name: "Naveen", email: "naveen@example.test", age: 29)
        let repository = InMemoryPatientRepository(seed: [patient])
        let fetched = try await repository.fetchPatient(id: patient.id)
        XCTAssertEqual(fetched, patient)
    }

    func testSearchReturnsMatchingPatient() async throws {
        let patient = Patient(name: "Ramesh", email: "ramesh@example.test", age: 41)
        let repository = InMemoryPatientRepository(seed: [patient])
        let results = try await repository.searchPatients(matching: "ram")
        XCTAssertEqual(results, [patient])
    }

    @MainActor
    func testViewModelLoadsPatient() async {
        let patient = Patient(name: "yogish", email: "yogish@example.test", age: 35)
        let repository = InMemoryPatientRepository(seed: [patient])
        let viewModel = PatientViewModel(repository: repository)
        await viewModel.load(patientID: patient.id)
        XCTAssertEqual(viewModel.state, .loaded(patient))
    }
}
