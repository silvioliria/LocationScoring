import Foundation
import SwiftData

/// Service to clean up corrupted data and resolve SwiftData issues
@MainActor
class DataCleanupService: ObservableObject {
    private let modelContext: ModelContext
    private let locationWrapper: LocationWrapper
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        self.locationWrapper = LocationWrapper(modelContext: modelContext)
    }
    
    /// Cleans up corrupted data and validates all locations
    func cleanupCorruptedData() async throws {
        print("🧹 Starting data cleanup...")
        
        // Use the LocationWrapper for safe operations
        let locations = try locationWrapper.safeFetchLocations()
        print("📊 Found \(locations.count) locations to validate")
        
        // The LocationWrapper already handles validation and repair
        // Just report the results
        let validationResult = try locationWrapper.validateAllLocations()
        
        print("🧹 Data cleanup completed:")
        print("   - Valid locations: \(validationResult.validLocations)")
        print("   - Fixed locations: \(validationResult.corruptedLocations)")
    }
    
    /// Attempts to fix a corrupted location
    private func fixCorruptedLocation(_ location: Location) async throws -> Bool {
        // Check if ID is corrupted
        if location.id == UUID.init() {
            // Generate a new valid ID
            location.id = UUID()
            print("   🔧 Generated new ID for location: \(location.name)")
        }
        
        // Check if name is empty
        if location.name.isEmpty {
            location.name = "Unknown Location"
            print("   🔧 Fixed empty name for location")
        }
        
        // Check if address is empty
        if location.address.isEmpty {
            location.address = "Unknown Address"
            print("   🔧 Fixed empty address for location")
        }
        
        // Check if locationType is valid (it's non-optional, so we just ensure it has a valid type)
        if location.locationType.type.rawValue.isEmpty {
            // Create a default location type
            location.locationType = LocationType(type: .office)
            print("   🔧 Created default location type for location")
        }
        
        // Location is now considered valid after repair
        return true
    }
    
    /// Completely resets the data store (use with caution!)
    func resetDataStore() async throws {
        print("🗑️ Resetting data store...")
        
        // Delete all locations
        let locations = try modelContext.fetch(FetchDescriptor<Location>())
        for location in locations {
            modelContext.delete(location)
        }
        
        // Delete all other models
        let generalMetrics = try modelContext.fetch(FetchDescriptor<GeneralMetrics>())
        for metric in generalMetrics {
            modelContext.delete(metric)
        }
        
        let financials = try modelContext.fetch(FetchDescriptor<Financials>())
        for financial in financials {
            modelContext.delete(financial)
        }
        
        let scorecards = try modelContext.fetch(FetchDescriptor<Scorecard>())
        for scorecard in scorecards {
            modelContext.delete(scorecard)
        }
        
        // Save changes
        try modelContext.save()
        
        print("✅ Data store reset completed")
    }
    
    /// Validates the entire data store
    func validateDataStore() async throws -> DataStoreValidationResult {
        print("🔍 Validating data store...")
        
        // Use the LocationWrapper for safe validation
        let validationResult = try locationWrapper.validateAllLocations()
        
        print("🔍 Data store validation completed:")
        print("   - Valid locations: \(validationResult.validLocations)")
        print("   - Corrupted locations: \(validationResult.corruptedLocations)")
        
        return DataStoreValidationResult(
            totalLocations: validationResult.totalLocations,
            validLocations: validationResult.validLocations,
            corruptedLocations: validationResult.corruptedLocations,
            locationResults: []
        )
    }
    
    /// Validates a single location
    private func validateLocation(_ location: Location) -> IndividualLocationValidationResult {
        let issues = getLocationIssues(location)
        let isValid = issues.isEmpty
        
        return IndividualLocationValidationResult(
            id: location.id,
            name: location.name,
            isValid: isValid,
            issues: issues
        )
    }
    
    /// Gets a list of issues for a location
    private func getLocationIssues(_ location: Location) -> [String] {
        var issues: [String] = []
        
        if location.id == UUID.init() {
            issues.append("Invalid ID")
        }
        
        if location.name.isEmpty {
            issues.append("Empty name")
        }
        
        if location.address.isEmpty {
            issues.append("Empty address")
        }
        
        if location.locationType.type.rawValue.isEmpty {
            issues.append("Missing location type")
        }
        
        return issues
    }
}


