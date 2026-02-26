import Foundation
import SwiftData

// MARK: - Location Manager

/// Manager class for handling location business logic
class LocationManager {
    static let shared = LocationManager()
    
    private init() {}
    
    // MARK: - Data Migration Support
    
    /// Check if this is the first run after data migration
    func isFirstRunAfterMigration(context: ModelContext) -> Bool {
        do {
            let locationDescriptor = FetchDescriptor<Location>()
            let existingLocations = try context.fetch(locationDescriptor)
            return existingLocations.isEmpty
        } catch {
            return true // Assume first run if there's an error
        }
    }
    
    /// Create a welcome location to demonstrate the new architecture
    func createWelcomeLocation(context: ModelContext) -> Location {
        let welcomeLocation = createLocation(
            name: "Welcome to New Architecture",
            address: "Fresh Start Avenue",
            type: .office,
            comment: "This location demonstrates the new object-oriented architecture"
        )
        
        // Add sample office metrics data
        if let officeMetrics = welcomeLocation.officeMetrics {
            officeMetrics.commonAreasRating = 4
            officeMetrics.commonAreasNotes = "Great shared spaces for collaboration"
            officeMetrics.hoursAccessRating = 5
            officeMetrics.hoursAccessNotes = "Modern kitchen and lounge areas"
            officeMetrics.tenantAmenitiesRating = 3
            officeMetrics.tenantAmenitiesNotes = "Limited food options, good for vending"
            officeMetrics.proximityHubTransitRating = 4
            officeMetrics.proximityHubTransitNotes = "Close to transit hub"
            officeMetrics.brandingRestrictionsRating = 4
            officeMetrics.brandingRestrictionsNotes = "Minimal restrictions"
            officeMetrics.layoutTypeRating = 5
            officeMetrics.layoutTypeNotes = "Multi-tenant building with diverse occupants"
        }
        
        // Note: Financials properties are read-only, so we can't set them here
        // They would need to be set through the UI or other means
        _ = welcomeLocation.financials
        
        context.insert(welcomeLocation)
        return welcomeLocation
    }
    
    /// Get all available location types for the new architecture
    func getAvailableLocationTypes() -> [LocationType] {
        return [
            LocationType(type: .office),
            LocationType(type: .hospital),
            LocationType(type: .school),
            LocationType(type: .residential),
            LocationType(type: .industrial)
        ]
    }
    
    // MARK: - Location Creation
    
    func createLocation(name: String, address: String, type: LocationTypeEnum, comment: String = "") -> Location {
        let locationType = LocationType(type: type)
        let location = Location(name: name, address: address, comment: comment, locationType: locationType)
        
        // Initialize basic metrics
        location.generalMetrics = GeneralMetrics()
        location.financials = Financials()
        location.scorecard = Scorecard()
        
        // Initialize type-specific metrics based on location type
        switch type {
        case .office:
            location.officeMetrics = OfficeMetrics(locationType: type)
        case .hospital:
            location.hospitalMetrics = HospitalMetrics(locationType: type)
        case .school:
            location.schoolMetrics = SchoolMetrics(locationType: type)
        case .residential:
            location.residentialMetrics = ResidentialMetrics(locationType: type)
        case .industrial:
            location.industrialMetrics = IndustrialMetrics(locationType: type)
        }

        return location
    }
    
    func createLocationWithQuickSetup(name: String, address: String, type: LocationTypeEnum, comment: String = "", quickSetupData: [String: Any] = [:]) -> Location {
        let location = createLocation(name: name, address: address, type: type, comment: comment)
        
        // Apply quick setup data if available
        if !quickSetupData.isEmpty {
            applyQuickSetupData(to: location, data: quickSetupData)
        }
        
        return location
    }

    /// Creates a sample location with realistic demo data for the given module type. For use by "Create Sample Location" in the UI.
    func createSampleLocation(type: LocationTypeEnum) -> Location {
        let (name, address): (String, String) = {
            switch type {
            case .office: return ("Sample Office", "123 Business Park Dr")
            case .hospital: return ("Sample Hospital", "456 Medical Center Way")
            case .school: return ("Sample School", "789 Education Ave")
            case .residential: return ("Sample Residential", "100 Home Lane")
            case .industrial: return ("Sample Industrial", "500 Warehouse District Blvd")
            }
        }()
        let location = createLocation(name: name, address: address, type: type, comment: "Demo data for evaluation")
        if let general = location.generalMetrics {
            general.footTrafficDaily = 400
            general.targetDemographicFit = "Strong fit for target demographic"
            general.nearbyCompetition = "Low"
            general.hostCommissionPct = 0.10
            general.footTrafficRating = 4
            general.targetDemographicRating = 4
            general.competitionRating = 4
            general.visibilityRating = 4
        }
        if let financials = location.financials {
            financials.avgTicket = 3.0
            financials.days = 30
            financials.capturePct = 0.04
            financials.cogs = 1.2
            financials.variableCosts = 0.2
            financials.routeVisitCost = 15.0
            financials.routeVisits = 6
            financials.commissionPct = 0.10
        }
        switch type {
        case .office:
            if let office = location.officeMetrics {
                office.commonAreasRating = 4
                office.commonAreasNotes = "Great shared spaces"
                office.hoursAccessRating = 5
                office.hoursAccessNotes = "24/7 access"
            }
        case .industrial:
            if let industrial = location.industrialMetrics {
                industrial.shiftWorkerAccessRating = 4
                industrial.shiftWorkerAccessNotes = "3 shifts, near 24/7 coverage"
                industrial.employeeCountRating = 3
                industrial.employeeCountNotes = "Approx. 200 workers across all shifts"
            }
        case .hospital, .school, .residential:
            break
        }
        return location
    }
    
    // MARK: - Quick Setup Data Application
    
    private func applyQuickSetupData(to location: Location, data: [String: Any]) {
        DebugLog.log("🔍 Applying quick setup data: \(data)")
        
        // Apply type-specific metrics directly from the data
        switch location.locationType.type {
        case .office:
            if let officeMetrics = location.officeMetrics {
                applyOfficeMetricsData(officeMetrics, data: data)
            }
        case .hospital:
            if let hospitalMetrics = location.getHospitalMetrics() {
                applyHospitalMetricsData(hospitalMetrics, data: data)
            }
        case .school:
            if let schoolMetrics = location.getSchoolMetrics() {
                applySchoolMetricsData(schoolMetrics, data: data)
            }
        case .residential:
            if let residentialMetrics = location.getResidentialMetrics() {
                applyResidentialMetricsData(residentialMetrics, data: data)
            }
        case .industrial:
            break // No quick-setup data for industrial yet
        }
        
        DebugLog.log("🔍 Quick setup data applied successfully")
    }
    
    private func applyGeneralMetricsData(_ metrics: GeneralMetrics?, data: [String: Any]) {
        guard let metrics = metrics else { return }
        
        if let footTraffic = data["footTraffic"] as? Int {
            metrics.footTrafficDaily = footTraffic
        }
        if let demographics = data["demographics"] as? Int {
            metrics.targetDemographicFit = "Demographic fit: \(demographics)"
        }
        if let competition = data["competition"] as? Int {
            metrics.competitionRating = competition
        }
        if let accessibility = data["accessibility"] as? Int {
            metrics.visibilityRating = accessibility
        }
        if let security = data["security"] as? Int {
            metrics.securityRating = security
        }
    }
    
    private func applyTypeSpecificData(_ location: Location, data: [String: Any]) {
        switch location.locationType.type {
        case .office:
            if let officeMetrics = location.officeMetrics {
                applyOfficeMetricsData(officeMetrics, data: data)
            }
        case .hospital:
            if let hospitalMetrics = location.getHospitalMetrics() {
                applyHospitalMetricsData(hospitalMetrics, data: data)
            }
        case .school:
            if let schoolMetrics = location.getSchoolMetrics() {
                applySchoolMetricsData(schoolMetrics, data: data)
            }
        case .residential:
            if let residentialMetrics = location.getResidentialMetrics() {
                applyResidentialMetricsData(residentialMetrics, data: data)
            }
        case .industrial:
            break // No quick-setup data for industrial yet
        }
    }
    
    private func applyOfficeMetricsData(_ metrics: OfficeMetrics, data: [String: Any]) {
        DebugLog.log("🔍 Applying office metrics data: \(data)")
        
        // Apply office-specific metrics data from the UI
        if let commonAreas = data["commonAreas"] as? String {
            // Convert string input to rating (1-5) based on content
            let rating = convertStringToRating(commonAreas)
            metrics.commonAreasRating = rating
            metrics.commonAreasNotes = commonAreas
        }
        
        if let buildingHours = data["buildingHours"] as? String {
            // Convert string input to rating (1-5) based on content
            let rating = convertStringToRating(buildingHours)
            metrics.hoursAccessRating = rating
            metrics.hoursAccessNotes = buildingHours
        }
        
        DebugLog.log("🔍 Office metrics applied - Common Areas: \(metrics.commonAreasRating), Hours: \(metrics.hoursAccessRating)")
    }
    
    private func convertStringToRating(_ input: String) -> Int {
        let lowercased = input.lowercased()
        
        // Simple heuristic to convert text to rating
        if lowercased.contains("excellent") || lowercased.contains("great") || lowercased.contains("24/7") {
            return 5
        } else if lowercased.contains("good") || lowercased.contains("adequate") || lowercased.contains("8-6") {
            return 4
        } else if lowercased.contains("moderate") || lowercased.contains("standard") || lowercased.contains("9-5") {
            return 3
        } else if lowercased.contains("limited") || lowercased.contains("restricted") || lowercased.contains("part-time") {
            return 2
        } else if lowercased.contains("poor") || lowercased.contains("minimal") || lowercased.contains("closed") {
            return 1
        } else {
            return 3 // Default to moderate
        }
    }
    
    private func applyHospitalMetricsData(_ metrics: HospitalMetrics, data: [String: Any]) {
        // Placeholder for hospital metrics
    }
    
    private func applySchoolMetricsData(_ metrics: SchoolMetrics, data: [String: Any]) {
        // Placeholder for school metrics
    }
    
    private func applyResidentialMetricsData(_ metrics: ResidentialMetrics, data: [String: Any]) {
        // Placeholder for residential metrics
    }
    
    private func applyFinancialData(_ financials: Financials?, data: [String: Any]) {
        // Note: Financials properties are read-only, so we can't set them here
        // This would need to be handled differently in the actual implementation
    }
    
    // MARK: - Score Calculations
    
    func getLocationScoreBreakdown(_ location: Location) -> LocationScoreBreakdown {
        guard let generalMetrics = location.generalMetrics else {
            return LocationScoreBreakdown(
                generalScore: 0.0,
                typeSpecificScore: 0.0,
                financialScore: 0.0,
                overallScore: 0.0
            )
        }
        
        // Get the module specific score first
        let typeSpecificScore = getTypeSpecificScore(location)
        let financialScore = calculateFinancialScore(location.financials)
        
        // Use the proper weighted scoring method for general metrics
        let generalScore = generalMetrics.calculateWeightedOverallScore(moduleSpecificScore: typeSpecificScore)
        
        // Convert from 0-1 scale back to 0-5 scale for consistency
        let normalizedGeneralScore = generalScore * 5.0
        
        // Calculate overall score using the normalized values
        let totalScore = normalizedGeneralScore + typeSpecificScore + financialScore
        let totalWeight = 3.0
        
        return LocationScoreBreakdown(
            generalScore: normalizedGeneralScore,
            typeSpecificScore: typeSpecificScore,
            financialScore: financialScore,
            overallScore: totalScore / totalWeight
        )
    }
    
    private func calculateFinancialScore(_ financials: Financials?) -> Double {
        guard let financials = financials else { return 0.0 }
        
        // Calculate a simple financial score based on available data
        var score = 0.0
        var factors = 0
        
        if financials.revenueProjection > 0 {
            score += min(financials.revenueProjection / 10000, 5.0) // Cap at 5 points
            factors += 1
        }
        
        if financials.costProjection > 0 {
            score += min((1.0 / financials.costProjection) * 10000, 5.0) // Lower cost = higher score
            factors += 1
        }
        
        if financials.profitMargin > 0 {
            score += min(financials.profitMargin / 20, 5.0) // Cap at 5 points
            factors += 1
        }
        
        if financials.roiPercentage > 0 {
            score += min(financials.roiPercentage / 50, 5.0) // Cap at 5 points
            factors += 1
        }
        
        return factors > 0 ? score / Double(factors) : 0.0
    }
    
    private func getTypeSpecificScore(_ location: Location) -> Double {
        if let officeMetrics = location.getOfficeMetrics() {
            return officeMetrics.calculateOverallScore()
        } else if let hospitalMetrics = location.getHospitalMetrics() {
            return hospitalMetrics.calculateOverallScore()
        } else if let schoolMetrics = location.getSchoolMetrics() {
            return schoolMetrics.calculateOverallScore()
        } else if let residentialMetrics = location.getResidentialMetrics() {
            return residentialMetrics.calculateOverallScore()
        } else if let industrialMetrics = location.getIndustrialMetrics() {
            return industrialMetrics.calculateOverallScore()
        }
        return 0.0
    }
    
    // MARK: - Validation
    
    func validateLocationForCompletion(_ location: Location) -> [String] {
        var warnings: [String] = []
        
        // Check general metrics
        if let generalMetrics = location.generalMetrics {
            let generalComplete = generalMetrics.footTrafficDaily > 0 &&
                                generalMetrics.targetDemographicFit.count > 0 &&
                                generalMetrics.competitionRating > 0 &&
                                generalMetrics.visibilityRating > 0 &&
                                generalMetrics.securityRating > 0
            if !generalComplete {
                warnings.append("General metrics are incomplete")
            }
        }
        
        // Check type-specific metrics
        let typeSpecificComplete = isTypeSpecificComplete(location)
        if !typeSpecificComplete {
            warnings.append("Type-specific metrics are incomplete")
        }
        
        // Check financials
        if let financials = location.financials {
            let financialComplete = financials.revenueProjection > 0 || financials.costProjection > 0
            if !financialComplete {
                warnings.append("Financial information is incomplete")
            }
        }
        
        return warnings
    }
    
    private func isTypeSpecificComplete(_ location: Location) -> Bool {
        if let officeMetrics = location.getOfficeMetrics() {
            return officeMetrics.getRatedMetricCount() >= 1
        } else if let hospitalMetrics = location.getHospitalMetrics() {
            return hospitalMetrics.getRatedMetricCount() >= 1
        } else if let schoolMetrics = location.getSchoolMetrics() {
            return schoolMetrics.getRatedMetricCount() >= 1
        } else if let residentialMetrics = location.getResidentialMetrics() {
            return residentialMetrics.getRatedMetricCount() >= 1
        } else if let industrialMetrics = location.getIndustrialMetrics() {
            return industrialMetrics.getRatedMetricCount() >= 1
        }
        return false
    }
}

// MARK: - Supporting Types

struct LocationScoreBreakdown {
    let generalScore: Double
    let typeSpecificScore: Double
    let financialScore: Double
    let overallScore: Double
}
