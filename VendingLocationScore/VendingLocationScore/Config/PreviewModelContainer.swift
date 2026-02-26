import Foundation
import SwiftData

/// Safe in-memory ModelContainer for SwiftUI previews. Uses try? so previews never crash.
enum PreviewModelContainer {
    private static let schema = Schema([
        Location.self,
        LocationType.self,
        OfficeMetrics.self,
        HospitalMetrics.self,
        SchoolMetrics.self,
        ResidentialMetrics.self,
        GeneralMetrics.self,
        Financials.self,
        Scorecard.self,
        User.self,
        MetricDefinition.self,
        MetricInstance.self,
        LocationMetrics.self
    ])

    /// Returns an in-memory container for previews, or nil if creation fails (preview will show fallback).
    static func make() -> ModelContainer? {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        return try? ModelContainer(for: schema, configurations: [config])
    }
}
