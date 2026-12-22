import Foundation

public struct Patient: Identifiable, Codable, Equatable, Sendable {
    public let id: UUID
    public var name: String
    public var email: String
    public var age: Int

    public init(id: UUID = UUID(), name: String, email: String, age: Int) {
        self.id = id
        self.name = name
        self.email = email
        self.age = age
    }
}
