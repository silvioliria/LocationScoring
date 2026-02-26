import Foundation
import SwiftData

/// Wrapper service that provides safe access to Location objects
/// This service handles basic data integrity without blocking validation
@MainActor
class LocationWrapper: ObservableObject {
    private let modelContext: ModelContext
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    /// Safely fetches locations
    func safeFetchLocations() throws -> [Location] {
        do {
            let locations = try modelContext.fetch(FetchDescriptor<Location>())
            
            // Basic data integrity check - ensure names and addresses are not empty
            var validLocations: [Location] = []
            
            for location in locations {
                // Set default values if needed
                if location.name.isEmpty {
                    location.name = "Unknown Location"
                }
                if location.address.isEmpty {
                    location.address = "Unknown Address"
                }
                validLocations.append(location)
            }
            
            return validLocations
            
        } catch {
            DebugLog.log("❌ Error fetching locations: \(error)")
            throw error
        }
    }
    
    /// Safely saves a location
    func safeSaveLocation(_ location: Location) throws {
        // Ensure basic data integrity
        if location.name.isEmpty {
            location.name = "Unknown Location"
        }
        if location.address.isEmpty {
            location.address = "Unknown Address"
        }
        
        do {
            modelContext.insert(location)
            try modelContext.save()
            DebugLog.log("✅ Location saved successfully: \(location.name)")
        } catch {
            DebugLog.log("❌ Error saving location: \(error)")
            throw error
        }
    }
    
    /// Safely updates a location
    func safeUpdateLocation(_ location: Location) throws {
        // Ensure basic data integrity
        if location.name.isEmpty {
            location.name = "Unknown Location"
        }
        if location.address.isEmpty {
            location.address = "Unknown Address"
        }
        
        do {
            try modelContext.save()
            DebugLog.log("✅ Location updated successfully: \(location.name)")
        } catch {
            DebugLog.log("❌ Error updating location: \(error)")
            throw error
        }
    }
    
    /// Safely deletes a location
    func safeDeleteLocation(_ location: Location) throws {
        do {
            modelContext.delete(location)
            try modelContext.save()
            DebugLog.log("✅ Location deleted successfully: \(location.name)")
        } catch {
            DebugLog.log("❌ Error deleting location: \(error)")
            throw error
        }
    }
    
    /// Performs a safe operation on a location
    func safeOperation<T>(on location: Location, operation: (Location) throws -> T) throws -> T {
        // Ensure basic data integrity
        if location.name.isEmpty {
            location.name = "Unknown Location"
        }
        if location.address.isEmpty {
            location.address = "Unknown Address"
        }
        
        do {
            let result = try operation(location)
            return result
        } catch {
            DebugLog.log("❌ Error during location operation: \(error)")
            throw error
        }
    }
    
    /// Validates all locations in the store
    func validateAllLocations() throws -> DataStoreValidationResult {
        let locations = try safeFetchLocations()
        
        var results: [IndividualLocationValidationResult] = []
        var validCount = 0
        var corruptedCount = 0
        
        for location in locations {
            let issues = getLocationIssues(location)
            let isValid = issues.isEmpty
            
            if isValid {
                validCount += 1
            } else {
                corruptedCount += 1
            }
            
            results.append(IndividualLocationValidationResult(
                id: location.safeId,
                name: location.name,
                isValid: isValid,
                issues: issues
            ))
        }
        
        return DataStoreValidationResult(
            totalLocations: locations.count,
            validLocations: validCount,
            corruptedLocations: corruptedCount,
            locationResults: results
        )
    }
    
    /// Gets a list of issues for a location
    private func getLocationIssues(_ location: Location) -> [String] {
        var issues: [String] = []
        
        if location.id == UUID.init() || location.id.uuidString.isEmpty {
            issues.append("Invalid ID")
        }
        
        if location.name.isEmpty {
            issues.append("Empty name")
        }
        
        if location.address.isEmpty {
            issues.append("Empty address")
        }
        
        return issues
    }
}

// MARK: - Error Types

enum LocationError: Error, LocalizedError {
    case validationFailed
    
    var errorDescription: String? {
        switch self {
        case .validationFailed:
            return "Location validation failed"
        }
    }
}





