import Foundation

// MARK: - Validation Result Models

/// Result of validating a single location
struct IndividualLocationValidationResult {
    let id: UUID
    let name: String
    let isValid: Bool
    let issues: [String]
}

/// Result of validating the entire data store
struct DataStoreValidationResult {
    let totalLocations: Int
    let validLocations: Int
    let corruptedLocations: Int
    let locationResults: [IndividualLocationValidationResult]
}
