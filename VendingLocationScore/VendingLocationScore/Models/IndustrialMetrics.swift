import Foundation
import SwiftData

@Model
final class IndustrialMetrics: TypeSpecificMetrics, Codable {
    var id: UUID
    var locationType: LocationTypeEnum

    // Industrial-specific metrics
    var shiftWorkerAccessRating: Int
    var shiftWorkerAccessNotes: String
    var warehouseSizeRating: Int
    var warehouseSizeNotes: String
    var employeeCountRating: Int
    var employeeCountNotes: String
    var breakRoomAccessRating: Int
    var breakRoomAccessNotes: String
    var safetyRestrictionsRating: Int
    var safetyRestrictionsNotes: String

    init(locationType: LocationTypeEnum) {
        self.id = UUID()
        self.locationType = locationType
        self.shiftWorkerAccessRating = 0
        self.shiftWorkerAccessNotes = ""
        self.warehouseSizeRating = 0
        self.warehouseSizeNotes = ""
        self.employeeCountRating = 0
        self.employeeCountNotes = ""
        self.breakRoomAccessRating = 0
        self.breakRoomAccessNotes = ""
        self.safetyRestrictionsRating = 0
        self.safetyRestrictionsNotes = ""
    }

    // MARK: - Codable Support

    enum CodingKeys: String, CodingKey {
        case id, locationType
        case shiftWorkerAccessRating, shiftWorkerAccessNotes
        case warehouseSizeRating, warehouseSizeNotes
        case employeeCountRating, employeeCountNotes
        case breakRoomAccessRating, breakRoomAccessNotes
        case safetyRestrictionsRating, safetyRestrictionsNotes
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        locationType = try container.decode(LocationTypeEnum.self, forKey: .locationType)
        shiftWorkerAccessRating = try container.decode(Int.self, forKey: .shiftWorkerAccessRating)
        shiftWorkerAccessNotes = try container.decode(String.self, forKey: .shiftWorkerAccessNotes)
        warehouseSizeRating = try container.decode(Int.self, forKey: .warehouseSizeRating)
        warehouseSizeNotes = try container.decode(String.self, forKey: .warehouseSizeNotes)
        employeeCountRating = try container.decode(Int.self, forKey: .employeeCountRating)
        employeeCountNotes = try container.decode(String.self, forKey: .employeeCountNotes)
        breakRoomAccessRating = try container.decode(Int.self, forKey: .breakRoomAccessRating)
        breakRoomAccessNotes = try container.decode(String.self, forKey: .breakRoomAccessNotes)
        safetyRestrictionsRating = try container.decode(Int.self, forKey: .safetyRestrictionsRating)
        safetyRestrictionsNotes = try container.decode(String.self, forKey: .safetyRestrictionsNotes)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(locationType, forKey: .locationType)
        try container.encode(shiftWorkerAccessRating, forKey: .shiftWorkerAccessRating)
        try container.encode(shiftWorkerAccessNotes, forKey: .shiftWorkerAccessNotes)
        try container.encode(warehouseSizeRating, forKey: .warehouseSizeRating)
        try container.encode(warehouseSizeNotes, forKey: .warehouseSizeNotes)
        try container.encode(employeeCountRating, forKey: .employeeCountRating)
        try container.encode(employeeCountNotes, forKey: .employeeCountNotes)
        try container.encode(breakRoomAccessRating, forKey: .breakRoomAccessRating)
        try container.encode(breakRoomAccessNotes, forKey: .breakRoomAccessNotes)
        try container.encode(safetyRestrictionsRating, forKey: .safetyRestrictionsRating)
        try container.encode(safetyRestrictionsNotes, forKey: .safetyRestrictionsNotes)
    }

    // MARK: - TypeSpecificMetrics Protocol

    func getMetrics() -> [any MetricBase] {
        return [
            SimpleMetric(id: UUID(), title: IndustrialMetricType.shiftWorkerAccess.title, metricDescription: IndustrialMetricType.shiftWorkerAccess.description, rating: shiftWorkerAccessRating, notes: shiftWorkerAccessNotes),
            SimpleMetric(id: UUID(), title: IndustrialMetricType.warehouseSize.title, metricDescription: IndustrialMetricType.warehouseSize.description, rating: warehouseSizeRating, notes: warehouseSizeNotes),
            SimpleMetric(id: UUID(), title: IndustrialMetricType.employeeCount.title, metricDescription: IndustrialMetricType.employeeCount.description, rating: employeeCountRating, notes: employeeCountNotes),
            SimpleMetric(id: UUID(), title: IndustrialMetricType.breakRoomAccess.title, metricDescription: IndustrialMetricType.breakRoomAccess.description, rating: breakRoomAccessRating, notes: breakRoomAccessNotes),
            SimpleMetric(id: UUID(), title: IndustrialMetricType.safetyRestrictions.title, metricDescription: IndustrialMetricType.safetyRestrictions.description, rating: safetyRestrictionsRating, notes: safetyRestrictionsNotes)
        ]
    }

    func calculateOverallScore() -> Double {
        let ratings = [
            shiftWorkerAccessRating,
            warehouseSizeRating,
            employeeCountRating,
            breakRoomAccessRating,
            safetyRestrictionsRating
        ]
        let validRatings = ratings.filter { $0 > 0 }
        guard validRatings.count >= 3 else { return 0.0 }
        return Double(validRatings.reduce(0, +)) / Double(validRatings.count)
    }

    func getMetricCount() -> Int { 5 }

    func getRatedMetricCount() -> Int {
        [shiftWorkerAccessRating, warehouseSizeRating,
         employeeCountRating, breakRoomAccessRating, safetyRestrictionsRating]
            .filter { $0 > 0 }.count
    }

    func getCompletionPercentage() -> Double {
        Double(getRatedMetricCount()) / Double(getMetricCount())
    }

    // MARK: - Update / Get Methods

    func updateMetric(metricType: IndustrialMetricType, rating: Int, notes: String) {
        let v = max(0, min(5, rating))
        switch metricType {
        case .shiftWorkerAccess:  shiftWorkerAccessRating = v;  shiftWorkerAccessNotes = notes
        case .warehouseSize:      warehouseSizeRating = v;      warehouseSizeNotes = notes
        case .employeeCount:      employeeCountRating = v;      employeeCountNotes = notes
        case .breakRoomAccess:    breakRoomAccessRating = v;    breakRoomAccessNotes = notes
        case .safetyRestrictions: safetyRestrictionsRating = v; safetyRestrictionsNotes = notes
        }
    }

    func getMetric(metricType: IndustrialMetricType) -> (rating: Int, notes: String) {
        switch metricType {
        case .shiftWorkerAccess:  return (shiftWorkerAccessRating, shiftWorkerAccessNotes)
        case .warehouseSize:      return (warehouseSizeRating, warehouseSizeNotes)
        case .employeeCount:      return (employeeCountRating, employeeCountNotes)
        case .breakRoomAccess:    return (breakRoomAccessRating, breakRoomAccessNotes)
        case .safetyRestrictions: return (safetyRestrictionsRating, safetyRestrictionsNotes)
        }
    }
}
