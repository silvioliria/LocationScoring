import Foundation
import SwiftData
// import CloudKit  // Temporarily disabled for Personal Team development

// MARK: - Simplified Location Model (With SwiftData)

@Model
final class Location {
    var id: UUID
    var name: String
    var address: String
    var comment: String
    var createdAt: Date
    var updatedAt: Date
    
    // MARK: - Safe ID Access
    var safeId: UUID {
        // Defensive programming: ensure ID is never nil or invalid
        if id == UUID.init() || id.uuidString.isEmpty {
            // If somehow ID is the default UUID or empty, generate a new one
            let newId = UUID()
            id = newId
            print("⚠️ Generated new ID for location: \(name)")
            return newId
        }
        return id
    }
    
    // MARK: - Runtime Validation
    /// Validates the Location object at runtime before any SwiftData operations
    func validateBeforeOperation() -> Bool {
        // Check if ID is valid
        if id == UUID.init() || id.uuidString.isEmpty {
            print("❌ Invalid ID detected for location: \(name)")
            return false
        }
        
        // Check if name is valid
        if name.isEmpty {
            print("❌ Empty name detected for location")
            return false
        }
        
        // Check if address is valid
        if address.isEmpty {
            print("❌ Empty address detected for location")
            return false
        }
        
        return true
    }
    
    /// Forces validation and repair of the Location object
    func forceValidationAndRepair() {
        print("🔧 Force validating and repairing location: \(name)")
        
        // Fix ID if needed
        if id == UUID.init() || id.uuidString.isEmpty {
            id = UUID()
            print("   ✅ Fixed invalid ID")
        }
        
        // Fix name if needed
        if name.isEmpty {
            name = "Unknown Location"
            print("   ✅ Fixed empty name")
        }
        
        // Fix address if needed
        if address.isEmpty {
            address = "Unknown Address"
            print("   ✅ Fixed empty address")
        }
        
        print("🔧 Location validation and repair completed")
    }
    
    /// Validates and repairs the location before any metric update
    func validateBeforeMetricUpdate() -> Bool {
        print("🔍 Validating location before metric update: \(name)")
        
        // Force validation and repair first
        forceValidationAndRepair()
        
        // Additional checks for metric-related operations
        if generalMetrics == nil {
            print("   ⚠️ General metrics is nil, creating default")
            generalMetrics = GeneralMetrics()
        }
        
        // locationType is non-optional, so we just ensure it has a valid type
        if locationType.type.rawValue.isEmpty {
            print("   ⚠️ Location type is invalid, creating default")
            locationType = LocationType(type: .office)
        }
        
        // Final validation
        let isValid = validateBeforeOperation()
        print("🔍 Location validation result: \(isValid ? "✅ Valid" : "❌ Invalid")")
        
        return isValid
    }
    
    // Location type
    var locationType: LocationType
    
    // Metrics
    var generalMetrics: GeneralMetrics?
    var financials: Financials?
    var scorecard: Scorecard?
    
    // Type-specific metrics
    var officeMetrics: OfficeMetrics?
    var hospitalMetrics: HospitalMetrics?
    var schoolMetrics: SchoolMetrics?
    var residentialMetrics: ResidentialMetrics?
    
    // MARK: - Score Caching
    private var _cachedOverallScore: Double?
    private var _lastScoreCalculation: Date?
    private var _scoreCacheVersion: Int = 0
    
    init(name: String, address: String, comment: String = "", locationType: LocationType) {
        self.id = UUID()
        self.name = name
        self.address = address
        self.comment = comment
        self.locationType = locationType
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    // MARK: - Score Cache Management
    
    /// Validates that the Location object has all required properties
    var isValid: Bool {
        return id != UUID.init() && !name.isEmpty && !address.isEmpty
    }
    
    /// Invalidates the cached score when metrics change
    private func invalidateScoreCache() {
        _cachedOverallScore = nil
        _lastScoreCalculation = nil
        _scoreCacheVersion += 1
    }
    
    /// Checks if the score cache is still valid
    private var isScoreCacheValid: Bool {
        guard let _ = _cachedOverallScore,
              let lastCalculation = _lastScoreCalculation else {
            return false
        }
        
        // Cache is valid for 5 minutes
        let cacheValidityDuration: TimeInterval = 300 // 5 minutes
        return Date().timeIntervalSince(lastCalculation) < cacheValidityDuration
    }
    
    // MARK: - Getter Methods for Type-Specific Metrics
    
    func getOfficeMetrics() -> OfficeMetrics? {
        // Initialize office metrics if missing (for existing locations)
        if officeMetrics == nil && locationType.type == .office {
            if AppConfig.isDebugMode {
                print("🔧 Initializing OfficeMetrics for location: \(name)")
            }
            officeMetrics = OfficeMetrics(locationType: locationType.type)
        }
        return officeMetrics
    }
    
    func getHospitalMetrics() -> HospitalMetrics? {
        // Initialize hospital metrics if missing (for existing locations)
        if hospitalMetrics == nil && locationType.type == .hospital {
            if AppConfig.isDebugMode {
                print("🔧 Initializing HospitalMetrics for location: \(name)")
            }
            hospitalMetrics = HospitalMetrics(locationType: locationType.type)
        }
        return hospitalMetrics
    }
    
    func getSchoolMetrics() -> SchoolMetrics? {
        // Initialize school metrics if missing (for existing locations)
        if schoolMetrics == nil && locationType.type == .school {
            if AppConfig.isDebugMode {
                print("🔧 Initializing SchoolMetrics for location: \(name)")
            }
            schoolMetrics = SchoolMetrics(locationType: locationType.type)
        }
        return schoolMetrics
    }
    
    func getResidentialMetrics() -> ResidentialMetrics? {
        // Initialize residential metrics if missing (for existing locations)
        if residentialMetrics == nil && locationType.type == .residential {
            if AppConfig.isDebugMode {
                print("🔧 Initializing ResidentialMetrics for location: \(name)")
            }
            residentialMetrics = ResidentialMetrics(locationType: locationType.type)
        }
        return residentialMetrics
    }
    
    func getGeneralMetrics() -> GeneralMetrics? {
        // Initialize general metrics if missing (for existing locations)
        if generalMetrics == nil {
            if AppConfig.isDebugMode {
                print("🔧 Initializing GeneralMetrics for location: \(name)")
            }
            generalMetrics = GeneralMetrics()
        }
        return generalMetrics
    }
    
    func getFinancials() -> Financials? {
        // Initialize financials if missing (for existing locations)
        if financials == nil {
            if AppConfig.isDebugMode {
                print("🔧 Initializing Financials for location: \(name)")
            }
            financials = Financials()
        }
        return financials
    }
    
    func getScorecard() -> Scorecard? {
        // Initialize scorecard if missing (for existing locations)
        if scorecard == nil {
            if AppConfig.isDebugMode {
                print("🔧 Initializing Scorecard for location: \(name)")
            }
            scorecard = Scorecard()
        }
        return scorecard
    }
    
    // MARK: - Optimized Score Calculation with Caching
    
    /// Calculates the overall score with intelligent caching
    func calculateOverallScore() -> Double {
        // Defensive programming: check if location is valid first
        guard isValid else {
            if AppConfig.isDebugMode {
                print("⚠️ Location validation failed for: \(name)")
            }
            return 0.0
        }
        
        // Additional runtime validation before calculation
        if !validateBeforeOperation() {
            print("⚠️ Runtime validation failed for location: \(name), attempting repair...")
            forceValidationAndRepair()
            
            // If still invalid after repair, return 0
            if !validateBeforeOperation() {
                print("❌ Location still invalid after repair attempt: \(name)")
                return 0.0
            }
        }
        
        // Check if we have a valid cached score
        if isScoreCacheValid, let cachedScore = _cachedOverallScore {
            if AppConfig.isDebugMode {
                print("⚡ Using cached score for location: \(name) - Score: \(cachedScore)")
            }
            return cachedScore
        }
        
        if AppConfig.isDebugMode {
            print("🔄 Calculating score for location: \(name)")
        }
        
        // Calculate and cache the new score safely
        let newScore = calculateOverallScoreInternal()
        
        // Validate the calculated score
        let validScore = newScore.isNaN || newScore.isInfinite ? 0.0 : newScore
        
        // Cache the result
        _cachedOverallScore = validScore
        _lastScoreCalculation = Date()
        
        if AppConfig.isDebugMode {
            print("✅ Score calculated and cached for location: \(name) - Score: \(validScore)")
        }
        
        return validScore
    }
    
    /// Internal score calculation method (separated for caching logic)
    private func calculateOverallScoreInternal() -> Double {
        guard let generalMetrics = generalMetrics else {
            return 0.0
        }
        
        // Get the module specific score first
        let moduleScore: Double
        switch locationType.type {
        case .office:
            moduleScore = officeMetrics?.calculateOverallScore() ?? 0.0
        case .hospital:
            moduleScore = hospitalMetrics?.calculateOverallScore() ?? 0.0
        case .school:
            moduleScore = schoolMetrics?.calculateOverallScore() ?? 0.0
        case .residential:
            moduleScore = residentialMetrics?.calculateOverallScore() ?? 0.0
        }
        
        // Use the proper weighted scoring method for general metrics
        let generalScore = generalMetrics.calculateWeightedOverallScore(moduleSpecificScore: moduleScore)
        
        // Validate the general score
        let validGeneralScore = generalScore.isNaN || generalScore.isInfinite ? 0.0 : generalScore
        
        // Convert from 0-1 scale back to 0-5 scale for consistency
        let finalScore = validGeneralScore * 5.0
        
        // Final validation
        return finalScore.isNaN || finalScore.isInfinite ? 0.0 : finalScore
    }
    
    /// Forces a score recalculation and cache update
    func recalculateScore() -> Double {
        invalidateScoreCache()
        return calculateOverallScore()
    }
    
    /// Gets the cached score without calculation (for UI display)
    var cachedOverallScore: Double {
        // Defensive programming: check if location is valid first
        guard isValid else {
            if AppConfig.isDebugMode {
                print("⚠️ Location validation failed for: \(name)")
            }
            return 0.0
        }
        
        // Additional runtime validation before accessing cache
        if !validateBeforeOperation() {
            print("⚠️ Runtime validation failed for cached score access: \(name), attempting repair...")
            forceValidationAndRepair()
            
            // If still invalid after repair, return 0
            if !validateBeforeOperation() {
                print("❌ Location still invalid after repair attempt: \(name)")
                return 0.0
            }
        }
        
        if let cached = _cachedOverallScore {
            return cached
        }
        
        // If no cache, try to calculate and cache safely
        let score = calculateOverallScore()
        return score.isNaN || score.isInfinite ? 0.0 : score
    }
    
    private func calculateGeneralScore() -> Double {
        guard let generalMetrics = generalMetrics else { return 0.0 }
        
        let ratings = [
            generalMetrics.footTrafficRating,
            generalMetrics.targetDemographicRating,
            generalMetrics.competitionRating,
            generalMetrics.visibilityRating,
            generalMetrics.securityRating,
            generalMetrics.parkingTransitRating,
            generalMetrics.amenitiesRating
        ]
        
        let ratedCount = ratings.filter { $0 > 0 }.count
        guard ratedCount > 0 else { return 0.0 }
        
        let total = ratings.reduce(0) { $0 + $1 }
        return Double(total) / Double(ratedCount)
    }
    
    private func calculateTypeSpecificScore() -> Double {
        switch locationType.type {
        case .office:
            guard let officeMetrics = officeMetrics else { return 0.0 }
            let officeRatings = [
                officeMetrics.commonAreasRating,
                officeMetrics.hoursAccessRating,
                officeMetrics.tenantAmenitiesRating,
                officeMetrics.proximityHubTransitRating,
                officeMetrics.brandingRestrictionsRating,
                officeMetrics.layoutTypeRating
            ]
            let ratedCount = officeRatings.filter { $0 > 0 }.count
            guard ratedCount > 0 else { return 0.0 }
            let total = officeRatings.reduce(0) { $0 + $1 }
            return Double(total) / Double(ratedCount)
        case .hospital:
            guard let hospitalMetrics = hospitalMetrics else { return 0.0 }
            return hospitalMetrics.calculateOverallScore()
        case .school:
            guard let schoolMetrics = schoolMetrics else { return 0.0 }
            return schoolMetrics.calculateOverallScore()
        case .residential:
            guard let residentialMetrics = residentialMetrics else { return 0.0 }
            return residentialMetrics.calculateOverallScore()
        }
    }
    
    // MARK: - Validation
    
    func isComplete() -> Bool {
        let generalComplete = isGeneralMetricsComplete()
        let typeSpecificComplete = isTypeSpecificComplete()
        
        return generalComplete && typeSpecificComplete
    }
    
    private func isGeneralMetricsComplete() -> Bool {
        guard let generalMetrics = generalMetrics else { return false }
        
        return generalMetrics.footTrafficRating > 0 &&
               generalMetrics.targetDemographicRating > 0 &&
               generalMetrics.competitionRating > 0 &&
               generalMetrics.visibilityRating > 0 &&
               generalMetrics.securityRating > 0
    }
    
    private func isTypeSpecificComplete() -> Bool {
        switch locationType.type {
        case .office:
            guard let officeMetrics = officeMetrics else { return false }
            return officeMetrics.commonAreasRating > 0 ||
                   officeMetrics.hoursAccessRating > 0 ||
                   officeMetrics.tenantAmenitiesRating > 0 ||
                   officeMetrics.proximityHubTransitRating > 0 ||
                   officeMetrics.brandingRestrictionsRating > 0 ||
                   officeMetrics.layoutTypeRating > 0
        case .hospital:
            guard let hospitalMetrics = hospitalMetrics else { return false }
            return hospitalMetrics.getRatedMetricCount() > 0
        case .school:
            guard let schoolMetrics = schoolMetrics else { return false }
            return schoolMetrics.getRatedMetricCount() > 0
        case .residential:
            guard let residentialMetrics = residentialMetrics else { return false }
            return residentialMetrics.getRatedMetricCount() > 0
        }
    }
    
    // MARK: - Metric Change Detection
    
    /// Call this method when metrics are updated to invalidate cache
    func metricsDidChange() {
        invalidateScoreCache()
    }
    
    /// Clears the score cache to free memory
    func clearScoreCache() {
        invalidateScoreCache()
    }
    
    /// Gets the cache age in seconds
    var cacheAge: TimeInterval? {
        guard let lastCalc = _lastScoreCalculation else { return nil }
        return Date().timeIntervalSince(lastCalc)
    }
    
    /// Checks if any metrics have been initialized (for performance monitoring)
    var hasInitializedMetrics: Bool {
        return generalMetrics != nil || 
               officeMetrics != nil || 
               hospitalMetrics != nil || 
               schoolMetrics != nil || 
               residentialMetrics != nil ||
               financials != nil ||
               scorecard != nil
    }
    
    /// Gets the count of initialized metrics (for debugging)
    var initializedMetricsCount: Int {
        var count = 0
        if generalMetrics != nil { count += 1 }
        if officeMetrics != nil { count += 1 }
        if hospitalMetrics != nil { count += 1 }
        if schoolMetrics != nil { count += 1 }
        if residentialMetrics != nil { count += 1 }
        if financials != nil { count += 1 }
        if scorecard != nil { count += 1 }
        return count
    }
    
    /// Checks if the score is cached (for debugging)
    var isScoreCached: Bool {
        return _cachedOverallScore != nil
    }
    
    /// Gets cache info for debugging
    var cacheInfo: String {
        if let cached = _cachedOverallScore, let lastCalc = _lastScoreCalculation {
            let age = Date().timeIntervalSince(lastCalc)
            return "Cached: \(cached) (age: \(String(format: "%.1f", age))s)"
        }
        return "Not cached"
    }
}

// MARK: - CloudKit Support (Temporarily disabled for Personal Team development)
/*
extension Location {
    func toCKRecord() throws -> CKRecord {
        let record = CKRecord(recordType: "Location")
        record["id"] = id.uuidString
        record["name"] = name
        record["address"] = address
        record["comment"] = comment
        record["createdAt"] = createdAt
        record["updatedAt"] = updatedAt

        // Store location type as simple properties instead of reference
        record["locationTypeEnum"] = locationType.type.rawValue
        record["locationTypeDisplayName"] = locationType.displayName

        return record
    }

    convenience init(from record: CKRecord) throws {
        let id = UUID() // Generate new UUID since we can't use record ID
        let name = record["name"] as? String ?? "Unknown Location"
        let address = record["address"] as? String ?? ""
        let comment = record["comment"] as? String ?? ""
        let createdAt = record["createdAt"] as? Date ?? Date()
        let updatedAt = record["updatedAt"] as? Date ?? Date()

        // Reconstruct location type from stored properties
        let typeRawValue = record["locationTypeEnum"] as? String ?? "office"
        let typeDisplayName = record["locationTypeDisplayName"] as? String ?? "Office"
        let locationType = LocationType(type: LocationTypeEnum(rawValue: typeRawValue) ?? .office, displayName: typeDisplayName)

        self.init(name: name, address: address, comment: comment, locationType: locationType)
        self.id = id
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}
*/

// MARK: - Legacy Location Module Enum (for backward compatibility)
enum LocationModule: String, CaseIterable, Codable {
    case office = "office"
    case hospital = "hospital"
    case school = "school"
    case residential = "residential"

    var displayName: String {
        switch self {
        case .office: return "Office"
        case .hospital: return "Hospital"
        case .school: return "School"
        case .residential: return "Residential"
        }
    }

    var icon: String {
        switch self {
        case .office: return "building.2"
        case .hospital: return "cross.case"
        case .school: return "graduationcap"
        case .residential: return "house"
        }
    }

    var color: String {
        switch self {
        case .office: return "blue"
        case .hospital: return "red"
        case .school: return "green"
        case .residential: return "purple"
        }
    }

    func toLocationTypeEnum() -> LocationTypeEnum {
        switch self {
        case .office: return .office
        case .hospital: return .hospital
        case .school: return .school
        case .residential: return .residential
        }
    }
}
