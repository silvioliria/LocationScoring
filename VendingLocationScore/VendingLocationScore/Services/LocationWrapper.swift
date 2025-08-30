import Foundation
import SwiftData

/// Wrapper service that provides safe access to Location objects
/// This prevents fatal errors by validating data before SwiftData operations
@MainActor
class LocationWrapper: ObservableObject {
    private let modelContext: ModelContext
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }
    
    /// Safely fetches locations with validation
    func safeFetchLocations() throws -> [Location] {
        do {
            let locations = try modelContext.fetch(FetchDescriptor<Location>())
            
            // Validate each location before returning
            var validLocations: [Location] = []
            var corruptedLocations: [Location] = []
            
            for location in locations {
                if location.validateBeforeOperation() {
                    validLocations.append(location)
                } else {
                    corruptedLocations.append(location)
                    print("⚠️ Found corrupted location during fetch: \(location.name)")
                }
            }
            
            // Attempt to repair corrupted locations
            if !corruptedLocations.isEmpty {
                print("🔧 Attempting to repair \(corruptedLocations.count) corrupted locations...")
                
                for location in corruptedLocations {
                    location.forceValidationAndRepair()
                    
                    // Check if repair was successful
                    if location.validateBeforeOperation() {
                        validLocations.append(location)
                        print("✅ Successfully repaired location: \(location.name)")
                    } else {
                        print("❌ Failed to repair location: \(location.name), removing...")
                        modelContext.delete(location)
                    }
                }
                
                // Save changes after repairs
                try modelContext.save()
                print("🔧 Location repair completed")
            }
            
            return validLocations
            
        } catch {
            print("❌ Error fetching locations: \(error)")
            throw error
        }
    }
    
    /// Safely saves a location with validation
    func safeSaveLocation(_ location: Location) throws {
        // Validate location before saving
        if !location.validateBeforeOperation() {
            print("⚠️ Location validation failed before save: \(location.name)")
            location.forceValidationAndRepair()
            
            // Check if repair was successful
            if !location.validateBeforeOperation() {
                print("❌ Location still invalid after repair, cannot save: \(location.name)")
                throw LocationError.validationFailed
            }
        }
        
        do {
            modelContext.insert(location)
            try modelContext.save()
            print("✅ Location saved successfully: \(location.name)")
        } catch {
            print("❌ Error saving location: \(error)")
            throw error
        }
    }
    
    /// Safely updates a location with validation
    func safeUpdateLocation(_ location: Location) throws {
        // Validate location before updating
        if !location.validateBeforeOperation() {
            print("⚠️ Location validation failed before update: \(location.name)")
            location.forceValidationAndRepair()
            
            // Check if repair was successful
            if !location.validateBeforeOperation() {
                print("❌ Location still invalid after repair, cannot update: \(location.name)")
                throw LocationError.validationFailed
            }
        }
        
        do {
            try modelContext.save()
            print("✅ Location updated successfully: \(location.name)")
        } catch {
            print("❌ Error updating location: \(error)")
            throw error
        }
    }
    
    /// Safely deletes a location
    func safeDeleteLocation(_ location: Location) throws {
        do {
            modelContext.delete(location)
            try modelContext.save()
            print("✅ Location deleted successfully: \(location.name)")
        } catch {
            print("❌ Error deleting location: \(error)")
            throw error
        }
    }
    
    /// Performs a safe operation on a location
    func safeOperation<T>(on location: Location, operation: (Location) throws -> T) throws -> T {
        // Validate location before operation
        if !location.validateBeforeOperation() {
            print("⚠️ Location validation failed before operation: \(location.name)")
            location.forceValidationAndRepair()
            
            // Check if repair was successful
            if !location.validateBeforeOperation() {
                print("❌ Location still invalid after repair, cannot perform operation: \(location.name)")
                throw LocationError.validationFailed
            }
        }
        
        do {
            let result = try operation(location)
            return result
        } catch {
            print("❌ Error during location operation: \(error)")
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
            let isValid = location.validateBeforeOperation()
            if isValid {
                validCount += 1
            } else {
                corruptedCount += 1
            }
            
            results.append(IndividualLocationValidationResult(
                id: location.safeId,
                name: location.name,
                isValid: isValid,
                issues: getLocationIssues(location)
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
    case saveFailed
    case updateFailed
    case deleteFailed
    
    var errorDescription: String? {
        switch self {
        case .validationFailed:
            return "Location validation failed"
        case .saveFailed:
            return "Failed to save location"
        case .updateFailed:
            return "Failed to update location"
        case .deleteFailed:
            return "Failed to delete location"
        }
    }
}


