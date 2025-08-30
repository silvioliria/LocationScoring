import Foundation
import SwiftData
import os.log

/// Service to handle SwiftData fatal errors and prevent app crashes
@MainActor
class SwiftDataErrorHandler: ObservableObject {
    private let logger = Logger(subsystem: "VendingLocationScore", category: "SwiftDataErrorHandler")
    private let modelContext: ModelContext
    
    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        setupErrorHandling()
    }
    
    /// Sets up error handling for SwiftData operations
    private func setupErrorHandling() {
        // SwiftData doesn't have the same notification system as Core Data
        // We'll use a different approach for error handling
        logger.info("SwiftData error handler initialized")
    }
    
    /// Handles save errors
    func handleSaveError(_ error: Error) {
        logger.error("Handling save error: \(error.localizedDescription)")
        
        // Try to recover from the error
        if let nsError = error as NSError? {
            switch nsError.code {
            case 134060: // SwiftData validation error (approximate)
                logger.error("Validation error - attempting to fix corrupted data")
                fixCorruptedData()
            case 134030: // SwiftData constraint error (approximate)
                logger.error("Constraint error - attempting to resolve conflicts")
                resolveConstraintConflicts()
            default:
                logger.error("Unknown save error: \(nsError.code)")
                attemptGeneralRecovery()
            }
        }
    }
    
    /// Attempts to fix corrupted data
    private func fixCorruptedData() {
        logger.info("Attempting to fix corrupted data")
        
        do {
            // Fetch all locations and validate them
            let locations = try modelContext.fetch(FetchDescriptor<Location>())
            
            for location in locations {
                // Basic validation - check for empty names or addresses
                if location.name.isEmpty || location.address.isEmpty {
                    logger.warning("Found location with missing data: \(location.name)")
                    // Set default values if needed
                    if location.name.isEmpty {
                        location.name = "Unknown Location"
                    }
                    if location.address.isEmpty {
                        location.address = "Unknown Address"
                    }
                }
            }
            
            // Try to save again
            try modelContext.save()
            logger.info("Successfully fixed and saved corrupted data")
            
        } catch {
            logger.error("Failed to fix corrupted data: \(error.localizedDescription)")
            // If we can't fix it, we might need to reset the data store
            handleUnrecoverableError(error)
        }
    }
    
    /// Attempts to resolve constraint conflicts
    private func resolveConstraintConflicts() {
        logger.info("Attempting to resolve constraint conflicts")
        
        // For constraint conflicts, we might need to merge changes
        // This is a simplified approach - in a real app you might want more sophisticated conflict resolution
        
        do {
            try modelContext.save()
            logger.info("Successfully resolved constraint conflicts")
        } catch {
            logger.error("Failed to resolve constraint conflicts: \(error.localizedDescription)")
            handleUnrecoverableError(error)
        }
    }
    
    /// Attempts general recovery
    private func attemptGeneralRecovery() {
        logger.info("Attempting general recovery")
        
        // Try to rollback and save again
        modelContext.rollback()
        
        do {
            try modelContext.save()
            logger.info("General recovery successful")
        } catch {
            logger.error("General recovery failed: \(error.localizedDescription)")
            handleUnrecoverableError(error)
        }
    }
    
    /// Handles unrecoverable errors
    private func handleUnrecoverableError(_ error: Error) {
        logger.error("Unrecoverable error: \(error.localizedDescription)")
        
        // At this point, we might need to reset the data store
        // This is a last resort option
        logger.warning("Data store may need to be reset due to unrecoverable error")
        
        // Post notification that the app needs to handle this
        NotificationCenter.default.post(
            name: NSNotification.Name("SwiftDataUnrecoverableError"),
            object: error
        )
    }
    
    /// Safely performs a SwiftData operation with error handling
    func safeOperation<T>(_ operation: () throws -> T) -> T? {
        do {
            return try operation()
        } catch {
            logger.error("Operation failed: \(error.localizedDescription)")
            handleSaveError(error)
            return nil
        }
    }
    
    /// Safely saves the context
    func safeSave() -> Bool {
        do {
            try modelContext.save()
            return true
        } catch {
            logger.error("Save failed: \(error.localizedDescription)")
            handleSaveError(error)
            return false
        }
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
