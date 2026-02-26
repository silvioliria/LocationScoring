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
        DebugLog.log("🧹 Starting data cleanup...")
        
        // Use the LocationWrapper for safe operations
        let locations = try locationWrapper.safeFetchLocations()
        DebugLog.log("📊 Found \(locations.count) locations to validate")
        
        // The LocationWrapper already handles validation and repair
        // Just report the results
        let validationResult = try locationWrapper.validateAllLocations()
        
        DebugLog.log("🧹 Data cleanup completed:")
        DebugLog.log("   - Valid locations: \(validationResult.validLocations)")
        DebugLog.log("   - Fixed locations: \(validationResult.corruptedLocations)")
    }
    
    /// Attempts to fix a corrupted location
    private func fixCorruptedLocation(_ location: Location) async throws -> Bool {
        // Check if ID is corrupted
        if location.id == UUID.init() {
            // Generate a new valid ID
            location.id = UUID()
            DebugLog.log("   🔧 Generated new ID for location: \(location.name)")
        }
        
        // Check if name is empty
        if location.name.isEmpty {
            location.name = "Unknown Location"
            DebugLog.log("   🔧 Fixed empty name for location")
        }
        
        // Check if address is empty
        if location.address.isEmpty {
            location.address = "Unknown Address"
            DebugLog.log("   🔧 Fixed empty address for location")
        }
        
        // Check if locationType is valid (it's non-optional, so we just ensure it has a valid type)
        if location.locationType.type.rawValue.isEmpty {
            // Create a default location type
            location.locationType = LocationType(type: .office)
            DebugLog.log("   🔧 Created default location type for location")
        }
        
        // Location is now considered valid after repair
        return true
    }
    
    /// Completely resets the data store (use with caution!)
    func resetDataStore() async throws {
        DebugLog.log("🗑️ Resetting data store...")
        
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
        
        DebugLog.log("✅ Data store reset completed")
    }
    
    /// Validates the entire data store
    func validateDataStore() async throws -> DataStoreValidationResult {
        DebugLog.log("🔍 Validating data store...")
        
        // Use the LocationWrapper for safe validation
        let validationResult = try locationWrapper.validateAllLocations()
        
        DebugLog.log("🔍 Data store validation completed:")
        DebugLog.log("   - Valid locations: \(validationResult.validLocations)")
        DebugLog.log("   - Corrupted locations: \(validationResult.corruptedLocations)")
        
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


