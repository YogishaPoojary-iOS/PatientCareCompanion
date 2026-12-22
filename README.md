# AI Patient Care App – Patient API Integration

A platform-neutral Swift 6 module implementing clean architecture, MVVM, dependency injection, and asynchronous `URLSession` networking for patient data management.

> ⚠️ **Healthcare Safety & Privacy Disclaimer**  
> This is an **educational prototype**, not a clinical system.

## 📋 Table of Contents
- [Features](#-features)
- [Architecture](#-architecture)
- [Getting Started](#-getting-started)
- [Backend Integration](#-backend-integration)
- [Retry & Error Handling](#-retry--error-handling)
- [Platform Support](#-platform-support)

---

## ✨ Features
* **Domain & Data Layer:** `Patient` `Codable` domain model paired with a clean `PatientRepository` abstraction.
* **Async Networking:** `PatientAPIRepository` built with `URLSession` and Swift `async/await`.
* **Security-First Auth:** Runtime Bearer-token injection (zero hardcoded secrets).
* **CRUD & Search Endpoints:** Support for fetching (`GET`), updating (`PUT`), and querying patients.
* **Resilient Requests:** HTTP status validation, `404` error mapping, and bounded exponential/increasing retries for transient failures.
* **Offline & Testing Support:** Thread-safe `actor`-based `InMemoryPatientRepository`, `XCTest` starter suite.
* **Clean Architecture:** Decoupled Use Cases, MVVM `PatientViewModel`, and centralized Dependency Injection (`DependencyContainer`).

---

## 🏗 Architecture

The project follows Clean Architecture and MVVM principles to decouple business logic from data sources:

```text
┌───────────────────┐     ┌───────────────┐     ┌─────────────────────────────┐
│ PatientViewModel  │ ──▶ │   Use Cases   │ ──▶ │ PatientRepository (Protocol)│
└───────────────────┘     └───────────────┘     └──────────────┬──────────────┘
                                                               │
                                       ┌───────────────────────┴───────────────────────┐
                                       ▼                                               ▼
                        ┌─────────────────────────────┐                 ┌─────────────────────────────┐
                        │    PatientAPIRepository     │                 │  InMemoryPatientRepository  │
                        │   (Live URLSession API)     │                 │  (Actor / Offline & Tests)  │
                        └─────────────────────────────┘                 └─────────────────────────────┘
```

* **`DependencyContainer`** acts as the composition root, selecting either the live API or in-memory repository.
* **ViewModels & Use Cases** remain completely agnostic to where the data originates.

---

## 🚀 Getting Started

### Local CLI Execution
The demo uses fictional data and the in-memory repository by default, allowing it to run out of the box without a live backend:

```bash
# Run the demo executable
swift run PatientCareAppDemo

# Run the XCTest suite
swift test
```

## 🔌 Backend Integration

### Expected API Contract
To connect a live backend, your server must implement the following REST endpoints:

| Method | Endpoint | Description | Expected Response |
| :--- | :--- | :--- | :--- |
| `GET` | `/patients/{uuid}` | Fetch a single patient | Single `Patient` JSON object |
| `PUT` | `/patients/{uuid}` | Update/save a patient | Saved `Patient` JSON object |
| `GET` | `/patients?query=...` | Search patients | Array of `Patient` JSON objects |

#### Example JSON Payload
```json
{
  "id": "00000000-0000-0000-0000-000000000001",
  "name": "Yogisha Poojary",
  "email": "yogisha@example.test",
  "age": 35
}
```

### App Composition Setup
Inject your HTTPS endpoint and runtime access token into the `DependencyContainer`:

```swift
import Foundation

let config = PatientAPIConfiguration(
    baseURL: URL(string: "https://YOUR-BACKEND.example/api")!,
    bearerToken: accessToken
)

let dependencies = DependencyContainer(apiConfiguration: config)
```

## 🔄 Retry & Error Handling

* **Automatic Retries:** `PatientAPIRepository` automatically retries transient network failures and HTTP `5xx` server errors up to `maxRetries` (default: `2`) using a short, increasing delay.
* **Client Errors:** Standard HTTP `4xx` responses fail fast without retrying (`404` responses are mapped to domain-specific not-found errors).
---
