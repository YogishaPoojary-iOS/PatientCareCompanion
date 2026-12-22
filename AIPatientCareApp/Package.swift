// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AIPatientCareApp",
    products: [
        .library(name: "PatientCareAppCore", targets: ["PatientCareAppCore"]),
        .executable(name: "PatientCareAppDemo", targets: ["PatientCareAppDemo"])
    ],
    targets: [
        .target(name: "PatientCareAppCore"),
        .executableTarget(name: "PatientCareAppDemo", dependencies: ["PatientCareAppCore"]),
        .testTarget(name: "PatientCareCoreAppTests", dependencies: ["PatientCareAppCore"])
    ]
)
