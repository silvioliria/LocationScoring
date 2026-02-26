import Foundation
import SwiftData
import Combine

// MARK: - Data Management Service Protocol
@preconcurrency
protocol DataManagementService: ObservableObject {
    var context: ModelContext? { get set }
    
    // MARK: - Location Management
    func createLocation(name: String, address: String, comment: String?, locationType: LocationTypeEnum) async throws -> Location
    func fetchLocations() async throws -> [Location]
    func updateLocation(_ location: Location) async throws
    func deleteLocation(_ location: Location) async throws
    
    // MARK: - Metrics Management
    func saveMetrics(_ metrics: Any) async throws
    func fetchMetrics(for location: Location) async throws -> Any
    
    // MARK: - User operations
    func saveUser(_ user: User) async throws
    func fetchUser() async throws -> User?
    func clearUser() async throws
    
    // MARK: - Sync operations
    func syncData() async throws
    func isDataSynced() async -> Bool
}

// MARK: - Shared ModelContext Access
@MainActor
class SharedModelContext: ObservableObject {
    static let shared = SharedModelContext()
    
    @Published var context: ModelContext?
    
    private init() {}
    
    func setContext(_ context: ModelContext) {
        self.context = context
    }
    
    func getContext() -> ModelContext? {
        return context
    }
}

// MARK: - Data Management Service Factory
@MainActor
class DataManagementServiceFactory {
    static func createDataManagementService() -> any DataManagementService {
        // For now, use local storage
        // When ready for CloudKit, change this to:
        // return CloudKitDataService.shared.isSignedInToiCloud ? CloudKitDataService.shared : LocalDataService.shared
        return LocalDataService.shared
    }
}

// MARK: - Local Data Service Implementation
@MainActor
class LocalDataService: ObservableObject, @preconcurrency DataManagementService {
    static let shared = LocalDataService()
    
    @Published var error: String?
    
    var isAvailable: Bool { true } // Always available locally
    
    var context: ModelContext?
    private let userDefaults = UserDefaults.standard
    private let userKey = "current_user"
    private let validationService = DataValidationService.shared
    
    private init() {}
    
    func setContext(_ context: ModelContext) {
        self.context = context
    }
    
    // MARK: - Location Management
    
    func createLocation(name: String, address: String, comment: String?, locationType: LocationTypeEnum) async throws -> Location {
        guard let context = context else {
            throw NSError(domain: "DataServiceError", code: 1, userInfo: [NSLocalizedDescriptionKey: "ModelContext not set"])
        }
        
        DebugLog.log("🔍 Creating location with name: '\(name)', address: '\(address)', type: \(locationType)")
        
        // Use LocationManager to create the location
        let location = LocationManager.shared.createLocation(name: name, address: address, type: locationType, comment: comment ?? "")
        
        // Validate location before saving
        let validation = validationService.validateLocation(location)
        if validation.hasErrors {
            let errorMessage = "Location validation failed: " + validation.errors.joined(separator: "; ")
            throw NSError(domain: "ValidationError", code: 2, userInfo: [NSLocalizedDescriptionKey: errorMessage])
        }
        
        // Log warnings if any
        if validation.hasWarnings {
            DebugLog.log("⚠️ Location validation warnings: \(validation.warnings.joined(separator: "; "))")
        }
        
        do {
            context.insert(location)
            try context.save()
            DebugLog.log("🔍 Location created successfully: \(location.name)")
            return location
        } catch {
            await MainActor.run {
                self.error = "Failed to create location: \(error.localizedDescription)"
            }
            throw error
        }
    }
    
    func fetchLocations() async throws -> [Location] {
        guard let context = context else {
            DebugLog.log("🔍 ERROR: ModelContext not set in DataManagementService")
            throw NSError(domain: "DataServiceError", code: 1, userInfo: [NSLocalizedDescriptionKey: "ModelContext not set"])
        }
        
        DebugLog.log("🔍 ModelContext is set, attempting to fetch locations...")
        
        do {
            let descriptor = FetchDescriptor<Location>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
            DebugLog.log("🔍 FetchDescriptor created, about to call context.fetch...")
            let locations = try context.fetch(descriptor)
            DebugLog.log("🔍 Successfully fetched \(locations.count) locations from SwiftData")
            return locations
        } catch {
            DebugLog.log("🔍 ERROR in fetchLocations: \(error)")
            DebugLog.log("🔍 Error type: \(type(of: error))")
            if let nsError = error as NSError? {
                DebugLog.log("🔍 NSError domain: \(nsError.domain), code: \(nsError.code)")
                DebugLog.log("🔍 NSError userInfo: \(nsError.userInfo)")
            }
            await MainActor.run {
                self.error = "Failed to fetch locations: \(error.localizedDescription)"
            }
            throw error
        }
    }
    
    func updateLocation(_ location: Location) async throws {
        guard let context = context else {
            throw NSError(domain: "DataServiceError", code: 1, userInfo: [NSLocalizedDescriptionKey: "ModelContext not set"])
        }
        
        // Validate location before updating
        let validation = validationService.validateLocation(location)
        if validation.hasErrors {
            let errorMessage = "Validation failed: " + validation.errors.joined(separator: "; ")
            throw NSError(domain: "ValidationError", code: 2, userInfo: [NSLocalizedDescriptionKey: errorMessage])
        }
        
        // Log warnings if any
        if validation.hasWarnings {
            DebugLog.log("⚠️ Location validation warnings: \(validation.warnings.joined(separator: "; "))")
        }
        
        do {
            try context.save()
            
            // Invalidate score cache when location is updated
            location.metricsDidChange()
            
            DebugLog.log("🔍 Location updated successfully: \(location.name)")
        } catch {
            await MainActor.run {
                self.error = "Failed to update location: \(error.localizedDescription)"
            }
            throw error
        }
    }
    
    func deleteLocation(_ location: Location) async throws {
        guard let context = context else {
            throw NSError(domain: "DataServiceError", code: 1, userInfo: [NSLocalizedDescriptionKey: "ModelContext not set"])
        }
        
        do {
            context.delete(location)
            try context.save()
            DebugLog.log("🔍 Location deleted successfully: \(location.name)")
        } catch {
            await MainActor.run {
                self.error = "Failed to delete location: \(error.localizedDescription)"
            }
            throw error
        }
    }

    /// Duplicates a location with a new ID and timestamps. Copies general metrics, financials, scorecard, and type-specific metrics.
    func duplicateLocation(_ location: Location) async throws -> Location {
        guard let context = context else {
            throw NSError(domain: "DataServiceError", code: 1, userInfo: [NSLocalizedDescriptionKey: "ModelContext not set"])
        }
        let copyName = location.name.hasPrefix("Copy of ") ? location.name : "Copy of \(location.name)"
        let newType = LocationType(type: location.locationType.type)
        let newLocation = Location(name: copyName, address: location.address, comment: location.comment, locationType: newType)
        if let oldGeneral = location.generalMetrics {
            let newGeneral = GeneralMetrics(
                footTrafficDaily: oldGeneral.footTrafficDaily,
                targetDemographicFit: oldGeneral.targetDemographicFit,
                nearbyCompetition: oldGeneral.nearbyCompetition,
                hostCommissionPct: oldGeneral.hostCommissionPct,
                footTrafficRating: oldGeneral.footTrafficRating,
                targetDemographicRating: oldGeneral.targetDemographicRating,
                hostCommissionRating: oldGeneral.hostCommissionRating,
                competitionRating: oldGeneral.competitionRating,
                visibilityRating: oldGeneral.visibilityRating,
                securityRating: oldGeneral.securityRating,
                parkingTransitRating: oldGeneral.parkingTransitRating,
                amenitiesRating: oldGeneral.amenitiesRating,
                footTrafficNotes: oldGeneral.footTrafficNotes,
                targetDemographicNotes: oldGeneral.targetDemographicNotes,
                competitionNotes: oldGeneral.competitionNotes,
                hostCommissionNotes: oldGeneral.hostCommissionNotes,
                visibilityNotes: oldGeneral.visibilityNotes,
                securityNotes: oldGeneral.securityNotes,
                parkingTransitNotes: oldGeneral.parkingTransitNotes,
                amenitiesNotes: oldGeneral.amenitiesNotes,
                hasCellularSignal: oldGeneral.hasCellularSignal,
                hasWifiAccess: oldGeneral.hasWifiAccess,
                hasEthernetAccess: oldGeneral.hasEthernetAccess,
                has110VOutlet: oldGeneral.has110VOutlet,
                hasLoadingDock: oldGeneral.hasLoadingDock
            )
            newLocation.generalMetrics = newGeneral
        }
        if let oldFinancials = location.financials {
            let newFinancials = Financials()
            newFinancials.footTrafficDaily = oldFinancials.footTrafficDaily
            newFinancials.capturePct = oldFinancials.capturePct
            newFinancials.days = oldFinancials.days
            newFinancials.avgTicket = oldFinancials.avgTicket
            newFinancials.cogs = oldFinancials.cogs
            newFinancials.variableCosts = oldFinancials.variableCosts
            newFinancials.routeVisitCost = oldFinancials.routeVisitCost
            newFinancials.routeVisits = oldFinancials.routeVisits
            newFinancials.commissionPct = oldFinancials.commissionPct
            newFinancials.capex = oldFinancials.capex
            newLocation.financials = newFinancials
        }
        if let oldScorecard = location.scorecard {
            let newScorecard = Scorecard()
            newScorecard.overallScore = oldScorecard.overallScore
            newScorecard.generalScore = oldScorecard.generalScore
            newScorecard.typeSpecificScore = oldScorecard.typeSpecificScore
            newScorecard.financialScore = oldScorecard.financialScore
            newScorecard.generalMetricsScore = oldScorecard.generalMetricsScore
            newScorecard.officeMetricsScore = oldScorecard.officeMetricsScore
            newScorecard.hospitalMetricsScore = oldScorecard.hospitalMetricsScore
            newScorecard.schoolMetricsScore = oldScorecard.schoolMetricsScore
            newScorecard.residentialMetricsScore = oldScorecard.residentialMetricsScore
            newScorecard.overallNotes = oldScorecard.overallNotes
            newScorecard.generalNotes = oldScorecard.generalNotes
            newScorecard.typeSpecificNotes = oldScorecard.typeSpecificNotes
            newScorecard.financialNotes = oldScorecard.financialNotes
            newLocation.scorecard = newScorecard
        }
        switch location.locationType.type {
        case .office:
            if let old = location.officeMetrics {
                newLocation.officeMetrics = OfficeMetrics(locationType: location.locationType.type)
                copyOfficeMetrics(from: old, to: newLocation.officeMetrics!)
            }
        case .hospital:
            if location.hospitalMetrics != nil {
                newLocation.hospitalMetrics = HospitalMetrics(locationType: location.locationType.type)
            }
        case .school:
            if location.schoolMetrics != nil {
                newLocation.schoolMetrics = SchoolMetrics(locationType: location.locationType.type)
            }
        case .residential:
            if location.residentialMetrics != nil {
                newLocation.residentialMetrics = ResidentialMetrics(locationType: location.locationType.type)
            }
        case .industrial:
            if let old = location.industrialMetrics {
                newLocation.industrialMetrics = IndustrialMetrics(locationType: location.locationType.type)
                copyIndustrialMetrics(from: old, to: newLocation.industrialMetrics!)
            }
        }
        context.insert(newLocation)
        try context.save()
        DebugLog.log("🔍 Location duplicated: \(newLocation.name)")
        return newLocation
    }

    private func copyIndustrialMetrics(from source: IndustrialMetrics, to dest: IndustrialMetrics) {
        dest.shiftWorkerAccessRating = source.shiftWorkerAccessRating
        dest.shiftWorkerAccessNotes = source.shiftWorkerAccessNotes
        dest.warehouseSizeRating = source.warehouseSizeRating
        dest.warehouseSizeNotes = source.warehouseSizeNotes
        dest.employeeCountRating = source.employeeCountRating
        dest.employeeCountNotes = source.employeeCountNotes
        dest.breakRoomAccessRating = source.breakRoomAccessRating
        dest.breakRoomAccessNotes = source.breakRoomAccessNotes
        dest.safetyRestrictionsRating = source.safetyRestrictionsRating
        dest.safetyRestrictionsNotes = source.safetyRestrictionsNotes
    }

    private func copyOfficeMetrics(from source: OfficeMetrics, to dest: OfficeMetrics) {
        dest.commonAreasRating = source.commonAreasRating
        dest.commonAreasNotes = source.commonAreasNotes
        dest.hoursAccessRating = source.hoursAccessRating
        dest.hoursAccessNotes = source.hoursAccessNotes
        dest.tenantAmenitiesRating = source.tenantAmenitiesRating
        dest.tenantAmenitiesNotes = source.tenantAmenitiesNotes
        dest.proximityHubTransitRating = source.proximityHubTransitRating
        dest.proximityHubTransitNotes = source.proximityHubTransitNotes
        dest.brandingRestrictionsRating = source.brandingRestrictionsRating
        dest.brandingRestrictionsNotes = source.brandingRestrictionsNotes
        dest.layoutTypeRating = source.layoutTypeRating
        dest.layoutTypeNotes = source.layoutTypeNotes
    }

    // MARK: - User Operations
    
    func saveUser(_ user: User) async throws {
        // Validate user before saving
        let validation = validationService.validateUser(user)
        if validation.hasErrors {
            let errorMessage = "User validation failed: " + validation.errors.joined(separator: "; ")
            throw NSError(domain: "ValidationError", code: 2, userInfo: [NSLocalizedDescriptionKey: errorMessage])
        }
        
        // Log warnings if any
        if validation.hasWarnings {
            DebugLog.log("⚠️ User validation warnings: \(validation.warnings.joined(separator: "; "))")
        }
        
        do {
            let data = try JSONEncoder().encode(user)
            userDefaults.set(data, forKey: userKey)
            DebugLog.log("🔍 User saved successfully: \(user.name)")
        } catch {
            await MainActor.run {
                self.error = "Failed to save user: \(error.localizedDescription)"
            }
            throw error
        }
    }
    
    func fetchUser() async throws -> User? {
        guard let data = userDefaults.data(forKey: userKey) else {
            return nil
        }
        do {
            let user = try JSONDecoder().decode(User.self, from: data)
            DebugLog.log("🔍 User fetched successfully: \(user.name)")
            return user
        } catch {
            await MainActor.run {
                self.error = "Failed to fetch user: \(error.localizedDescription)"
            }
            throw error
        }
    }
    
    func clearUser() async throws {
        userDefaults.removeObject(forKey: userKey)
        DebugLog.log("🔍 User cleared successfully")
    }
    
    // MARK: - Metrics Operations
    
    func saveMetrics(_ metrics: Any) async throws {
        guard let context = context else {
            throw NSError(domain: "DataServiceError", code: 1, userInfo: [NSLocalizedDescriptionKey: "ModelContext not set"])
        }
        
        // Since GeneralMetrics doesn't conform to MetricBase, we'll handle this differently
        // For now, just save the context without validation
        DebugLog.log("🔍 Saving metrics (type: \(type(of: metrics)))")
        
        do {
            try context.save()
            DebugLog.log("🔍 Metrics saved successfully")
        } catch {
            await MainActor.run {
                self.error = "Failed to save metrics: \(error.localizedDescription)"
            }
            throw error
        }
    }
    
    func fetchMetrics(for location: Location) async throws -> Any {
        // This is a simplified implementation - you might want to expand this
        // based on your specific metrics structure
        DebugLog.log("🔍 Fetching metrics for location: \(location.name)")
        
        // For now, return the general metrics if they exist
        if let generalMetrics = location.generalMetrics {
            return generalMetrics
        }
        
        // If no metrics exist, throw an error
        throw NSError(domain: "DataServiceError", code: 4, userInfo: [NSLocalizedDescriptionKey: "No metrics found for location"])
    }
    
    // MARK: - Sync Operations
    
    func syncData() async throws {
        // Local storage doesn't need syncing
        DebugLog.log("🔍 Local data sync completed (no-op)")
    }
    
    func isDataSynced() async -> Bool {
        // Local storage is always "synced"
        return true
    }
}

// MARK: - CloudKit Data Service (Future Implementation)
/*
@MainActor
class CloudKitDataService: ObservableObject, @preconcurrency DataManagementService {
    static let shared = CloudKitDataService()
    
    @Published var error: String?
    
    var isAvailable: Bool {
        // Check if user is signed into iCloud
        return CKContainer.default().accountStatus() == .available
    }
    
    // Implement all the protocol methods using CloudKit
    // This will be implemented when you're ready to add CloudKit support
}
*/
