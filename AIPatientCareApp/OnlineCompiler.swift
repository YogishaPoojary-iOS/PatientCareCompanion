// Single-file offline demo for SwiftFiddle/JDoodle.
// The complete URLSession API implementation is in Sources/PatientCareCore.
import Foundation

struct Patient: Identifiable, Equatable {
    let id: UUID
    var name: String
    var email: String
    var age: Int
    init(id: UUID = UUID(), name: String, email: String, age: Int) {
        self.id = id; self.name = name; self.email = email; self.age = age
    }
}

protocol PatientRepository: Sendable {
    func fetchPatient(id: UUID) async throws -> Patient
    func savePatient(_ patient: Patient) async throws
    func searchPatients(matching query: String) async throws -> [Patient]
}

actor InMemoryPatientRepository: PatientRepository {
    private var storage: [UUID: Patient]
    init(seed: [Patient]) { storage = Dictionary(uniqueKeysWithValues: seed.map { ($0.id, $0) }) }
    func fetchPatient(id: UUID) async throws -> Patient {
        guard let value = storage[id] else { throw DemoError.notFound }
        return value
    }
    func savePatient(_ patient: Patient) async throws { storage[patient.id] = patient }
    func searchPatients(matching query: String) async throws -> [Patient] {
        storage.values.filter { query.isEmpty || $0.name.localizedCaseInsensitiveContains(query) }
    }
}
enum DemoError: Error { case notFound }

struct GetPatientUseCase: Sendable {
    let repository: any PatientRepository
    func execute(_ id: UUID) async throws -> Patient { try await repository.fetchPatient(id: id) }
}
struct UpdatePatientUseCase: Sendable {
    let repository: any PatientRepository
    func execute(_ patient: Patient) async throws { try await repository.savePatient(patient) }
}
struct SearchPatientsUseCase: Sendable {
    let repository: any PatientRepository
    func execute(_ query: String) async throws -> [Patient] {
        try await repository.searchPatients(matching: query)
    }
}

enum ViewState: Equatable {
    case idle, loading, loaded(Patient), results([Patient]), error(String)
}
@MainActor
final class PatientViewModel {
    private(set) var state: ViewState = .idle
    private let get: GetPatientUseCase
    private let update: UpdatePatientUseCase
    private let searchUseCase: SearchPatientsUseCase

    init(repository: any PatientRepository) {
        get = GetPatientUseCase(repository: repository)
        update = UpdatePatientUseCase(repository: repository)
        searchUseCase = SearchPatientsUseCase(repository: repository)
    }
    func load(_ id: UUID) async {
        state = .loading
        do { state = .loaded(try await get.execute(id)) }
        catch { state = .error("Patient not found") }
    }
    func updatePatient(_ patient: Patient) async {
        state = .loading
        do { try await update.execute(patient); state = .loaded(patient) }
        catch { state = .error("Update failed") }
    }
    func search(_ query: String) async {
        state = .loading
        do { state = .results(try await searchUseCase.execute(query)) }
        catch { state = .error("Search failed") }
    }
}

@MainActor
final class DependencyContainer {
    let viewModel: PatientViewModel
    init(seed: [Patient]) {
        let repository = InMemoryPatientRepository(seed: seed)
        viewModel = PatientViewModel(repository: repository)
    }
}

@main
struct Demo {
    @MainActor static func main() async {
        let patient = Patient(name: "Yogish", email: "yogish@example.test", age: 35)
        let dependencies = DependencyContainer(seed: [patient])
        let vm = dependencies.viewModel
        await vm.load(patient.id)
        print("LOAD:", vm.state)
        var edited = patient
        edited.age = 36
        await vm.updatePatient(edited)
        print("UPDATE:", vm.state)
        await vm.search("Yogish")
        print("SEARCH:", vm.state)
    }
}
